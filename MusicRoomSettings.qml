import QtQuick
import qs.Modules.Plugins

PluginSettings {
    pluginId: "musicRoom"

    ToggleSetting {
        settingKey: "recolor"
        label: "Recolour the system"
        description: "Use the album cover as the matugen source while music plays, then go back to the wallpaper"
        defaultValue: true
    }
    ToggleSetting {
        settingKey: "lyrics"
        label: "Lyrics"
        description: "Show synced lyrics on the window"
        defaultValue: true
    }
    SelectionSetting {
        settingKey: "sky"
        label: "Outside the window"
        description: "Local weather uses the location and provider already set in the shell"
        options: [
            {
                label: "Local weather",
                value: "local"
            },
            {
                label: "Always rain",
                value: "rain"
            }
        ]
        defaultValue: "local"
    }
    SliderSetting {
        settingKey: "linger"
        label: "Stay after pausing"
        description: "Seconds before the normal wallpaper returns"
        defaultValue: 20
        minimum: 2
        maximum: 120
        unit: "s"
    }
}
