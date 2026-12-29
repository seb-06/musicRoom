import QtQuick

Item {
    id: root

    property var urls: []
    property int cell: 420

    width: cell * 4
    height: cell * 3

    component Face: Image {
        anchors.fill: parent
        opacity: 0
        asynchronous: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.cell, root.cell)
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
            readonly property Image front: firstInFront ? first : second
            readonly property Image back: firstInFront ? second : first

            x: index % 4 * root.cell
            y: Math.floor(index / 4) * root.cell
            width: root.cell
            height: root.cell
            clip: true

            Face {
                id: first
                onStatusChanged: slot.settle()
            }
            Face {
                id: second
                onStatusChanged: slot.settle()
            }

            onUrlChanged: request()
            Component.onCompleted: {
                born = true;
                request();
            }

            function request() {
                if (!born || front.source.toString() === url && !pending)
                    return;
                fade.complete();
                pending = true;
                back.source = url;
                settle();
            }

            function settle() {
                if (!pending || back.source.toString() !== url || back.status === Image.Loading)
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
                        slot.back.source = "";
                    }
                }
            }
        }
    }
}
