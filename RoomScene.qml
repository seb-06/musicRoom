import QtQuick
import "palette.js" as Palette

Item {
    id: root

    property var artColors: []
    property string artUrl: ""
    property bool playing: false
    property bool animate: true
    property real progress: 0
    property string title: ""
    property string artist: ""
    property var lines: []
    property int activeIndex: -1
    property real lyricClock: 0
    property bool showLyrics: true
    property var weather: ({ rain: 1, snow: 0, fog: 0, cloud: 0.2, night: 0.5, thunder: false, moon: 0.5 })
    property int frameInterval: 33
    signal recordClicked

    readonly property real unit: Math.max(width / 1920, height / 1080)
    readonly property var palette: Palette.build(artColors)
    readonly property bool ready: roomImage.status === Image.Ready && maskImage.status === Image.Ready

    property real time: 0
    property real spin: 0
    property real speed: playing ? 1 : 0
    Behavior on speed {
        NumberAnimation {
            duration: 1400
            easing.type: Easing.InOutQuad
        }
    }

    Timer {
        property real last: 0
        interval: root.frameInterval
        repeat: true
        running: root.animate
        onRunningChanged: last = 0
        onTriggered: {
            const now = Date.now();
            const dt = last > 0 ? Math.min(0.1, (now - last) / 1000) : 0;
            last = now;
            root.time = (root.time + dt) % 3600;
            root.spin = (root.spin + dt * root.speed * 3.4907) % (Math.PI * 2);
        }
    }

    Image {
        id: roomImage
        source: Qt.resolvedUrl("assets/room.png")
        visible: false
        mipmap: true
        asynchronous: true
    }
    Image {
        id: maskImage
        source: Qt.resolvedUrl("assets/mask.png")
        visible: false
        mipmap: true
        asynchronous: true
    }

    component Cover: Image {
        visible: false
        mipmap: true
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(640, 640)
    }
    Cover {
        id: coverA
        onStatusChanged: root.settle()
    }
    Cover {
        id: coverB
        onStatusChanged: root.settle()
    }
    property bool frontIsA: true
    property string wanted: ""
    readonly property Image front: frontIsA ? coverA : coverB
    readonly property Image back: frontIsA ? coverB : coverA

    onArtUrlChanged: {
        wanted = artUrl;
        if (artUrl === "" || front.source.toString() === artUrl)
            return;
        fade.stop();
        back.source = artUrl;
        settle();
    }
    function settle() {
        if (wanted === "" || back.source.toString() !== wanted || back.status !== Image.Ready)
            return;
        wanted = "";
        frontIsA = !frontIsA;
        scene.artMix = 0;
        fade.restart();
    }

    ShaderEffect {
        id: scene
        width: 1920 * root.unit
        height: 1080 * root.unit
        anchors.centerIn: parent
        blending: false

        property var room: roomImage
        property var mask: maskImage
        property var art: root.front
        property var oldArt: root.back
        property real time: root.time
        property real spin: root.spin
        property real artMix: 1
        property real rain: root.weather.rain
        property real snow: root.weather.snow
        property real fog: root.weather.fog
        property real cloud: root.weather.cloud
        property real night: root.weather.night
        property real moon: root.weather.moon
        property real flash: 0
        component Ease: NumberAnimation {
            duration: 4000
            easing.type: Easing.InOutQuad
        }
        Behavior on rain { Ease {} }
        Behavior on snow { Ease {} }
        Behavior on fog { Ease {} }
        Behavior on cloud { Ease {} }
        Behavior on night { Ease {} }
        property real lamp: 0.5 * Math.sin(root.time * 0.7) + 0.3 * Math.sin(root.time * 1.9 + 1)
        property real hasArt: root.front.status === Image.Ready ? 1 : 0
        property real hasOldArt: root.back.status === Image.Ready ? 1 : 0

        property color a0: root.palette.ambient[0]
        property color a1: root.palette.ambient[1]
        property color a2: root.palette.ambient[2]
        property color a3: root.palette.ambient[3]
        property color a4: root.palette.ambient[4]
        property color g0: root.palette.glow[0]
        property color g1: root.palette.glow[1]
        property color g2: root.palette.glow[2]
        property color g3: root.palette.glow[3]
        property color g4: root.palette.glow[4]
        property color w0: root.palette.wood[0]
        property color w1: root.palette.wood[1]
        property color w2: root.palette.wood[2]
        property color w3: root.palette.wood[3]
        property color w4: root.palette.wood[4]

        component Drift: ColorAnimation {
            duration: 1800
            easing.type: Easing.InOutQuad
        }
        Behavior on a0 { Drift {} }
        Behavior on a1 { Drift {} }
        Behavior on a2 { Drift {} }
        Behavior on a3 { Drift {} }
        Behavior on a4 { Drift {} }
        Behavior on g0 { Drift {} }
        Behavior on g1 { Drift {} }
        Behavior on g2 { Drift {} }
        Behavior on g3 { Drift {} }
        Behavior on g4 { Drift {} }
        Behavior on w0 { Drift {} }
        Behavior on w1 { Drift {} }
        Behavior on w2 { Drift {} }
        Behavior on w3 { Drift {} }
        Behavior on w4 { Drift {} }

        Timer {
            interval: 9000
            repeat: true
            running: root.weather.thunder && root.animate
            onTriggered: {
                interval = 7000 + Math.random() * 16000;
                strike.restart();
            }
        }
        SequentialAnimation {
            id: strike
            NumberAnimation { target: scene; property: "flash"; to: 0.55; duration: 70 }
            NumberAnimation { target: scene; property: "flash"; to: 0.15; duration: 110 }
            NumberAnimation { target: scene; property: "flash"; to: 0.45; duration: 60 }
            NumberAnimation { target: scene; property: "flash"; to: 0; duration: 900; easing.type: Easing.OutQuad }
        }

        fragmentShader: Qt.resolvedUrl("shaders/room.frag.qsb")

        NumberAnimation on artMix {
            id: fade
            running: false
            from: 0
            to: 1
            duration: 1400
            easing.type: Easing.InOutQuad
        }
    }

    Item {
        width: 1920
        height: 1080
        anchors.centerIn: parent
        scale: root.unit

        LyricsPane {
            x: 978
            y: 68
            width: 610
            height: 540
            lines: root.lines
            activeIndex: root.activeIndex
            clock: root.lyricClock
            shown: root.showLyrics
            title: root.title
            artist: root.artist
            progress: root.progress
            ink: Palette.sample([scene.a0, scene.a1, scene.a2, scene.a3, Qt.lighter(scene.a4, 1.12)], 1)
            lit: Qt.lighter(scene.g4, 1.04)
            shade: Qt.alpha(scene.a0, 0.55)
        }

        Tonearm {
            anchors.fill: parent
            down: root.playing
            progress: root.progress
            shadowColor: Qt.alpha(scene.a0, 0.45)
            dark: scene.a1
            metal: scene.a3
            shine: scene.g4
            warm: scene.g1
        }

        MouseArea {
            x: 790
            y: 625
            width: 500
            height: 270
            cursorShape: Qt.PointingHandCursor
            onClicked: root.recordClicked()
        }
    }
}
