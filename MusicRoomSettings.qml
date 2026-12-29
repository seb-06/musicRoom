import QtQuick
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

PluginSettings {
    pluginId: "musicRoom"

    Column {
        width: parent?.width ?? 0
        spacing: Theme.spacingM

        StyledText {
            width: parent.width
            text: "Room, pets, covers, turntable, lyrics and colours have their own app. Everything is saved in ~/.config/musicroom/settings.lua."
            wrapMode: Text.WordWrap
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeMedium
        }
        DButton {
            text: "Open settings"
            iconName: "tune"
            onClicked: Quickshell.execDetached([decodeURIComponent(Qt.resolvedUrl("bin/musicroom").toString().replace("file://", ""))])
        }
    }
}
