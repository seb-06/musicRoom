import QtQuick

Row {
    spacing: 6

    Icon {
        name: "lock"
        size: 15
        color: Hub.accent
    }
    Label {
        text: "Set by your own code in settings.lua"
        font.pixelSize: 12
        color: Hub.accent
        wrapMode: Text.NoWrap
    }
}
