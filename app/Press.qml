import QtQuick

MouseArea {
    id: root

    signal act
    readonly property bool ring: activeFocus && Hub.keys

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    activeFocusOnTab: enabled
    onPressed: {
        Hub.keys = false;
        forceActiveFocus(Qt.MouseFocusReason);
    }
    onClicked: act()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            Hub.keys = true;
        if ([Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
            if (!event.isAutoRepeat)
                act();
            event.accepted = true;
        }
    }
}
