import QtQuick
import "../assets/layers.js" as Painted
import "../scene" as Scene

Item {
    id: root

    property var sheets: []
    property rect area: Qt.rect(0, 0, 1920, 1080)
    property real night: 0.5
    readonly property real k: Math.max(width / area.width, height / area.height)
    readonly property real left_: area.x - (width / k - area.width) / 2
    readonly property real top_: area.y - (height / k - area.height) / 2

    clip: true

    Repeater {
        model: root.sheets

        Item {
            id: sheet
            required property string modelData
            readonly property bool records: modelData === "records"
            readonly property var box: Painted.data.layers[modelData] ?? [0, 0, 1, 1]
            x: (box[0] - root.left_) * root.k
            y: (box[1] - root.top_) * root.k
            width: box[2] * root.k
            height: box[3] * root.k

            Tint {
                anchors.fill: parent
                property real outside: sheet.modelData.startsWith("view-") ? 1 : 0
                property real night: root.night
                property var picture: Image {
                    source: sheet.box[2] > 1 ? Qt.resolvedUrl("../assets/" + sheet.modelData + ".png") : ""
                    sourceSize.width: Math.max(8, Math.ceil(sheet.width * Screen.devicePixelRatio * 1.25))
                    asynchronous: true
                    smooth: true
                }
                visible: picture.status === Image.Ready
                fragmentShader: Qt.resolvedUrl("../shaders/swatch.frag.qsb")
            }
            Loader {
                active: sheet.records
                scale: root.k
                transformOrigin: Item.TopLeft
                sourceComponent: Item {
                    ShaderEffectSource {
                        id: nothing
                        visible: false
                        textureSize: Qt.size(8, 8)
                        sourceItem: Item {
                            width: 8
                            height: 8
                        }
                    }
                    Scene.Jackets {
                        crate: true
                        count: 8
                        light: Hub.tones
                        covers: nothing
                        plant: nothing
                        grid: 1 / (root.k * Screen.devicePixelRatio)
                    }
                }
            }
        }
    }
}
