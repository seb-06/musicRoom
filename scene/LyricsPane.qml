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
    property color edge
    property real unit: 1

    readonly property real size: settings.size
    readonly property string family: settings.font
    readonly property real depth: settings.depth ?? 0
    readonly property real room: Math.ceil(10 * size * depth)
    readonly property bool singing: settings.lyrics && lines.length > 0
    readonly property bool busy: singing || settings.title && title !== ""
    readonly property real anchorY: 112
    property real tall: 400

    property bool still: false
    property bool resting: false
    property int aim: -1
    property real cursor: -1
    property real from: -1
    property real gone: 1
    readonly property real eased: 1 - Math.pow(1 - gone, 3)
    readonly property bool gliding: gone < 1

    onLinesChanged: jump()

    function jump() {
        from = cursor = aim = activeIndex;
        gone = 1;
    }

    function step(dt) {
        const next = lines[activeIndex + 1];
        const early = next ? Math.min(0.36, 0.4 * (next.t - (lines[activeIndex]?.t ?? 0))) : 0;
        const to = next && clock >= next.t - early && clock < next.t + 0.25 ? activeIndex + 1 : activeIndex;
        if (to !== aim) {
            aim = to;
            from = cursor;
            gone = 0;
        }
        if (!gliding)
            return;
        gone = Math.min(1, gone + dt / 0.62);
        cursor = gliding ? from + (aim - from) * eased : aim;
    }

    function fade(away) {
        const stops = [0, 0.34, 1, 0.54, 0.38, 0.22, 0];
        const at = away + 2, i = Math.floor(at);
        return at <= 0 || at >= 6 ? 0 : stops[i] + (stops[i + 1] - stops[i]) * (at - i);
    }

    function mix(a, b, k) {
        return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k);
    }

    component Ink: Text {
        color: root.ink
        font.family: root.family
        horizontalAlignment: root.settings.align === "centre" ? Text.AlignHCenter : root.settings.align === "right" ? Text.AlignRight : Text.AlignLeft
        style: root.depth > 0 ? Text.Normal : Text.Raised
        styleColor: root.shade
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        renderType: Text.QtRendering
    }

    component Block: ShaderEffect {
        property real deep
        readonly property vector2d reach: Qt.vector2d(deep * 0.75 / width, deep / height)
        readonly property color edge: root.edge
        fragmentShader: Qt.resolvedUrl("../shaders/block.frag.qsb")
    }

    Item {
        id: viewport
        width: parent.width + root.room
        height: root.tall
        clip: true
        layer.enabled: root.depth > 0 && opacity > 0
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * root.unit), Math.ceil(height * root.unit))
        layer.effect: Block {
            deep: 7 * root.size * root.depth
        }
        opacity: root.singing && !root.resting ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 600
            }
        }

        Column {
            id: column
            width: root.width
            spacing: 18 * root.size
            y: {
                const at = Math.max(0, root.cursor), low = Math.floor(at);
                const a = rows.count > low ? rows.itemAt(low) : null, b = rows.count > low + 1 ? rows.itemAt(low + 1) : a;
                return a ? root.anchorY - a.y - (b.y - a.y) * (at - low) : root.anchorY;
            }

            Repeater {
                id: rows
                model: root.singing ? root.lines : []

                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.activeIndex || index === root.aim
                    readonly property real away: index - root.cursor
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
                    opacity: {
                        const seen = root.fade(away);
                        return seen === 0 ? 0 : seen * (fits(root.from) * (1 - root.eased) + fits(root.aim) * root.eased);
                    }
                    scale: 1 - 0.2 * Math.min(1, Math.abs(away))
                    transformOrigin: root.settings.align === "centre" ? Item.Center : root.settings.align === "right" ? Item.Right : Item.Left

                    function fits(at) {
                        const top = rows.itemAt(Math.min(rows.count - 1, Math.max(0, Math.round(at))));
                        return top && y - top.y + root.anchorY + height <= viewport.height ? 1 : 0;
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
                                readonly property real sung: Math.min(1, Math.max(0, (root.clock - modelData.t + 0.13) / 0.24))
                                text: modelData.x
                                font.pixelSize: 37 * root.size
                                font.weight: Font.Bold
                                lineHeight: 1.04
                                textFormat: Text.PlainText
                                color: root.mix(root.ink, root.lit, sung)
                                opacity: 1 - 0.38 * (1 - sung) * Math.max(0, 1 - Math.abs(row.away))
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
                duration: root.still ? 0 : 700
                easing.type: Easing.InOutCubic
            }
        }

        Item {
            width: parent.width + root.room
            height: names.height
            Item {
                width: parent.width
                height: names.height + root.room
                layer.enabled: root.depth > 0 && root.settings.title
                layer.smooth: true
                layer.textureSize: Qt.size(Math.ceil(width * root.unit), Math.ceil(height * root.unit))
                layer.effect: Block {
                    deep: (root.singing ? 3.5 : 7) * root.size * root.depth
                }
                Column {
                    id: names
                    spacing: 5
                    Ink {
                        width: root.width
                        text: root.title
                        font.pixelSize: (root.singing ? 23 : 48) * root.size
                        font.weight: Font.Bold
                        maximumLineCount: root.singing ? 1 : 3
                        elide: Text.ElideRight
                    }
                    Ink {
                        width: root.width
                        text: root.artist
                        font.pixelSize: (root.singing ? 17 : 25) * root.size
                        font.weight: Font.Medium
                        opacity: 0.82
                        maximumLineCount: 1
                        elide: Text.ElideRight
                    }
                }
            }
        }
        Item {
            width: 1
            height: 4
        }
        Rectangle {
            width: Math.min(300, parent.width)
            x: root.settings.align === "centre" ? (parent.width - width) / 2 : root.settings.align === "right" ? parent.width - width : 0
            height: 3
            visible: root.settings.progress && !root.resting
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
