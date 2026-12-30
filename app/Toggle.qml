import QtQuick

Item {
    id: root

    property string path
    property string label
    property string note: ""
    property bool usable: true
    readonly property bool fixed: Hub.locked(path)
    property bool on: Hub.value(path) ?? false
    signal flipped(bool to)
    onFlipped: to => {
        if (path !== "")
            Hub.put(path, to);
    }

    width: parent?.width ?? 0
    implicitHeight: Math.max(28, words.implicitHeight)
    opacity: usable ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        anchors.margins: -8
        radius: 14
        color: "transparent"
        border.width: 2
        border.color: Hub.accent
        visible: press.ring
    }
    Column {
        id: words
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 64
        spacing: 2
        Label {
            width: parent.width
            text: root.label
            font.weight: Font.Medium
        }
        Label {
            width: parent.width
            text: root.note
            visible: text !== ""
            font.pixelSize: 13
            color: Hub.dim
        }
        Lock {
            visible: root.fixed
        }
    }
    Knob {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        on: root.on
        hover: press.containsMouse
        opacity: root.fixed ? 0.5 : 1
    }
    Press {
        id: press
        anchors.fill: parent
        enabled: root.usable && !root.fixed
        onAct: root.flipped(!root.on)
    }
}
