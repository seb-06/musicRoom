import QtQuick

Item {
    id: root

    property var picture
    property var mark
    property var tones: null
    property string style: "painted"
    property var wear: [0, 0]
    property int place: 0
    property int cell: 420

    readonly property int kind: Math.max(0, ["painted", "paper", "comic", "watercolour", "woodcut", "dots", "twotone", "original"].indexOf(style))
    readonly property int passes: tones || kind === 7 ? 0 : [1, 2, 6].includes(kind) ? 2 : 1

    component Pass: ShaderEffectSource {
        visible: false
        textureSize: Qt.size(root.cell, root.cell)
    }
    component Brush: ShaderEffect {
        width: root.cell
        height: root.cell
        visible: false
        property var source
        property real style: root.kind
        property real again: 0
        fragmentShader: Qt.resolvedUrl("../shaders/brush.frag.qsb")
    }

    Pass {
        id: raw
        sourceItem: root.picture
    }
    Brush {
        id: first
        source: raw
    }
    Pass {
        id: once
        sourceItem: root.passes > 0 ? first : null
    }
    Brush {
        id: second
        source: once
        again: 1
    }
    Pass {
        id: twice
        sourceItem: root.passes > 1 ? second : null
    }
    ShaderEffect {
        id: sheet
        width: root.cell
        height: root.cell
        visible: false
        property var source: raw
        property var brushed: root.passes > 1 ? twice : root.passes > 0 ? once : raw
        property var mark: root.mark
        property real size: root.cell
        property real style: root.kind
        property real least: root.wear[0]
        property real most: root.wear[1]
        property real place: root.place
        property real bare: root.tones ? 1 : 0
        property real flatOnly: root.place === 3 ? 1 : 0
        property real girth: root.place < 3 ? 0.013 : 0.012
        property real lid: root.place < 3 ? 0 : 0.016
        property real peek: root.place < 3 ? [0.022, 0.017, 0.020][root.place] : [0, 0.012, 0.016, 0, 0.018, 0.014][root.place % 6]
        property color ground: root.tones?.[0] ?? "black"
        property color spot: root.tones?.[1] ?? "black"
        fragmentShader: Qt.resolvedUrl("../shaders/jacket.frag.qsb")
    }
    ShaderEffectSource {
        anchors.fill: parent
        sourceItem: sheet
        textureSize: Qt.size(root.cell, root.cell)
    }
}
