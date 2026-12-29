import QtQuick

Item {
    id: root

    property var urls: []
    property int cell: 420

    width: cell * 4
    height: cell * 3

    property bool drawn: false
    property real wear: 0

    component Face: Item {
        id: face
        required property int place
        property string url: ""
        readonly property var tones: url.startsWith("plain:") ? url.split(":").slice(1) : null
        readonly property int status: url === "" ? Image.Null : tones ? Image.Ready : picture.status
        anchors.fill: parent
        opacity: 0

        Image {
            id: picture
            anchors.fill: parent
            visible: !root.drawn
            asynchronous: true
            mipmap: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.cell, root.cell)
            source: face.tones ? "" : face.url
        }
        Loader {
            anchors.fill: parent
            active: root.drawn && face.url !== ""
            sourceComponent: Item {
                ShaderEffectSource {
                    id: raw
                    visible: false
                    sourceItem: picture
                    textureSize: Qt.size(root.cell, root.cell)
                }
                ShaderEffect {
                    id: jacket
                    anchors.fill: parent
                    visible: false
                    property var source: raw
                    property real size: root.cell
                    property real wear: root.wear
                    property real bare: face.tones ? 1 : 0
                    property real flatOnly: face.place === 3 ? 1 : 0
                    property real girth: face.place < 3 ? 0.013 : 0.012
                    property real lid: face.place < 3 ? 0 : 0.016
                    property real peek: face.place < 3 ? [0.022, 0.017, 0.020][face.place] : [0, 0.012, 0.016, 0, 0.018, 0.014][face.place % 6]
                    property color ground: face.tones?.[0] ?? "black"
                    property color spot: face.tones?.[1] ?? "black"
                    fragmentShader: Qt.resolvedUrl("../shaders/jacket.frag.qsb")
                }
                ShaderEffectSource {
                    anchors.fill: parent
                    sourceItem: jacket
                    textureSize: Qt.size(root.cell, root.cell)
                }
            }
        }
    }

    Repeater {
        model: 12

        Item {
            id: slot
            required property int index
            property string url: root.urls[index] ?? ""
            property bool firstInFront: true
            property bool pending: false
            property bool born: false
            readonly property Face front: firstInFront ? first : second
            readonly property Face back: firstInFront ? second : first

            x: index % 4 * root.cell
            y: Math.floor(index / 4) * root.cell
            width: root.cell
            height: root.cell
            clip: true

            Face {
                id: first
                place: slot.index
                onStatusChanged: slot.settle()
            }
            Face {
                id: second
                place: slot.index
                onStatusChanged: slot.settle()
            }

            onUrlChanged: request()
            Component.onCompleted: {
                born = true;
                request();
            }

            function request() {
                if (!born || front.url === url && !pending)
                    return;
                fade.complete();
                pending = true;
                back.url = url;
                settle();
            }

            function settle() {
                if (!pending || back.url !== url || back.status === Image.Loading)
                    return;
                pending = false;
                firstInFront = !firstInFront;
                front.z = 1;
                back.z = 0;
                fade.start();
            }

            SequentialAnimation {
                id: fade
                ParallelAnimation {
                    NumberAnimation {
                        target: slot.front
                        property: "opacity"
                        to: slot.front.status === Image.Ready ? 1 : 0
                        duration: 1100
                        easing.type: Easing.InOutQuad
                    }
                    NumberAnimation {
                        target: slot.back
                        property: "opacity"
                        to: slot.front.status === Image.Ready ? slot.back.opacity : 0
                        duration: 1100
                        easing.type: Easing.InOutQuad
                    }
                }
                ScriptAction {
                    script: {
                        slot.back.opacity = 0;
                        slot.back.url = "";
                    }
                }
            }
        }
    }
}
