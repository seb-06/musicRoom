#pragma once
#include "windows.h"
#include <QElapsedTimer>
#include <functional>
#ifdef MEDIACONTROL
#include <QProcess>
#endif

namespace MprisPlaybackState { Q_NAMESPACE enum Enum { Stopped, Playing, Paused }; Q_ENUM_NS(Enum) }

// any website can name a song
inline QString brief(const QString &text) { return text.left(400); }

class MprisPlayer : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString dbusName MEMBER m_name CONSTANT)
    Q_PROPERTY(QString identity READ identity NOTIFY changed)
    Q_PROPERTY(QVariantMap metadata MEMBER m_meta NOTIFY metadataChanged)
    Q_PROPERTY(QString trackTitle READ title NOTIFY metadataChanged)
    Q_PROPERTY(QString trackArtist READ artist NOTIFY metadataChanged)
    Q_PROPERTY(QString trackAlbum READ album NOTIFY metadataChanged)
    Q_PROPERTY(QString trackAlbumArtist READ albumArtist NOTIFY metadataChanged)
    Q_PROPERTY(QString trackArtUrl READ artUrl NOTIFY metadataChanged)
    Q_PROPERTY(qreal length READ length NOTIFY metadataChanged)
    Q_PROPERTY(bool lengthSupported READ lengthSupported NOTIFY metadataChanged)
    Q_PROPERTY(qreal position READ position WRITE setPosition NOTIFY positionChanged)
    Q_PROPERTY(int playbackState READ state NOTIFY stateChanged)
    Q_PROPERTY(bool isPlaying READ isPlaying NOTIFY stateChanged)
    Q_PROPERTY(bool canPlay READ canPlay NOTIFY changed)
    Q_PROPERTY(bool canPause READ canPause NOTIFY changed)
    Q_PROPERTY(bool canGoNext READ canGoNext NOTIFY changed)
    Q_PROPERTY(bool canGoPrevious READ canGoPrevious NOTIFY changed)
    Q_PROPERTY(bool canSeek READ canSeek NOTIFY changed)
public:
    MprisPlayer(const QString &name, QObject *parent);
    QString identity() const { return brief(m_app.value("Identity").toString()); }
    QString title() const { return brief(m_meta.value("xesam:title").toString()); }
    QString artist() const { return brief(m_meta.value("xesam:artist").toStringList().join(", ")); }
    QString album() const { return brief(m_meta.value("xesam:album").toString()); }
    QString albumArtist() const { return brief(m_meta.value("xesam:albumArtist").toStringList().join(", ")); }
    QString artUrl() const { return m_meta.value("mpris:artUrl").toString(); }
    bool lengthSupported() const { return m_meta.value("mpris:length").toLongLong() > 0; }
    qreal length() const { return lengthSupported() ? m_meta.value("mpris:length").toLongLong() / 1e6 : -1; }
    qreal position() const;
    void setPosition(qreal seconds);
    int state() const;
    bool isPlaying() const { return state() == MprisPlaybackState::Playing; }
    bool can(const char *what) const { return m_values.value("CanControl", true).toBool() && m_values.value(what).toBool(); }
    bool canPlay() const { return can("CanPlay"); }
    bool canPause() const { return can("CanPause"); }
    bool canGoNext() const { return can("CanGoNext"); }
    bool canGoPrevious() const { return can("CanGoPrevious"); }
    bool canSeek() const { return can("CanSeek"); }
    Q_INVOKABLE void play() { call("Play"); }
    Q_INVOKABLE void pause() { call("Pause"); }
    Q_INVOKABLE void togglePlaying() { call("PlayPause"); }
    Q_INVOKABLE void next() { call("Next"); }
    Q_INVOKABLE void previous() { call("Previous"); }
    void load(const std::function<void()> &ready = {});
#ifdef MEDIACONTROL
    void hear(const QVariantMap &now, const QString &art);
#endif
signals:
    void changed();
    void metadataChanged();
    void stateChanged();
    void positionChanged();
#ifndef MEDIACONTROL
private slots:
    void onProperties(const QString &interface, const QVariantMap &values, const QStringList &gone);
    void onSeeked(qlonglong at);
#endif
private:
    void jump(qint64 at);
    void call(const QString &method, const QVariantList &given = {});
    void take(const QVariantMap &values);
    void askPosition();
    void anchor(qint64 at);
    QString m_name;
    QVariantMap m_app, m_values, m_meta;
#ifdef MEDIACONTROL
    QVariantMap m_heard;
#endif
    qint64 m_at = 0;
    QElapsedTimer m_since;
};

class Mpris : public QObject {
    Q_OBJECT
    Q_PROPERTY(ObjectList *players READ players CONSTANT)
public:
    explicit Mpris(QObject *parent = nullptr);
    ObjectList *players() { return &m_list; }
#ifndef MEDIACONTROL
private slots:
    void onOwner(const QString &name, const QString &old, const QString &now);
#endif
private:
#ifdef MEDIACONTROL
    void listen();
    void hear(const QByteArray &line);
    QProcess m_stream;
    QVariantMap m_now;
    QString m_art;
#endif
    void add(const QString &name);
    void drop(const QString &name);
    ObjectList m_list;
    QHash<QString, MprisPlayer *> m_known;
};
