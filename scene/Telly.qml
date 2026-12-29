import QtQuick
import QtQuick.Shapes
import "../assets/layers.js" as Painted

Item {
    id: root

    property string picture: ""
    property string title: ""
    property string channel: ""
    property string family: "Inter Display"
    property bool playing: false
    property bool canNext: true
    property bool canPrevious: true
    property bool canSeek: true
    property bool usable: true
    property bool still: false
    property real progress: 0
    property real length: 0
    property color back
    property color ink
    property color lit

    property string over: ""
    property bool held: false
    property real aim: -1
    readonly property bool timed: length > 0
    readonly property real shown: Math.min(1, Math.max(0, aim >= 0 ? aim : progress))
    readonly property var bar: [164, 569, 632]

    signal toggle
    signal next
    signal previous
    signal seek(real at)

    width: 960
    height: 720

    function locate(x, y) {
        const m = Painted.data.tube.plane, w = m[6] * x + m[7] * y + m[8];
        const cx = (m[0] * x + m[1] * y + m[2]) / w - 0.5, cy = (m[3] * x + m[4] * y + m[5]) / w - 0.5;
        const bulge = Painted.data.tube.bulge, grow = (1 + bulge * (cx * cx + cy * cy)) / (1 + bulge / 4);
        return Qt.point((cx * grow + 0.5) * width, (cy * grow + 0.5) * height);
    }

    function find(p) {
        if (!usable || p.x < 0 || p.y < 0 || p.x > width || p.y > height)
            return "";
        if (p.y < 540)
            return "toggle";
        if (Math.abs(p.y - bar[1]) < 19 && p.x > bar[0] - 16 && p.x < bar[0] + bar[2] + 16)
            return canSeek && timed ? "seek" : "";
        const near = (key, r) => Math.hypot(p.x - key.x - key.width / 2, p.y - key.y - key.height / 2) < r;
        return near(back_, 38) ? canPrevious ? "previous" : "" : near(main, 48) ? "toggle" : near(forth, 38) ? canNext ? "next" : "" : "";
    }

    function along(p) {
        return Math.min(1, Math.max(0, (p.x - bar[0]) / bar[2]));
    }

    function press(p) {
        over = find(p);
        held = over !== "";
        aim = over === "seek" ? along(p) : -1;
    }

    function move(p) {
        if (aim >= 0)
            aim = along(p);
        else
            over = find(p);
    }

    function release(p) {
        const what = over, at = aim;
        held = false;
        aim = -1;
        over = find(p);
        if (at >= 0)
            seek(at);
        else if (what === over && what === "toggle")
            toggle();
        else if (what === over && what === "next")
            next();
        else if (what === over && what === "previous")
            previous();
    }

    function leave() {
        if (aim < 0)
            over = "";
    }

    function clock(seconds) {
        const s = Math.max(0, Math.round(seconds)), h = Math.floor(s / 3600);
        const two = n => String(n).padStart(2, "0");
        return h > 0 ? h + ":" + two(Math.floor(s / 60) % 60) + ":" + two(s % 60) : Math.floor(s / 60) + ":" + two(s % 60);
    }

    // picture
    property string tuned: ""
    onPictureChanged: tune()
    onStillChanged: if (still)
        tune()
    Component.onCompleted: tuned = picture
    function tune() {
        if (still) {
            change.stop();
            tuned = picture;
        } else {
            change.restart();
        }
    }
    Timer {
        id: change
        interval: 520
        onTriggered: root.tuned = root.picture
    }
    Image {
        id: shot
        readonly property bool clear: status === Image.Ready && root.tuned === root.picture
        width: 960
        height: 540
        clip: true
        asynchronous: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(960, 540)
        source: root.tuned
        opacity: clear ? 1 : 0
        Behavior on opacity {
            enabled: !root.still
            NumberAnimation {
                duration: shot.clear ? 420 : 90
            }
        }
    }

    // paused
    Item {
        x: 480 - width / 2
        y: 270 - height / 2
        width: 148
        height: 148
        opacity: root.playing ? 0 : 1
        Behavior on opacity {
            enabled: !root.still
            NumberAnimation {
                duration: 180
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Qt.alpha(root.back, root.over === "toggle" ? 0.86 : 0.70)
        }
        Triangle {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 6
            size: 62
        }
    }

    component Triangle: Shape {
        property real size: 30
        property color tone: root.ink
        width: size * 0.86
        height: size
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: tone
            strokeColor: tone
            strokeWidth: size * 0.12
            joinStyle: ShapePath.RoundJoin
            startX: size * 0.08
            startY: size * 0.08
            PathLine {
                x: size * 0.80
                y: size * 0.50
            }
            PathLine {
                x: size * 0.08
                y: size * 0.92
            }
            PathLine {
                x: size * 0.08
                y: size * 0.08
            }
        }
    }

    // player
    Rectangle {
        y: 540
        width: 960
        height: 180
        color: root.back
    }
    Rectangle {
        id: track
        x: root.bar[0]
        y: root.bar[1] - height / 2
        width: root.bar[2]
        height: root.over === "seek" ? 14 : 10
        radius: height / 2
        color: Qt.alpha(root.ink, 0.24)
        opacity: root.timed ? 1 : 0.4
        Rectangle {
            width: Math.max(height, parent.width * root.shown)
            height: parent.height
            radius: parent.radius
            color: root.lit
            opacity: root.timed ? 1 : 0
        }
        Rectangle {
            x: parent.width * root.shown - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            radius: 13
            color: root.lit
            opacity: root.over === "seek" ? 1 : 0
        }
    }

    component Key: Rectangle {
        property string name
        property bool ready: true
        readonly property bool lively: root.over === name && ready
        width: 66
        height: 66
        radius: width / 2
        color: Qt.alpha(root.ink, lively ? root.held ? 0.34 : 0.24 : 0.12)
        opacity: ready ? 1 : 0.35
    }
    component Skip: Item {
        width: 32
        height: 28
        anchors.centerIn: parent
        Triangle {
            size: 28
        }
        Rectangle {
            x: 26
            y: 1
            width: 5
            height: 26
            radius: 2
            color: root.ink
        }
    }
    Key {
        id: back_
        name: "previous"
        ready: root.canPrevious && root.usable
        x: 56
        y: 608
        Skip {
            rotation: 180
        }
    }
    Key {
        id: main
        name: "toggle"
        ready: root.usable
        x: 134
        y: 599
        width: 84
        height: 84
        color: lively ? Qt.lighter(root.lit, root.held ? 0.92 : 1.12) : root.lit
        Triangle {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: 3
            size: 36
            tone: root.back
            opacity: root.playing ? 0 : 1
        }
        Row {
            anchors.centerIn: parent
            spacing: 9
            opacity: root.playing ? 1 : 0
            Repeater {
                model: 2
                Rectangle {
                    width: 10
                    height: 34
                    radius: 3
                    color: root.back
                }
            }
        }
    }
    Key {
        id: forth
        name: "next"
        ready: root.canNext && root.usable
        x: 230
        y: 608
        Skip {}
    }

    component Words: Text {
        color: root.ink
        font.family: root.family
        elide: Text.ElideRight
        textFormat: Text.PlainText
        renderType: Text.QtRendering
    }
    TextMetrics {
        id: measure
        text: root.title
        font.family: root.family
        font.pixelSize: 32
        font.weight: Font.Bold
    }
    Column {
        x: 326
        y: 645 - height / 2
        width: 580
        spacing: 1
        Words {
            id: name
            width: parent.width
            text: root.title
            font.pixelSize: measure.advanceWidth > width ? 28 : 32
            font.weight: Font.Bold
            lineHeight: 0.95
            wrapMode: Text.Wrap
            maximumLineCount: 2
        }
        Words {
            width: parent.width
            text: root.channel
            font.pixelSize: 24
            font.weight: Font.Medium
            opacity: 0.74
        }
    }
    component Time: Words {
        y: root.bar[1] - height / 2
        font.pixelSize: 24
        font.weight: Font.Medium
        font.features: ({
                tnum: 1
            })
        opacity: root.timed ? 0.86 : 0
    }
    Time {
        x: root.bar[0] - 18 - width
        text: root.clock(root.shown * root.length)
    }
    Time {
        x: root.bar[0] + root.bar[2] + 18
        text: root.clock(root.length)
    }
}
