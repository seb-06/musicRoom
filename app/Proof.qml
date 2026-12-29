import QtQuick
import "../scene" as Scene

Item {
    id: root

    property string style: "painted"
    property real from: 0
    property real share: 1
    readonly property string art: Hub.art || (Hub.library.recent[0] ?? "")
    readonly property int cell: 360

    Image {
        id: shot
        width: root.cell
        height: root.cell
        visible: false
        asynchronous: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.cell, root.cell)
        source: root.art
    }
    Image {
        id: tiny
        visible: false
        asynchronous: true
        smooth: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(8, 8)
        source: root.art
    }
    Scene.Jacket {
        id: jacket
        width: root.cell
        height: root.cell
        visible: false
        picture: shot
        mark: tiny
        tones: root.art === "" ? [Hub.palette.ambient[2], Hub.palette.glow[2]] : null
        style: root.style
        wear: Hub.value("covers.wear") ?? [0, 0]
        cell: root.cell
    }
    ShaderEffectSource {
        id: drawing
        visible: false
        sourceItem: jacket
        mipmap: true
        textureSize: Qt.size(root.cell, root.cell)
    }
    Tint {
        anchors.fill: parent
        visible: root.art === "" || shot.status === Image.Ready && tiny.status === Image.Ready
        property var sheet: drawing
        property real drawn: root.style === "twotone" ? 2 : 1
        property vector4d area: Qt.vector4d(1.045 - 0.80 * (1 - root.from), -0.035, 0.80 * root.share, 0.80 * root.share * root.height / Math.max(1, root.width))
        fragmentShader: Qt.resolvedUrl("../shaders/proof.frag.qsb")
    }
}
