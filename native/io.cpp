#include "io.h"
#include "shell.h"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJSEngine>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLocalSocket>
#include <QQmlEngine>
#include <QSaveFile>
#include <QStandardPaths>

void Process::setRunning(bool running) {
    m_wanted = running;
    if (!m_ready)
        return;
    if (running && !m_process)
        start();
    else if (!running && m_process) {
        stop();
        emit runningChanged();
    }
}

void Process::componentComplete() {
    m_ready = true;
    if (m_wanted)
        start();
}

void Process::start() {
    QStringList command = translated(m_command);
    if (command.isEmpty())
        return;
    auto *process = m_process = new QProcess;
    process->setProcessChannelMode(QProcess::SeparateChannels);
    process->setStandardErrorFile(QProcess::nullDevice());
    process->setStandardInputFile(QProcess::nullDevice());
    const auto done = [this, process](int code, int status) {
        if (m_process != process)
            return;
        const QString text = QString::fromUtf8(process->readAllStandardOutput());
        m_process = nullptr;
        m_wanted = false;
        process->deleteLater();
        emit runningChanged();
        if (m_out)
            m_out->finish(text);
        emit exited(code, status);
    };
    connect(process, &QProcess::finished, this, [=](int code, QProcess::ExitStatus status) { done(code, status); });
    connect(process, &QProcess::errorOccurred, this, [=](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            done(127, 1);
    }, Qt::QueuedConnection);
    const QString program = command.takeFirst();
    process->start(program, command);
    emit runningChanged();
}

// whoever stops it is not interested in the answer any more
void Process::stop() {
    QProcess *process = std::exchange(m_process, nullptr);
    if (!process)
        return;
    process->disconnect();
    if (process->state() == QProcess::NotRunning) {
        process->deleteLater();
        return;
    }
    connect(process, &QProcess::finished, process, &QObject::deleteLater);
    process->terminate();
    QTimer::singleShot(3000, process, &QProcess::kill);
}

// ---

FileView::FileView(QObject *parent) : QObject(parent) {
    m_calm.setSingleShot(true);
    m_calm.setInterval(40);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, &m_calm, qOverload<>(&QTimer::start));
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, &m_calm, qOverload<>(&QTimer::start));
    connect(&m_calm, &QTimer::timeout, this, [this] {
        watch();
        const QString now = stamp();
        if (now == m_stamp)
            return;
        m_stamp = now;
        emit fileChanged();
    });
}

QString FileView::stamp() const {
    const QFileInfo info(m_path);
    return info.exists() ? QString("%1 %2").arg(info.lastModified().toMSecsSinceEpoch()).arg(info.size()) : QString();
}

void FileView::setPath(const QString &path) {
    if (path == m_path)
        return;
    m_path = path;
    emit pathChanged();
    if (m_ready)
        reload();
}

void FileView::componentComplete() {
    m_ready = true;
    reload();
}

void FileView::watch() {
    if (!m_watch || m_path.isEmpty())
        return;
    if (const QString folder = QFileInfo(m_path).path(); !m_watcher.directories().contains(folder) && QFileInfo::exists(folder))
        m_watcher.addPath(folder);
    if (!m_watcher.files().contains(m_path) && QFileInfo::exists(m_path))
        m_watcher.addPath(m_path);
}

void FileView::reload() {
    if (m_path.isEmpty())
        return;
    QTimer::singleShot(0, this, [this, path = m_path] {
        if (path != m_path)
            return;
        watch();
        m_stamp = stamp();
        QFile file(m_path);
        if (!file.open(QIODevice::ReadOnly)) {
            if (m_print)
                qWarning() << m_path << file.errorString();
            emit loadFailed();
            return;
        }
        m_text = QString::fromUtf8(file.readAll());
        emit loaded();
    });
}

void FileView::setText(const QString &text) {
    if (m_path.isEmpty())
        return;
    QDir().mkpath(QFileInfo(m_path).path());
    QSaveFile file(m_path);
    m_text = text;
    if (file.open(QIODevice::WriteOnly) && file.write(text.toUtf8()) >= 0 && file.commit()) {
        m_stamp = stamp();
        emit saved();
    } else {
        qWarning() << m_path << file.errorString();
    }
}

// ---

QList<IpcHandler *> IpcHandler::s_all;

IpcHandler::IpcHandler(QObject *parent) : QObject(parent) { s_all << this; }
IpcHandler::~IpcHandler() { s_all.removeOne(this); }

static QString address(const QString &name) {
    return qEnvironmentVariable("XDG_RUNTIME_DIR", QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)) + "/musicroom-" + name + ".sock";
}

QString IpcHandler::answer(const QStringList &call) {
    for (IpcHandler *handler : std::as_const(s_all)) {
        if (handler->m_target != call.value(0))
            continue;
        QQmlEngine *engine = qmlEngine(handler);
        const QJSValue object = engine->toScriptValue<QObject *>(handler), method = object.property(call.value(1));
        if (!method.isCallable())
            break;
        QJSValueList given;
        for (const QString &one : call.mid(2))
            given << one;
        const QJSValue result = method.callWithInstance(object, given);
        return result.isUndefined() ? QString() : result.toString();
    }
    return QString();
}

bool IpcHandler::listen(const QString &name) {
    auto *server = new QLocalServer(qApp);
    server->setSocketOptions(QLocalServer::UserAccessOption);
    if (!server->listen(address(name))) {
        QLocalServer::removeServer(address(name));
        if (!server->listen(address(name)))
            return false;
    }
    connect(server, &QLocalServer::newConnection, server, [server] {
        while (QLocalSocket *socket = server->nextPendingConnection()) {
            connect(socket, &QLocalSocket::disconnected, socket, &QObject::deleteLater);
            connect(socket, &QLocalSocket::readyRead, socket, [socket] {
                if (!socket->canReadLine())
                    return;
                QStringList call;
                for (const QJsonValue &part : QJsonDocument::fromJson(socket->readLine()).array())
                    call << part.toString();
                const bool leave = call.value(0) == "quit";
                socket->write(leave ? QByteArray("bye") : answer(call).toUtf8());
                socket->flush();
                socket->disconnectFromServer();
                if (leave)
                    QTimer::singleShot(50, qApp, &QCoreApplication::quit);
            });
        }
    });
    return true;
}

bool IpcHandler::ask(const QString &name, const QStringList &call, QString *answer) {
    QLocalSocket socket;
    socket.connectToServer(address(name));
    if (!socket.waitForConnected(1000))
        return false;
    socket.write(QJsonDocument(QJsonArray::fromStringList(call)).toJson(QJsonDocument::Compact) + '\n');
    QByteArray all;
    while (socket.state() != QLocalSocket::UnconnectedState && socket.waitForReadyRead(5000))
        all += socket.readAll();
    all += socket.readAll();
    if (answer)
        *answer = QString::fromUtf8(all);
    return true;
}
