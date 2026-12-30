#pragma once
#include <QFileSystemWatcher>
#include <QLocalServer>
#include <QObject>
#include <QProcess>
#include <QQmlParserStatus>
#include <QTimer>

class StdioCollector : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString text READ text NOTIFY textChanged)
public:
    using QObject::QObject;
    QString text() const { return m_text; }
    void finish(const QString &text) {
        m_text = text;
        emit textChanged();
        emit streamFinished();
    }
signals:
    void textChanged();
    void streamFinished();
private:
    QString m_text;
};

// on macOS this word is a macro, and the property would get another name
#undef stdout
class Process : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QStringList command MEMBER m_command NOTIFY commandChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(StdioCollector *stdout MEMBER m_out NOTIFY outChanged)
public:
    using QObject::QObject;
    ~Process() override { stop(); }
    bool running() const { return m_process || (!m_ready && m_wanted); }
    void setRunning(bool running);
    void classBegin() override {}
    void componentComplete() override;
signals:
    void commandChanged();
    void runningChanged();
    void outChanged();
    void exited(int exitCode, int exitStatus);
private:
    void start();
    void stop();
    QStringList m_command;
    StdioCollector *m_out = nullptr;
    QProcess *m_process = nullptr;
    bool m_ready = false, m_wanted = false;
};
#ifdef __APPLE__
#define stdout __stdoutp
#endif

class FileView : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY pathChanged)
    Q_PROPERTY(bool watchChanges MEMBER m_watch NOTIFY watchChangesChanged)
    Q_PROPERTY(bool printErrors MEMBER m_print NOTIFY printErrorsChanged)
public:
    explicit FileView(QObject *parent = nullptr);
    QString path() const { return m_path; }
    void setPath(const QString &path);
    Q_INVOKABLE QString text() const { return m_text; }
    Q_INVOKABLE void setText(const QString &text);
    Q_INVOKABLE void reload();
    void classBegin() override {}
    void componentComplete() override;
signals:
    void pathChanged();
    void watchChangesChanged();
    void printErrorsChanged();
    void loaded();
    void loadFailed();
    void saved();
    void fileChanged();
private:
    void watch();
    QString stamp() const;
    QString m_path, m_text, m_stamp;
    bool m_watch = false, m_print = true, m_ready = false;
    QFileSystemWatcher m_watcher;
    QTimer m_calm;
};

// one line of JSON in, the answer out
class IpcHandler : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString target MEMBER m_target NOTIFY targetChanged)
public:
    explicit IpcHandler(QObject *parent = nullptr);
    ~IpcHandler() override;
    static bool listen(const QString &name);
    static bool ask(const QString &name, const QStringList &call, QString *answer = nullptr);
signals:
    void targetChanged();
private:
    static QString answer(const QStringList &call);
    QString m_target;
    static QList<IpcHandler *> s_all;
};
