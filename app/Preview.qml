import QtQuick
import Quickshell.Widgets
import "../scene" as Scene

ClippingRectangle {
    id: root

    property bool whole: false
    readonly property var spot: whole ? Hub.spots.all : Hub.spots[Hub.spot]
    readonly property real aspect: width / Math.max(1, height)
    readonly property real across: Math.min(1920, 1080 * aspect, Math.max(spot[2], spot[3] * aspect, width / 1.15))
    readonly property real sceneWidth: Math.min(2560, Math.ceil(width * 1.3 / 320) * 320)

    property real camW: across
    property real camX: spot[0]
    property real camY: spot[1]
    readonly property real camH: camW / aspect
    readonly property real zoom: width / camW
    component Glide: NumberAnimation {
        duration: 850
        easing.type: Easing.InOutCubic
    }
    Behavior on camW {
        enabled: root.settled
        Glide {}
    }
    Behavior on camX {
        enabled: root.settled
        Glide {}
    }
    Behavior on camY {
        enabled: root.settled
        Glide {}
    }
    property bool settled: false
    Timer {
        interval: 600
        running: Hub.ready
        onTriggered: root.settled = true
    }

    radius: 24
    color: Hub.card

    readonly property var words: ["This is where the lyrics go", "one line at a time, and the one being sung", "lights up word by word", "The next ones wait below", "until it is their turn"]
    readonly property var lines: words.map((text, i) => {
        const parts = text.split(" ");
        return {
            t: i * 5,
            x: text,
            parts: [
                {
                    x: text,
                    background: false,
                    w: parts.map((w, k) => ({
                                t: i * 5 + k * 4 / parts.length,
                                x: w + (k < parts.length - 1 ? " " : "")
                            }))
                }
            ]
        };
    })
    property real clock: 6
    Timer {
        interval: 60
        repeat: true
        running: root.visible && root.Window.active
        onTriggered: root.clock = (root.clock + 0.06) % 25
    }

    Loader {
        active: Hub.ready && root.width > 10
        width: root.sceneWidth
        height: width * 9 / 16
        transformOrigin: Item.TopLeft
        scale: root.zoom * 1920 / width
        x: -Math.max(0, Math.min(1920 - root.camW, root.camX - root.camW / 2)) * root.zoom
        y: -Math.max(0, Math.min(1080 - root.camH, root.camY - root.camH / 2)) * root.zoom
        opacity: item?.ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 500
            }
        }

        sourceComponent: Scene.RoomScene {
            readonly property bool sample: !Hub.music || Hub.telly && !Hub.video
            settings: Hub.values
            animate: root.Window.active
            video: Hub.video || Hub.telly
            playing: sample ? true : Hub.news.playing
            artColors: Hub.roomColors
            artUrl: Hub.telly && sample ? "" : Hub.art
            history: Hub.library.previous
            crateArt: Hub.library.crate
            looks: Hub.moods.looks
            progress: 0.32
            length: Hub.news.length || 214
            title: !sample ? Hub.news.title : Hub.telly ? "A video without a picture" : "Song title"
            artist: !sample ? Hub.news.artist : Hub.telly ? "Its channel" : "Artist"
            album: !sample ? Hub.news.album : Hub.telly ? "" : "Album"
            lines: Hub.value("text.lyrics") && !video ? root.lines : []
            activeIndex: Math.floor(root.clock / 5)
            lyricClock: root.clock
            weather: Hub.weather
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.whole = !root.whole
    }
    Connections {
        target: Hub
        function onSpotChanged() {
            root.whole = false;
        }
    }

    Rectangle {
        x: 14
        y: parent.height - height - 14
        width: tag.implicitWidth + 26
        height: 30
        radius: 15
        color: Qt.rgba(0, 0, 0, 0.42)
        Label {
            id: tag
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.width - 60)
            text: Hub.telly && !Hub.video ? "This is how a video without a picture looks" : Hub.music ? Hub.news.title + (Hub.news.artist ? ", " + Hub.news.artist : "") : "Nothing is playing, so this is an example"
            color: "white"
            font.pixelSize: 13
            font.weight: Font.Medium
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }
    }
}
