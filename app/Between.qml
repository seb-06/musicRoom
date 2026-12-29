import QtQuick

Item {
    id: root

    property string path
    property string label
    property string note: ""
    property real from: 0
    property real to: 1
    property real step: 0.05
    property var show: (a, b) => a === b ? String(a) : a + " to " + b
    property bool usable: true

    readonly property bool fixed: Hub.locked(path)
    readonly property var value: Hub.value(path) ?? [from, to]
    readonly property var usual: Hub.plain(path)
    readonly property bool changed: usual !== undefined && [0, 1].some(i => Math.abs(usual[i] - value[i]) > step / 4)

    function place(v) {
        return Math.min(1, Math.max(0, (v - from) / (to - from)));
    }
    function near(at) {
        return Number((from + Math.round(Math.min(1, Math.max(0, at)) * (to - from) / step) * step).toFixed(4));
    }
    function span(a, b) {
        Hub.put(path, [Math.min(a, b), Math.max(a, b)]);
    }

    width: parent?.width ?? 0
    implicitHeight: head.height + (hint.visible ? hint.height + 2 : 0) + 34 + (lock.visible ? lock.height + 4 : 0)
    opacity: usable ? 1 : 0.45

    Item {
        id: head
        width: parent.width
        height: 22
        Label {
            text: root.label
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Item {
                width: 22
                height: 22
                visible: root.changed && root.usable && !root.fixed
                Icon {
                    anchors.centerIn: parent
                    name: "undo"
                    size: 15
                    color: back.containsMouse || back.ring ? Hub.accent : Hub.dim
                }
                Press {
                    id: back
                    anchors.fill: parent
                    onAct: Hub.put(root.path, root.usual)
                }
            }
            Label {
                text: root.show(root.value[0], root.value[1])
                color: Hub.accent
                font.weight: Font.DemiBold
                wrapMode: Text.NoWrap
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    Label {
        id: hint
        y: 24
        width: parent.width
        visible: text !== ""
        text: root.note
        font.pixelSize: 13
        color: Hub.dim
    }
    Lock {
        id: lock
        y: hint.visible ? hint.y + hint.height + 4 : 26
        visible: root.fixed
    }

    Item {
        id: track
        anchors.bottom: parent.bottom
        width: parent.width
        height: 28
        opacity: root.fixed ? 0.5 : 1
        readonly property real room: width - 20
        readonly property real low: root.place(root.value[0])
        readonly property real high: root.place(root.value[1])

        Rectangle {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 8
            height: 6
            radius: 3
            color: Hub.line
        }
        Repeater {
            model: root.usual ?? []
            Rectangle {
                required property real modelData
                x: 10 + track.room * root.place(modelData) - 1
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 14
                radius: 1
                color: Hub.dim
                opacity: 0.6
            }
        }
        Rectangle {
            x: 10 + track.room * track.low
            anchors.verticalCenter: parent.verticalCenter
            width: track.room * (track.high - track.low)
            height: 6
            color: Hub.accent
        }

        component Half: Item {
            property int which: 0
            property alias disc: disc
            clip: true
            Rectangle {
                id: disc
                x: parent.which === 0 ? 0 : -parent.width
                width: parent.width * 2
                height: parent.height
                radius: height / 2
                color: Hub.accent
            }
        }
        component Grip: Item {
            id: grip
            property int which: 0
            readonly property bool held: drag.pressed && drag.which === which
            x: 10 + track.room * (which === 0 ? track.low : track.high) - (which === 0 ? width : 0)
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 20
            transformOrigin: which === 0 ? Item.Right : Item.Left
            scale: held ? 1.2 : drag.containsMouse && !drag.pressed && drag.nearest === which ? 1.1 : 1
            Behavior on scale {
                NumberAnimation {
                    duration: 120
                }
            }
            activeFocusOnTab: root.usable && !root.fixed
            Half {
                anchors.fill: parent
                which: grip.which
            }
            Half {
                x: grip.which === 0 ? -4 : 0
                y: -4
                width: 14
                height: 28
                which: grip.which
                disc.color: "transparent"
                disc.border.width: 2
                disc.border.color: Hub.accent
                visible: grip.activeFocus && Hub.keys
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                    Hub.keys = true;
                const way = event.key === Qt.Key_Right || event.key === Qt.Key_Up ? 1 : event.key === Qt.Key_Left || event.key === Qt.Key_Down ? -1 : 0;
                if (way === 0)
                    return;
                const [a, b] = root.value, to = root.near(root.place(which === 0 ? a : b) + way * root.step / (root.to - root.from));
                root.span(which === 0 ? Math.min(to, b) : a, which === 0 ? b : Math.max(to, a));
                event.accepted = true;
            }
        }
        Grip {
            id: least
        }
        Grip {
            id: most
            which: 1
        }

        MouseArea {
            id: drag
            property real other: 0
            property int which: 0
            readonly property int nearest: closest(mouseX)
            function closest(x) {
                const at = (x - 10) / track.room;
                return at < track.low ? 0 : at > track.high ? 1 : at - track.low < track.high - at ? 0 : 1;
            }
            function follow(x) {
                const to = root.near((x - 10) / track.room);
                if (to !== other)
                    which = to < other ? 0 : 1;
                root.span(to, other);
            }
            anchors.fill: parent
            enabled: root.usable && !root.fixed
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => {
                Hub.keys = false;
                which = closest(mouse.x);
                other = root.value[1 - which];
                (which === 0 ? least : most).forceActiveFocus(Qt.MouseFocusReason);
                follow(mouse.x);
            }
            onPositionChanged: mouse => {
                if (pressed)
                    follow(mouse.x);
            }
        }
    }
}
