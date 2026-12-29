import QtQuick

Rectangle {
    id: root

    property alias text: input.text
    property string hint: ""
    property string icon: ""
    readonly property bool busy: input.activeFocus
    signal done
    signal away

    function focusIn() {
        input.forceActiveFocus();
    }

    implicitWidth: 240
    implicitHeight: 38
    radius: 19
    color: Hub.raised
    border.width: input.activeFocus ? 2 : 0
    border.color: Hub.accent

    Icon {
        id: mark
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        visible: root.icon !== ""
        name: root.icon
        size: 17
        color: Hub.dim
    }
    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: mark.visible ? 38 : 16
        anchors.rightMargin: 16
        verticalAlignment: TextInput.AlignVCenter
        color: Hub.ink
        selectionColor: Hub.accent
        selectedTextColor: Hub.accentInk
        font.family: Hub.family
        font.pixelSize: 14
        clip: true
        activeFocusOnTab: true
        onAccepted: root.done()
        Keys.onEscapePressed: root.away()
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === "" && !input.inputMethodComposing
            text: root.hint
            color: Hub.dim
            opacity: 0.8
            wrapMode: Text.NoWrap
        }
        HoverHandler {
            cursorShape: Qt.IBeamCursor
        }
    }
}
