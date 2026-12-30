// what plays on macOS, through https://github.com/ungive/media-control
#include "mpris.h"
#include "shell.h"
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <cmath>

#ifndef Q_OS_MACOS
QString appName(const QString &bundle) { return bundle.section('.', -1); }
#endif

static QString tool() {
    const QString name = "media-control", found = QStandardPaths::findExecutable(name);
    return found.isEmpty() ? QStandardPaths::findExecutable(name, {"/opt/homebrew/bin", "/usr/local/bin"}) : found;
}

MprisPlayer::MprisPlayer(const QString &name, QObject *parent) : QObject(parent), m_name(name) {
    m_since.start();
    m_app["Identity"] = appName(name);
}

void MprisPlayer::load(const std::function<void()> &) {}

void MprisPlayer::hear(const QVariantMap &now, const QString &art) {
    m_heard = now;
    const auto text = [&](const char *key) { return now.value(key).toString(); };
    QVariantMap meta{{"xesam:title", text("title")}, {"xesam:album", text("album")}, {"mpris:artUrl", art}};
    if (!text("artist").isEmpty())
        meta["xesam:artist"] = QStringList{text("artist")};
    meta["mpris:trackid"] = QStringList{text("title"), text("artist"), text("album")}.join('\n');
    // live streams can be endless
    if (const double length = now.value("durationMicros").toDouble(); std::isfinite(length) && length > 0)
        meta["mpris:length"] = qint64(length);
    QVariantMap values{{"PlaybackStatus", now.value("playing").toBool() ? "Playing" : "Paused"}, {"Metadata", meta}};
    for (const char *what : {"CanPlay", "CanPause", "CanSeek", "CanGoNext", "CanGoPrevious"})
        values[what] = true;
    const double rate = now.value("playbackRate").toDouble();
    if (rate > 0 && rate != m_values.value("Rate", 1.0).toDouble())
        values["Rate"] = rate;
    take(values);
    askPosition();
    emit changed();
}

void MprisPlayer::askPosition() {
    double at = m_heard.value("elapsedTimeMicros").toDouble();
    const double stamp = m_heard.value("timestampEpochMicros").toDouble(), rate = m_values.value("Rate", 1.0).toDouble();
    if (isPlaying() && stamp > 0)
        at += qMax(0., QDateTime::currentMSecsSinceEpoch() * 1000. - stamp) * rate;
    if (std::isfinite(at))
        anchor(qint64(lengthSupported() ? qMin(at, length() * 1e6) : at));
}

void MprisPlayer::jump(qint64 at) {
    m_heard["elapsedTimeMicros"] = double(at);
    m_heard["timestampEpochMicros"] = QDateTime::currentMSecsSinceEpoch() * 1000.;
    QProcess::startDetached(tool(), {"seek", "--micros", QString::number(at)});
}

void MprisPlayer::call(const QString &method, const QVariantList &) {
    static const QHash<QString, QString> words{{"Play", "play"}, {"Pause", "pause"}, {"PlayPause", "toggle-play-pause"}, {"Next", "next-track"}, {"Previous", "previous-track"}};
    QProcess::startDetached(tool(), {words.value(method)});
}

// ---

Mpris::Mpris(QObject *parent) : QObject(parent) {
    m_stream.setStandardErrorFile(QProcess::nullDevice());
    connect(&m_stream, &QProcess::readyReadStandardOutput, this, [this] {
        while (m_stream.canReadLine())
            hear(m_stream.readLine());
    });
    connect(&m_stream, &QProcess::finished, this, [this] {
        m_now.clear();
        for (const QString &name : m_known.keys())
            drop(name);
        QTimer::singleShot(10000, this, &Mpris::listen);
    });
    connect(qApp, &QCoreApplication::aboutToQuit, this, [this] {
        m_stream.disconnect();
        m_stream.terminate();
        m_stream.waitForFinished(1000);
    });
    listen();
}

void Mpris::listen() {
    if (const QString program = tool(); !program.isEmpty())
        m_stream.start(program, {"stream", "--micros", "--debounce=150"});
    else
        qWarning("media-control is missing, install it with: brew install media-control");
}

// the cover comes as a part of the text, everything else here wants a file
static QString keep(const QByteArray &picture) {
    if (!::picture(picture))
        return {};
    const QString folder = cache() + "/playing", path = folder + "/" + QCryptographicHash::hash(picture, QCryptographicHash::Md5).toHex();
    if (!QFile::exists(path)) {
        QDir().mkpath(folder);
        const QStringList old = QDir(folder).entryList(QDir::Files, QDir::Time);
        for (const QString &name : old.mid(4))
            QFile::remove(folder + "/" + name);
        QSaveFile file(path);
        if (!file.open(QIODevice::WriteOnly) || file.write(picture) != picture.size() || !file.commit())
            return {};
    }
    return QUrl::fromLocalFile(path).toString(QUrl::FullyEncoded);
}

void Mpris::hear(const QByteArray &line) {
    const QJsonObject news = QJsonDocument::fromJson(line).object();
    if (!news["payload"].isObject())
        return;
    QJsonObject payload = news["payload"].toObject();
    if (!news["diff"].toBool()) {
        m_now.clear();
        m_art.clear();
    }
    if (payload.contains("artworkData"))
        m_art = keep(QByteArray::fromBase64(payload.take("artworkData").toString().toLatin1()));
    for (auto one = payload.constBegin(); one != payload.constEnd(); ++one)
        if (one->isNull())
            m_now.remove(one.key());
        else
            m_now[one.key()] = one->toVariant();
    // Safari plays through a helper with a name of its own
    const QString parent = m_now.value("parentApplicationBundleIdentifier").toString(), name = parent.isEmpty() ? m_now.value("bundleIdentifier").toString() : parent;
    for (const QString &known : m_known.keys())
        if (known != name || m_now.value("title").toString().isEmpty())
            drop(known);
    if (name.isEmpty() || m_now.value("title").toString().isEmpty())
        return;
    add(name);
    m_known[name]->hear(m_now, m_art);
    if (!m_list.all.contains(m_known[name])) {
        m_list.all << m_known[name];
        emit m_list.valuesChanged();
    }
}

void Mpris::add(const QString &name) {
    if (!m_known.contains(name))
        m_known[name] = new MprisPlayer(name, this);
}

void Mpris::drop(const QString &name) {
    MprisPlayer *player = m_known.take(name);
    if (!player)
        return;
    if (m_list.all.removeOne(player))
        emit m_list.valuesChanged();
    player->deleteLater();
}
