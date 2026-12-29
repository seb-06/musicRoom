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
    property color back
    property color ink
    property color lit
    property color deep

    property bool open: false
    readonly property bool busy: over.hovered || seeker.pressed
    signal toggle
    signal next
    signal previous
    signal seek(real at)

    width: 492
    height: 96
    opacity: open ? 1 : 0
    visible: opacity > 0
    scale: open ? 1 : 0.92
    transformOrigin: Item.Bottom
    Behavior on opacity {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutQuad
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutBack
        }
    }

    function show() {
        open = true;
        rest.restart();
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

    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 34
        spread: 2
        offset.y: 10
        color: Qt.alpha(Qt.darker(root.back, 2), 0.6)
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 30
        color: Qt.alpha(root.back, 0.96)
        border.width: 1.5
        border.color: Qt.alpha(root.lit, 0.35)
    }

    ClippingRectangle {
        id: picture
        x: 16
        y: 16
        width: 64
        height: 64
        radius: 16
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
        width: parent.width
        color: root.ink
        font.family: root.family
        elide: Text.ElideRight
        textFormat: Text.PlainText
        renderType: Text.QtRendering
    }

    Item {
        id: middle
        x: 96
        width: 208
        height: parent.height

        Words {
            y: 14
            text: root.title || "Nothing playing"
            font.pixelSize: 17
            font.weight: Font.Bold
        }
        Words {
            y: 36
            text: root.artist
            font.pixelSize: 13
            opacity: 0.75
        }
        Words {
            y: 69
            text: root.clock((seeker.pressed ? seeker.at : root.progress) * root.length)
            font.pixelSize: 11
            opacity: 0.65
            visible: root.length > 0
        }
        Words {
            y: 69
            horizontalAlignment: Text.AlignRight
            text: root.clock(root.length)
            font.pixelSize: 11
            opacity: 0.65
            visible: root.length > 0
        }

        Rectangle {
            y: 60
            width: parent.width
            height: 4
            radius: 2
            color: Qt.alpha(root.ink, 0.22)
            Rectangle {
                id: done
                width: parent.width * Math.min(1, Math.max(0, seeker.pressed ? seeker.at : root.progress))
                height: parent.height
                radius: 2
                color: root.lit
            }
            Rectangle {
                x: done.width - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 12
                height: 12
                radius: 6
                color: root.lit
                scale: seeker.containsMouse || seeker.pressed ? 1 : 0
                Behavior on scale {
                    NumberAnimation {
                        duration: 140
                    }
                }
            }
        }
        MouseArea {
            id: seeker
            readonly property real at: Math.min(1, Math.max(0, mouseX / width))
            y: 50
            width: parent.width
            height: 22
            enabled: root.canSeek && root.length > 0
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onReleased: root.seek(at)
        }
    }

    component Round: Rectangle {
        id: round
        property bool strong: false
        property bool usable: true
        default property alias shape: face.data
        signal pressed
        anchors.verticalCenter: parent.verticalCenter
        height: width
        radius: width / 2
        color: strong ? (area.containsMouse ? Qt.lighter(root.lit, 1.08) : root.lit) : Qt.alpha(root.ink, area.containsMouse && usable ? 0.16 : 0)
        opacity: usable ? 1 : 0.35
        scale: area.pressed ? 0.90 : 1
        Behavior on scale {
            NumberAnimation {
                duration: 110
            }
        }
        Item {
            id: face
            anchors.centerIn: parent
            width: 24
            height: 24
        }
        MouseArea {
            id: area
            anchors.fill: parent
            enabled: round.usable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: round.pressed()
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
        anchors.right: parent.right
        anchors.rightMargin: 16
        height: parent.height
        spacing: 4

        Round {
            width: 42
            usable: root.canPrevious
            onPressed: root.previous()
            Skip {
                back: true
            }
        }
        Round {
            width: 56
            strong: true
            onPressed: root.toggle()
            Shape {
                anchors.fill: parent
                visible: !root.playing
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: root.deep
                    strokeColor: root.deep
                    strokeWidth: 4
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline {
                        path: [Qt.point(8, 4.5), Qt.point(20, 12), Qt.point(8, 19.5), Qt.point(8, 4.5)]
                    }
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: 5
                visible: root.playing
                Repeater {
                    model: 2
                    Rectangle {
                        width: 5.5
                        height: 19
                        radius: 2
                        color: root.deep
                    }
                }
            }
        }
        Round {
            width: 42
            usable: root.canNext
            onPressed: root.next()
            Skip {}
        }
    }
}
