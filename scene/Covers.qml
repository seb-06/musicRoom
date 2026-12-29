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
    property var looks: ({})

    readonly property var twos: Array.from({
        length: 16
    }, (_, i) => i < slots.count ? slots.itemAt(i)?.two ?? 0 : 0)

    component Face: Item {
        id: face
        required property int place
        property string url: ""
        readonly property var tones: url.startsWith("plain:") ? url.split(":").slice(1) : null
        readonly property string look: root.style !== "album" ? root.style : tones ? "painted" : root.looks[url]?.style ?? ""
        readonly property int status: url === "" ? Image.Null : tones ? Image.Ready : !root.drawn || shot.status !== Image.Ready ? shot.status : look === "" || tiny.status === Image.Null ? Image.Loading : tiny.status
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
                style: face.look
                wear: root.wear
                place: face.place
                cell: root.cell
            }
        }
    }

    Repeater {
        id: slots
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
            property real two: root.drawn && front.look === "twotone" ? 1 : 0
            Behavior on two {
                NumberAnimation {
                    duration: 1100
                    easing.type: Easing.InOutQuad
                }
            }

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
                const there = front.status === Image.Ready;
                show.to = there ? 1 : 0;
                hide.to = there ? back.opacity : 0;
                fade.start();
            }

            SequentialAnimation {
                id: fade
                ParallelAnimation {
                    NumberAnimation {
                        id: show
                        target: slot.front
                        property: "opacity"
                        duration: 1100
                        easing.type: Easing.InOutQuad
                    }
                    NumberAnimation {
                        id: hide
                        target: slot.back
                        property: "opacity"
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
