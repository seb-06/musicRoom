#include "mpris.h"

void MprisPlayer::take(const QVariantMap &values) {
    const int was = state();
    const qint64 at = qint64(position() * 1e6);
    for (auto one = values.begin(); one != values.end(); ++one)
        m_values[one.key()] = one.value();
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

void MprisPlayer::anchor(qint64 at) {
    m_at = at;
    m_since.restart();
    emit positionChanged();
}

qreal MprisPlayer::position() const {
    const qreal rate = m_values.value("Rate", 1.0).toDouble();
    const qreal at = m_at / 1e6 + (isPlaying() ? m_since.nsecsElapsed() / 1e9 * (rate > 0 ? rate : 1) : 0);
    return lengthSupported() ? qMin(at, length()) : at;
}

void MprisPlayer::setPosition(qreal seconds) {
    const qint64 at = qint64(seconds * 1e6);
    jump(at);
    anchor(at);
}

int MprisPlayer::state() const {
    const QString status = m_values.value("PlaybackStatus").toString();
    return status == "Playing" ? MprisPlaybackState::Playing : status == "Paused" ? MprisPlaybackState::Paused : MprisPlaybackState::Stopped;
}
