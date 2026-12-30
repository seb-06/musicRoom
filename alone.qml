//@ pragma AppId musicroom-room

import QtQuick
import Quickshell
import "hosts" as Hosts

ShellRoot {
    Room {
        host: Hosts.Alone {}
    }

    Component.onCompleted: Quickshell.watchFiles = false
}
