import QtQuick

Column {
    id: root

    property string path
    property bool usable: true
    property bool open: false
    readonly property bool fixed: Hub.locked(path)
    readonly property string value: Hub.value(path) ?? ""
    readonly property var all: Qt.fontFamilies().filter(f => !f.startsWith(".") && !/emoji|symbol|icons?$|dingbats|barcode/i.test(f))
    readonly property var found: open ? all.filter(f => f.toLowerCase().includes(search.text.trim().toLowerCase())) : []

    width: parent?.width ?? 0
    spacing: 10
    opacity: usable ? 1 : 0.45

    Label {
        text: "Typeface"
        font.weight: Font.Medium
    }
    Lock {
        visible: root.fixed
    }
    Rectangle {
        width: parent.width
        height: 46
        radius: 15
        color: press.containsMouse ? Qt.tint(Hub.raised, Qt.alpha(Hub.ink, 0.06)) : Hub.raised
        border.width: press.ring ? 2 : 0
        border.color: Hub.accent
        Label {
            x: 16
            width: parent.width - 60
            anchors.verticalCenter: parent.verticalCenter
            text: root.value
            font.family: root.value
            font.pixelSize: 17
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }
        Icon {
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            name: "down"
            size: 18
            color: Hub.dim
            rotation: root.open ? 180 : 0
            Behavior on rotation {
                NumberAnimation {
                    duration: 160
                }
            }
        }
        Press {
            id: press
            anchors.fill: parent
            enabled: root.usable && !root.fixed
            onAct: {
                root.open = !root.open;
                if (root.open)
                    search.focusIn();
            }
        }
    }
    Rectangle {
        width: parent.width
        height: 284
        radius: 18
        visible: root.open
        color: Hub.back
        border.width: 1
        border.color: Hub.line

        Field {
            id: search
            x: 10
            y: 10
            width: parent.width - 20
            icon: "search"
            hint: "Search " + root.all.length + " fonts"
            onDone: {
                if (root.found.length > 0)
                    Hub.put(root.path, root.found[0]);
                root.open = false;
            }
            onAway: root.open = false
        }
        ListView {
            id: list
            x: 10
            y: 56
            width: parent.width - 20
            height: parent.height - 66
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.found
            delegate: Rectangle {
                required property string modelData
                width: list.width
                height: 38
                radius: 12
                color: modelData === root.value ? Hub.soft : over.containsMouse ? Hub.raised : "transparent"
                Label {
                    x: 14
                    width: parent.width - 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData
                    font.family: parent.modelData
                    font.pixelSize: 16
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                    color: parent.modelData === root.value ? Hub.softInk : Hub.ink
                }
                Press {
                    id: over
                    anchors.fill: parent
                    activeFocusOnTab: false
                    onAct: Hub.put(root.path, parent.modelData)
                }
            }
        }
        Label {
            anchors.centerIn: list
            visible: root.found.length === 0
            text: "No font with that name"
            color: Hub.dim
        }
    }
}
