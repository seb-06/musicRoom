import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets

Item {
    id: root

    property bool playing: false
    property bool canNext: true
    property bool canPrevious: true
    property bool canSeek: true
    property real progress: 0
    property real length: 0
    property string title: ""
    property string artist: ""
    property string cover: ""
    property string family: "Inter Display"
    property Item room
    property real unit: 1
    property color ink
    property color pop

    property bool open: false
    readonly property bool busy: over.hovered || seeker.pressed
    readonly property real lip: 7
    readonly property real bleed: 44
    signal toggle
    signal next
    signal previous
    signal seek(real at)

    width: 300
    height: 316 + lip
    opacity: open ? 1 : 0
    visible: opacity > 0
    scale: open ? 1 : 0.9
    Behavior on opacity {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutQuad
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 340
            easing.type: Easing.OutBack
        }
    }

    function show() {
        open = true;
        rest.restart();
    }

    function hide() {
        open = false;
        rest.stop();
    }

    onBusyChanged: busy ? rest.stop() : open && rest.restart()
    Timer {
        id: rest
        interval: 4000
        onTriggered: root.open = false
    }

    function clock(seconds) {
        const s = Math.max(0, Math.round(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    HoverHandler {
        id: over
    }

    // acrylic
    RectangularShadow {
        anchors.fill: parent
        radius: face.radius
        blur: 48
        spread: 1
        offset.y: 18
        color: Qt.alpha(root.ink, 0.5)
    }

    ShaderEffectSource {
        id: behind
        width: root.width + 2 * root.bleed
        height: root.height + 2 * root.bleed
        visible: false
        sourceItem: root.visible ? root.room : null
        sourceRect: Qt.rect((root.x - root.bleed) * root.unit, (root.y - root.bleed) * root.unit, width * root.unit, height * root.unit)
        textureSize: Qt.size(Math.round(width / 2), Math.round(height / 2))
    }
    Item {
        id: outline
        width: behind.width
        height: behind.height
        visible: false
        layer.enabled: true
        Rectangle {
            x: root.bleed
            y: root.bleed
            width: root.width
            height: root.height
            radius: face.radius
        }
    }
    MultiEffect {
        x: -root.bleed
        y: -root.bleed
        width: behind.width
        height: behind.height
        source: behind
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 40
        saturation: 0.55
        maskEnabled: true
        maskSource: outline
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    Rectangle {
        anchors.fill: parent
        radius: face.radius
        color: Qt.rgba(1, 1, 1, 0.26)
    }
    ClippingRectangle {
        id: face
        width: parent.width
        height: parent.height - root.lip
        radius: 38
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Qt.rgba(1, 1, 1, 0.62)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(1, 1, 1, 0.42)
                }
            }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Qt.rgba(1, 1, 1, 0.13)
                strokeWidth: -1
                PathPolyline {
                    path: [Qt.point(0, 190), Qt.point(214, 0), Qt.point(300, 0), Qt.point(300, 6), Qt.point(0, 272)]
                }
            }
        }
    }
    Rectangle {
        anchors.fill: face
        radius: face.radius
        color: "transparent"
        border.width: 1.6
        border.color: Qt.rgba(1, 1, 1, 0.85)
    }

    // song
    ClippingRectangle {
        y: 22
        anchors.horizontalCenter: parent.horizontalCenter
        width: 58
        height: 58
        radius: 15
        color: Qt.alpha(root.ink, 0.12)
        Image {
            anchors.fill: parent
            source: root.cover
            sourceSize: Qt.size(192, 192)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            mipmap: true
        }
    }

    component Words: Text {
        color: root.ink
        font.family: root.family
        elide: Text.ElideRight
        textFormat: Text.PlainText
        renderType: Text.QtRendering
        horizontalAlignment: Text.AlignHCenter
    }
    Words {
        x: 24
        y: 89
        width: parent.width - 48
        text: root.title || "Nothing playing"
        font.pixelSize: 18
        font.weight: Font.Bold
    }
    Words {
        x: 24
        y: 112
        width: parent.width - 48
        text: root.artist
        font.pixelSize: 14
        font.weight: Font.Medium
        opacity: 0.72
    }

    // keys
    component Key: Item {
        id: key
        property bool main: false
        property bool usable: true
        property real glyph: 1
        default property alias drawing: board.data
        signal pressed
        height: width
        anchors.verticalCenter: parent.verticalCenter
        opacity: usable ? 1 : 0.4
        scale: area.pressed ? 0.93 : area.containsMouse && usable ? 1.04 : 1
        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutQuad
            }
        }
        RectangularShadow {
            anchors.fill: parent
            radius: width / 2
            blur: key.main ? 26 : 14
            offset.y: key.main ? 9 : 4
            color: key.main ? Qt.alpha(root.pop, 0.55) : Qt.alpha(root.ink, 0.20)
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: key.main ? Qt.darker(root.pop, 1.28) : Qt.rgba(1, 1, 1, 0.62)
        }
        Rectangle {
            width: parent.width
            height: parent.height - (key.main ? 5 : 3)
            radius: height / 2
            color: key.main ? root.pop : Qt.rgba(1, 1, 1, area.containsMouse ? 0.85 : 0.55)
        }
        Item {
            id: board
            anchors.centerIn: parent
            anchors.verticalCenterOffset: key.main ? -2.5 : -1.5
            width: 24
            height: 24
            scale: key.glyph
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: key.usable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: key.pressed()
        }
    }

    component Skip: Item {
        property bool back: false
        anchors.fill: parent
        transform: Scale {
            origin.x: 12
            xScale: back ? -1 : 1
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.ink
                strokeColor: root.ink
                strokeWidth: 3
                joinStyle: ShapePath.RoundJoin
                PathPolyline {
                    path: [Qt.point(5, 6), Qt.point(14, 12), Qt.point(5, 18), Qt.point(5, 6)]
                }
            }
        }
        Rectangle {
            x: 17
            y: 4.5
            width: 3.2
            height: 15
            radius: 1.6
            color: root.ink
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 144
        height: 108
        spacing: 13

        Key {
            width: 62
            glyph: 1.12
            usable: root.canPrevious
            onPressed: root.previous()
            Skip {
                back: true
            }
        }
        Key {
            width: 108
            glyph: 1.95
            main: true
            onPressed: root.toggle()
            Shape {
                anchors.fill: parent
                visible: !root.playing
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "white"
                    strokeColor: "white"
                    strokeWidth: 3.4
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: [Qt.point(8, 5), Qt.point(19.5, 12), Qt.point(8, 19), Qt.point(8, 5)]
                    }
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: 4.6
                visible: root.playing
                Repeater {
                    model: 2
                    Rectangle {
                        width: 5.4
                        height: 18
                        radius: 1.8
                        color: "white"
                    }
                }
            }
        }
        Key {
            width: 62
            glyph: 1.12
            usable: root.canNext
            onPressed: root.next()
            Skip {}
        }
    }

    // time
    Item {
        x: 26
        y: 272
        width: parent.width - 52
        opacity: root.length > 0 ? 1 : 0

        Rectangle {
            width: parent.width
            height: 6
            radius: 3
            color: Qt.alpha(root.ink, 0.18)
            Rectangle {
                id: done
                width: Math.max(6, parent.width * Math.min(1, Math.max(0, seeker.pressed ? seeker.at : root.progress)))
                height: parent.height
                radius: 3
                color: root.pop
            }
            Rectangle {
                x: done.width - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 15
                height: 15
                radius: 7.5
                color: "white"
                border.width: 4
                border.color: root.pop
                scale: seeker.containsMouse || seeker.pressed ? 1 : 0
                Behavior on scale {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }
        }
        Words {
            y: 12
            text: root.clock((seeker.pressed ? seeker.at : root.progress) * root.length)
            font.pixelSize: 12
            font.weight: Font.Medium
            font.features: ({
                    tnum: 1
                })
            opacity: 0.7
        }
        Words {
            y: 12
            anchors.right: parent.right
            text: root.clock(root.length)
            font.pixelSize: 12
            font.weight: Font.Medium
            font.features: ({
                    tnum: 1
                })
            opacity: 0.7
        }
        MouseArea {
            id: seeker
            readonly property real at: Math.min(1, Math.max(0, mouseX / width))
            y: -9
            width: parent.width
            height: 24
            enabled: root.canSeek && root.length > 0
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onReleased: root.seek(at)
        }
    }
}
