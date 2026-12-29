import QtQuick

Item {
    id: root

    property bool playing: false
    property real progress: 0
    property bool curved: true
    property bool animate: true
    property bool resting: false
    property real unit: 1
    property int patience: 8000
    readonly property var frame: [1030, 530, 480, 420]
    readonly property alias picture: baked

    readonly property real parked: -4
    readonly property real cradle: 0.3
    // from here on the needle is off the record
    readonly property real clear: 0.04
    readonly property bool moving: travel.running || lifting.running
    property bool held: false

    property real angle: parked
    property real raised: cradle
    property real lever: 0
    property bool down: false

    function angleFor(at) {
        const reach = 25.6, outer = 14.4, inner = 6.3;
        const dx = 28.5 - 5.5, dz = 10.6 - 0.4;
        const radius = outer + (inner - outer) * Math.min(1, Math.max(0, at));
        const d = Math.hypot(dx, dz);
        return -(Math.atan2(dx, dz) - Math.acos((reach * reach + d * d - radius * radius) / (2 * reach * d))) * 180 / Math.PI;
    }

    // a point of the tube in the room, so far from the pivot
    function point(along, a, high) {
        const s = Math.sin(a * Math.PI / 180), c = Math.cos(a * Math.PI / 180);
        const v = Math.min(1, Math.max(0, (along / 25.6 - 0.08) / 0.753));
        const aside = 1.72 * v + (curved ? 1.9 * Math.sin(Math.PI * v * v * (1.5 - 0.5 * v)) : 0);
        return {
            x: 28.5 + along * s + aside * c,
            y: 13.6 + (-0.45 + 1.25 * high) / 25.6 * along,
            z: 10.6 - along * c + aside * s
        };
    }

    // somebody else moves the arm
    function seize() {
        homing.stop();
        lifting.stop();
        travel.stop();
        held = true;
        down = false;
    }

    function release() {
        held = false;
        if (Math.abs(angle - parked) < 0.01)
            place(parked, true);
        follow();
    }

    function place(to, land) {
        travel.stop();
        lifting.stop();
        angle = to;
        raised = to === parked ? cradle : land ? 0 : 1;
        lever = land || to === parked ? 0 : 1;
        down = land && to !== parked;
    }

    function go(to) {
        if (!animate) {
            place(to, true);
            return;
        }
        if (travel.running && Math.abs(travel.to - to) < 1)
            return;
        lifting.stop();
        travel.stop();
        down = false;
        travel.to = to;
        travel.there = Math.abs(to - angle) < 1;
        travel.start();
    }

    function settle() {
        held = false;
        homing.stop();
        lifting.stop();
        travel.stop();
        place(resting ? angleFor(0.5) : playing ? angleFor(progress) : parked, true);
    }

    function track() {
        if (!playing || resting || held)
            return;
        const to = angleFor(progress);
        if (down && Math.abs(to - angle) < 1)
            angle = to;
        else if (down || !travel.running || Math.abs(travel.to - to) >= 1)
            go(to);
    }

    function follow() {
        homing.stop();
        if (resting || held) {
            return;
        } else if (playing) {
            track();
        } else if (angle === parked && !travel.running) {
            return;
        } else if (!animate) {
            place(parked, true);
        } else {
            travel.stop();
            down = false;
            lifting.start();
            homing.start();
        }
    }

    onRestingChanged: settle()
    onPlayingChanged: follow()
    onProgressChanged: track()
    onAnimateChanged: if (!animate && moving)
        settle()
    Component.onCompleted: animate && !resting ? place(parked, true) : settle()

    Timer {
        id: settled
        interval: 900
        running: true
        onTriggered: root.follow()
    }

    Timer {
        id: homing
        interval: root.patience
        onTriggered: root.go(root.parked)
    }

    component Lift: ParallelAnimation {
        NumberAnimation {
            target: root
            property: "lever"
            to: 1
            duration: 380 * (1 - root.lever)
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root
            property: "raised"
            to: 1
            duration: 720 * Math.abs(1 - root.raised)
            easing.type: Easing.InOutSine
        }
    }

    Lift {
        id: lifting
    }

    SequentialAnimation {
        id: travel
        property real to: root.parked
        // it may be hovering in the right place already
        property bool there: false
        Lift {}
        PauseAnimation {
            duration: travel.there ? 0 : 120
        }
        NumberAnimation {
            target: root
            property: "angle"
            to: travel.to
            duration: travel.there ? 120 : 380 + 42 * Math.abs(travel.to - root.angle)
            easing.type: Easing.InOutSine
        }
        PauseAnimation {
            duration: travel.there ? 0 : 260
        }
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "lever"
                to: 0
                duration: 420
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: root
                property: "raised"
                to: travel.to === root.parked ? root.cradle : 0
                duration: travel.to === root.parked ? 500 : 1150
                easing.type: Easing.InOutSine
            }
        }
        ScriptAction {
            script: {
                root.down = travel.to !== root.parked;
                root.track();
            }
        }
    }

    ShaderEffect {
        id: model
        width: root.frame[2] * root.unit
        height: root.frame[3] * root.unit
        visible: false
        blending: false
        property real angle: root.angle * Math.PI / 180
        property real raised: root.raised
        property real lever: root.lever
        property real curved: root.curved ? 1 : 0
        property real grid: root.moving || root.held && !root.down ? 2 : 3
        property vector4d frame: Qt.vector4d(root.frame[0], root.frame[1], root.frame[2], root.frame[3])
        fragmentShader: Qt.resolvedUrl("../shaders/arm.frag.qsb")
    }

    ShaderEffectSource {
        id: baked
        sourceItem: model
        visible: false
    }
}
