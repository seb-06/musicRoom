import QtQuick

Item {
    id: root

    property bool curved: true

    Thumb {
        anchors.fill: parent
        sheets: ["table", "shade-turntable", "turntable-" + Hub.value("turntable.finish")]
        area: Qt.rect(1130, 566, 480, 331)
    }
    ShaderEffect {
        id: model
        width: 480
        height: 331
        visible: false
        blending: false
        property real angle: -0.07
        property real raised: 0.3
        property real lever: 0
        property real curved: root.curved ? 1 : 0
        property real grid: 2
        property vector4d frame: Qt.vector4d(1130, 566, 480, 331)
        fragmentShader: Qt.resolvedUrl("../shaders/arm.frag.qsb")
    }
    Tint {
        anchors.fill: parent
        property real outside: 0
        property real night: 0.5
        property var picture: ShaderEffectSource {
            sourceItem: model
            visible: false
        }
        fragmentShader: Qt.resolvedUrl("../shaders/swatch.frag.qsb")
    }
}
