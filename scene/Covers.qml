import QtQuick

Item {
    id: root

    property var urls: []
    property int cell: 420

    width: cell * 4
    height: cell * 3

    property bool drawn: false
    property string style: "painted"
    property var wear: [0, 0]

    component Face: Item {
        id: face
        required property int place
        property string url: ""
        readonly property var tones: url.startsWith("plain:") ? url.split(":").slice(1) : null
        readonly property int status: url === "" ? Image.Null : tones ? Image.Ready : root.drawn && shot.status === Image.Ready ? tiny.status : shot.status
        anchors.fill: parent
        opacity: 0

        Image {
            id: shot
            anchors.fill: parent
            opacity: jacket.active ? 0 : 1
            asynchronous: true
            mipmap: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.cell, root.cell)
            source: face.tones ? "" : face.url
        }
        Image {
            id: tiny
            visible: false
            asynchronous: true
            smooth: false
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(8, 8)
            source: root.drawn ? shot.source : ""
        }
        Loader {
            id: jacket
            anchors.fill: parent
            active: root.drawn && face.url !== "" && face.status === Image.Ready
            sourceComponent: Jacket {
                picture: shot
                mark: tiny
                tones: face.tones
                style: root.style
                wear: root.wear
                place: face.place
                cell: root.cell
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
