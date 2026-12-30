#include "mpris.h"
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusObjectPath>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>

static const QString OBJECT = "/org/mpris/MediaPlayer2", APP = "org.mpris.MediaPlayer2", PLAYER = "org.mpris.MediaPlayer2.Player", PROPERTIES = "org.freedesktop.DBus.Properties";

static QVariant plain(const QVariant &value) {
    if (value.metaType() == QMetaType::fromType<QDBusVariant>())
        return plain(value.value<QDBusVariant>().variant());
    if (value.metaType() == QMetaType::fromType<QDBusObjectPath>())
        return value.value<QDBusObjectPath>().path();
    if (value.metaType() == QMetaType::fromType<QDBusArgument>()) {
        const auto argument = value.value<QDBusArgument>();
        if (argument.currentType() == QDBusArgument::MapType) {
            QVariantMap out;
            const auto map = qdbus_cast<QVariantMap>(argument);
            for (auto one = map.begin(); one != map.end(); ++one)
                out[one.key()] = plain(one.value());
            return out;
        }
        return {};
    }
    return value;
}

MprisPlayer::MprisPlayer(const QString &name, QObject *parent) : QObject(parent), m_name(name) {
    m_since.start();
    auto bus = QDBusConnection::sessionBus();
    bus.connect(name, OBJECT, PROPERTIES, "PropertiesChanged", this, SLOT(onProperties(QString, QVariantMap, QStringList)));
    bus.connect(name, OBJECT, PLAYER, "Seeked", this, SLOT(onSeeked(qlonglong)));
}

void MprisPlayer::load(const std::function<void()> &ready) {
    const auto ask = [this](const QString &interface, const std::function<void(const QVariantMap &)> &then) {
        auto message = QDBusMessage::createMethodCall(m_name, OBJECT, PROPERTIES, "GetAll");
        message << interface;
        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(message, 5000), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [=] {
            watcher->deleteLater();
            const QDBusPendingReply<QVariantMap> reply = *watcher;
            then(reply.isError() ? QVariantMap() : reply.value());
        });
    };
    ask(APP, [=, this](const QVariantMap &app) {
        m_app = app;
        ask(PLAYER, [=, this](const QVariantMap &values) {
            take(values);
            if (values.contains("Position"))
                anchor(values["Position"].toLongLong());
            emit changed();
            if (ready)
                ready();
        });
    });
}

void MprisPlayer::take(const QVariantMap &values) {
    const int was = state();
    const qint64 at = qint64(position() * 1e6);
    for (auto one = values.begin(); one != values.end(); ++one)
        m_values[one.key()] = plain(one.value());
    if (state() != was || values.contains("Rate")) {
        anchor(at);
        emit stateChanged();
        askPosition();
    }
    if (values.contains("Metadata")) {
        const auto next = m_values.value("Metadata").toMap();
        const bool other = next.value("mpris:trackid") != m_meta.value("mpris:trackid") || next.value("xesam:title") != m_meta.value("xesam:title");
        if (next != m_meta) {
            m_meta = next;
            if (other)
                anchor(0);
            emit metadataChanged();
        }
        if (other)
            askPosition();
    }
}

void MprisPlayer::onProperties(const QString &interface, const QVariantMap &values, const QStringList &gone) {
    if (interface == APP) {
        for (auto one = values.begin(); one != values.end(); ++one)
            m_app[one.key()] = plain(one.value());
    } else if (interface == PLAYER) {
        take(values);
        if (gone.contains("Metadata") || gone.contains("PlaybackStatus"))
            load();
    }
    emit changed();
}

void MprisPlayer::anchor(qint64 at) {
    m_at = at;
    m_since.restart();
    emit positionChanged();
}

void MprisPlayer::onSeeked(qlonglong at) { anchor(at); }

// players do not say when it changes, only when somebody jumps
void MprisPlayer::askPosition() {
    auto message = QDBusMessage::createMethodCall(m_name, OBJECT, PROPERTIES, "Get");
    message << PLAYER << QString("Position");
    auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(message, 5000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [=, this] {
        watcher->deleteLater();
        const QDBusPendingReply<QDBusVariant> reply = *watcher;
        if (!reply.isError())
            anchor(reply.value().variant().toLongLong());
    });
}

qreal MprisPlayer::position() const {
    const qreal rate = m_values.value("Rate", 1.0).toDouble();
    const qreal at = m_at / 1e6 + (isPlaying() ? m_since.nsecsElapsed() / 1e9 * (rate > 0 ? rate : 1) : 0);
    return lengthSupported() ? qMin(at, length()) : at;
}

void MprisPlayer::setPosition(qreal seconds) {
    const qint64 at = qint64(seconds * 1e6);
    const QString track = m_meta.value("mpris:trackid").toString();
    if (track.startsWith('/'))
        call("SetPosition", {QVariant::fromValue(QDBusObjectPath(track)), at});
    else
        call("Seek", {at - qint64(position() * 1e6)});
    anchor(at);
}

int MprisPlayer::state() const {
    const QString status = m_values.value("PlaybackStatus").toString();
    return status == "Playing" ? MprisPlaybackState::Playing : status == "Paused" ? MprisPlaybackState::Paused : MprisPlaybackState::Stopped;
}

void MprisPlayer::call(const QString &method, const QVariantList &given) {
    auto message = QDBusMessage::createMethodCall(m_name, OBJECT, PLAYER, method);
    message.setArguments(given);
    QDBusConnection::sessionBus().send(message);
}

// ---

Mpris::Mpris(QObject *parent) : QObject(parent) {
    auto bus = QDBusConnection::sessionBus();
    if (!bus.isConnected())
        return;
    bus.connect("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "NameOwnerChanged", this, SLOT(onOwner(QString, QString, QString)));
    for (const QString &name : bus.interface()->registeredServiceNames().value())
        add(name);
}

void Mpris::onOwner(const QString &name, const QString &, const QString &now) {
    drop(name);
    if (!now.isEmpty())
        add(name);
}

void Mpris::add(const QString &name) {
    if (!name.startsWith(APP + ".") || m_known.contains(name))
        return;
    auto *player = m_known[name] = new MprisPlayer(name, this);
    player->load([this, name, player] {
        if (m_known.value(name) != player || m_list.all.contains(player))
            return;
        m_list.all << player;
        emit m_list.valuesChanged();
    });
}

void Mpris::drop(const QString &name) {
    MprisPlayer *player = m_known.take(name);
    if (!player)
        return;
    if (m_list.all.removeOne(player))
        emit m_list.valuesChanged();
    player->deleteLater();
}
