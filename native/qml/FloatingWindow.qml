import QtQuick

Window {
    id: root
    property int implicitWidth: 800
    property int implicitHeight: 600
    property size minimumSize
    signal closed

    width: implicitWidth
    height: implicitHeight
    minimumWidth: minimumSize.width
    minimumHeight: minimumSize.height
    visible: true
    onClosing: closed()
}
