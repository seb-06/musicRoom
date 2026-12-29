import QtQuick

Item {
    id: root

    property var lines: []
    property int activeIndex: -1
    property real clock: 0
    property var settings
    property string title: ""
    property string artist: ""
    property real progress: 0
    property color ink
    property color lit
    property color shade

    readonly property real size: settings.size
    readonly property string family: settings.font
    readonly property bool singing: settings.lyrics && lines.length > 0
    readonly property bool busy: singing || settings.title && title !== ""
    readonly property int current: Math.max(0, activeIndex)
    readonly property real anchorY: 112

    component Ink: Text {
        color: root.ink
        font.family: root.family
        horizontalAlignment: root.settings.align === "centre" ? Text.AlignHCenter : root.settings.align === "right" ? Text.AlignRight : Text.AlignLeft
        style: Text.Raised
        styleColor: root.shade
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        renderType: Text.QtRendering
    }

    Item {
        id: viewport
        width: parent.width
        height: 400
        clip: true
        opacity: root.singing ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 600
            }
        }

        Column {
            id: column
            width: parent.width
            spacing: 18 * root.size
            y: {
                const item = rows.itemAt(root.current);
                return root.anchorY - (item ? item.y : 0);
            }
            Behavior on y {
                NumberAnimation {
                    duration: 620
                    easing.type: Easing.OutCubic
                }
            }

            Repeater {
                id: rows
                model: root.singing ? root.lines : []

                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property int offset: index - root.activeIndex
                    readonly property bool active: offset === 0
                    readonly property bool near: Math.abs(offset) < 6
                    readonly property var words: {
                        const timed = (modelData.parts ?? []).filter(p => !p.background);
                        const list = [];
                        for (const part of timed)
                            for (const w of (part.w ?? []))
                                list.push(w);
                        return list;
                    }
                    readonly property string plain: (modelData.parts ?? []).filter(p => !p.background).map(p => p.x).join("\n") || modelData.x || ""

                    width: column.width
                    height: Math.max(line.implicitHeight, 24 * root.size)
                    readonly property real reaches: {
                        const now = rows.itemAt(root.current);
                        return now ? y - now.y + root.anchorY + height : 0;
                    }
                    opacity: active ? 1 : offset < -1 || offset > 3 || reaches > viewport.height ? 0 : offset === -1 ? 0.34 : 0.70 - 0.16 * offset
                    scale: active ? 1 : 0.80
                    transformOrigin: root.settings.align === "centre" ? Item.Center : root.settings.align === "right" ? Item.Right : Item.Left
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 480
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 520
                            easing.type: Easing.OutCubic
                        }
                    }

                    Ink {
                        id: line
                        width: parent.width
                        visible: !timedWords.visible
                        text: row.plain.trim() === "" ? "♪" : row.plain
                        font.pixelSize: 37 * root.size
                        font.weight: Font.Bold
                        lineHeight: 1.04
                    }

                    Flow {
                        id: timedWords
                        width: parent.width
                        visible: root.settings.karaoke && root.settings.align === "left" && row.active && row.words.length > 1 && !row.plain.includes("\n") && height <= line.implicitHeight + 4
                        Repeater {
                            model: row.active ? row.words : []
                            Ink {
                                required property var modelData
                                readonly property bool sung: root.clock >= modelData.t - 0.05
                                text: modelData.x
                                font.pixelSize: 37 * root.size
                                font.weight: Font.Bold
                                lineHeight: 1.04
                                textFormat: Text.PlainText
                                color: sung ? root.lit : root.ink
                                opacity: sung ? 1 : 0.62
                                Behavior on color {
                                    ColorAnimation {
                                        duration: 260
                                    }
                                }
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 260
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Column {
        id: caption
        width: parent.width
        spacing: 5
        visible: root.settings.title
        y: root.singing ? 432 : 170
        Behavior on y {
            NumberAnimation {
                duration: 700
                easing.type: Easing.InOutCubic
            }
        }

        Ink {
            width: parent.width
            text: root.title
            font.pixelSize: (root.singing ? 23 : 48) * root.size
            font.weight: Font.Bold
            maximumLineCount: root.singing ? 1 : 3
            elide: Text.ElideRight
        }
        Ink {
            width: parent.width
            text: root.artist
            font.pixelSize: (root.singing ? 17 : 25) * root.size
            font.weight: Font.Medium
            opacity: 0.82
            maximumLineCount: 1
            elide: Text.ElideRight
        }
        Item {
            width: 1
            height: 4
        }
        Rectangle {
            width: Math.min(300, parent.width)
            x: root.settings.align === "centre" ? (parent.width - width) / 2 : root.settings.align === "right" ? parent.width - width : 0
            height: 3
            visible: root.settings.progress
            radius: 1.5
            color: Qt.alpha(root.ink, 0.28)
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, root.progress))
                height: parent.height
                radius: parent.radius
                color: root.lit
            }
        }
    }
}
