import QtQuick
import "../assets/layers.js" as Painted

ShaderEffect {
    id: root

    property bool crate: false
    property bool mask: false
    property var light: null
    property var covers
    property var plant
    property bool finished: false
    property bool shaded: false
    property real grid: 1
    property real count: 0

    readonly property var box: Painted.data.jackets[crate ? "boxed" : "standing"]
    readonly property var green: Painted.data.layers.plant

    x: box[0]
    y: box[1]
    width: box[2]
    height: box[3]

    property real boxed: crate ? 1 : 0
    property real solid: mask ? 1 : 0
    property real drawn: finished ? 1 : 0
    property real leaves: shaded ? 1 : 0
    property vector4d area: Qt.vector4d(box[0], box[1], box[2], box[3])
    property vector4d foliage: Qt.vector4d(green[0], green[1], green[2], green[3])

    property color a0: light?.a0 ?? "black"
    property color a1: light?.a1 ?? "black"
    property color a2: light?.a2 ?? "black"
    property color a3: light?.a3 ?? "black"
    property color a4: light?.a4 ?? "black"
    property color g0: light?.g0 ?? "black"
    property color g1: light?.g1 ?? "black"
    property color g2: light?.g2 ?? "black"
    property color g3: light?.g3 ?? "black"
    property color g4: light?.g4 ?? "black"
    property color w0: light?.w0 ?? "black"
    property color w1: light?.w1 ?? "black"
    property color w2: light?.w2 ?? "black"
    property color w3: light?.w3 ?? "black"
    property color w4: light?.w4 ?? "black"

    fragmentShader: Qt.resolvedUrl("../shaders/jackets.frag.qsb")
}
