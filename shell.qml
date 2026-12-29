//@ pragma AppId musicroom

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "app"

ShellRoot {
    FloatingWindow {
        id: window
        title: "Music Room"
        implicitWidth: 1200
        implicitHeight: 860
        minimumSize: Qt.size(640, 520)
        color: Hub.back
        onClosed: Qt.quit()

        App {
            id: app
            anchors.fill: parent
        }
    }

    IpcHandler {
        target: "app"
        function open(section: string): void {
            if (section !== "")
                app.open(section);
            const mine = ToplevelManager.toplevels.values.find(t => t.appId === "musicroom");
            if (mine)
                mine.activate();
        }
    }

    Component.onCompleted: {
        Quickshell.watchFiles = false;
        const section = Quickshell.env("MUSICROOM_SECTION");
        if (section)
            app.open(section);
    }
}
