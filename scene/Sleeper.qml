import QtQuick

QtObject {
    id: root

    property real period: 3
    property var tempo: [1, 1]
    property bool awake: true

    property real phase: 0
    property real wait: 5
    property real since: 9
    property real force: 1

    readonly property real breath: {
        const ease = t => t * t * (3 - 2 * t);
        if (phase < 0.40)
            return ease(phase / 0.40);
        return phase < 0.88 ? 1 - ease((phase - 0.40) / 0.48) : 0;
    }
    readonly property real ear: swing(since)
    readonly property real tip: 1.5 * swing(since - 0.055)

    function swing(t) {
        return t <= 0 || t > 1.6 ? 0 : 1.7 * force * Math.exp(-t * tempo[1]) * Math.sin(2 * Math.PI * tempo[0] * t) * (1.6 - t) / 1.6;
    }

    function twitch(strength) {
        force = strength ?? 1;
        since = 0;
    }

    function advance(dt) {
        if (!awake)
            return;
        phase = (phase + dt / period) % 1;
        since = Math.min(9, since + dt);
        wait -= dt;
        if (wait <= 0) {
            twitch(0.65 + Math.random() * 0.45);
            wait = Math.random() < 0.3 ? 0.7 + Math.random() * 0.6 : 7 + Math.random() * 16;
        }
    }
}
