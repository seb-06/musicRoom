import QtQuick
import qs.Modules.Plugins
import "hosts" as Hosts

PluginComponent {
    Room {
        host: Hosts.Dms {}
    }
}
