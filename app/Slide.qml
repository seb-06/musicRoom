import QtQuick

Item {
    id: root

    property string path
    property string label
    property string note: ""
    property real from: 0
    property real to: 1
    property real step: 0.05
    property var steps: []
    property var show: v => String(v)
    property bool usable: true

    readonly property bool fixed: Hub.locked(path)
    readonly property real value: Hub.value(path) ?? from
    readonly property var usual: Hub.plain(path)
    readonly property bool changed: usual !== undefined && Math.abs(usual - value) > step / 4

    function place(v) {
        if (steps.length === 0)
            return Math.min(1, Math.max(0, (v - from) / (to - from)));
        let i = steps.findIndex(s => s >= v);
        if (i < 0)
            i = steps.length - 1;
        const back = i > 0 ? (steps[i] - v) / (steps[i] - steps[i - 1]) : 0;
        return (i - back) / (steps.length - 1);
    }

    function put(at) {
        const x = Math.min(1, Math.max(0, at));
        Hub.put(path, steps.length > 0 ? steps[Math.round(x * (steps.length - 1))] : Number((from + Math.round(x * (to - from) / step) * step).toFixed(4)));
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
                text: root.show(root.value)
                color: Hub.accent
                font.weight: Font.DemiBold
                font.features: ({
                        tnum: 1
                    })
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
        readonly property real at: root.place(root.value)

        Rectangle {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 8
            height: 6
            radius: 3
            color: Hub.line
        }
        Rectangle {
            visible: root.usual !== undefined
            x: 10 + track.room * root.place(root.usual ?? 0) - 1
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 14
            radius: 1
            color: Hub.dim
            opacity: 0.6
        }
        Rectangle {
            readonly property real zero: root.from < 0 && root.steps.length === 0 ? root.place(0) : 0
            x: root.from < 0 ? 10 + track.room * Math.min(zero, track.at) : 4
            anchors.verticalCenter: parent.verticalCenter
            width: root.from < 0 ? track.room * Math.abs(track.at - zero) : 6 + track.room * track.at
            height: 6
            radius: 3
            color: Hub.accent
        }
        Rectangle {
            x: 10 + track.room * track.at - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 10
            color: Hub.accent
            scale: drag.pressed ? 1.15 : drag.containsMouse ? 1.08 : 1
            Behavior on scale {
                NumberAnimation {
                    duration: 120
                }
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: -4
                radius: 14
                color: "transparent"
                border.width: 2
                border.color: Hub.accent
                visible: drag.activeFocus && Hub.keys
            }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            enabled: root.usable && !root.fixed
            hoverEnabled: true
            preventStealing: true
            activeFocusOnTab: enabled
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => {
                Hub.keys = false;
                forceActiveFocus(Qt.MouseFocusReason);
                root.put((mouse.x - 10) / track.room);
            }
            onPositionChanged: mouse => {
                if (pressed)
                    root.put((mouse.x - 10) / track.room);
            }
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                    Hub.keys = true;
                const way = event.key === Qt.Key_Right || event.key === Qt.Key_Up ? 1 : event.key === Qt.Key_Left || event.key === Qt.Key_Down ? -1 : 0;
                if (way === 0)
                    return;
                root.put(track.at + way * (root.steps.length > 0 ? 1 / (root.steps.length - 1) : root.step / (root.to - root.from)));
                event.accepted = true;
            }
        }
    }
}
