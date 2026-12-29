import QtQuick
import "../assets/layers.js" as Painted

Item {
    id: root

    property string name: ""
    property string suffix: ""
    property bool firstInFront: true
    property string wanted: ""
    property bool born: false
    readonly property Sheet front: firstInFront ? first : second
    readonly property Sheet back: firstInFront ? second : first
    readonly property bool moving: wanted !== "" || swap.running
    readonly property bool ready: name === "" || front.sheet === name && front.status !== Image.Loading

    component Sheet: Image {
        property string sheet: ""
        readonly property var box: Painted.data.layers[sheet] ?? [0, 0, 0, 0]
        x: box[0]
        y: box[1]
        width: box[2]
        height: box[3]
        source: sheet === "" ? "" : Qt.resolvedUrl("../assets/" + sheet + root.suffix + ".png")
        asynchronous: true
        mipmap: true
        onStatusChanged: root.settle()
    }

    Sheet {
        id: first
        z: root.firstInFront ? 1 : 0
    }
    Sheet {
        id: second
        z: root.firstInFront ? 0 : 1
        opacity: 0
    }

    onNameChanged: request()
    Component.onCompleted: {
        born = true;
        request();
    }

    function request() {
        if (!born)
            return;
        if (front.sheet === name) {
            wanted = "";
            return;
        }
        swap.complete();
        wanted = name === "" ? "-" : name;
        back.sheet = name;
        settle();
    }

    function settle() {
        if (wanted === "" || back.status === Image.Loading)
            return;
        wanted = "";
        const empty = front.sheet === "" && name !== "";
        firstInFront = !firstInFront;
        if (empty) {
            front.opacity = 1;
            back.opacity = 0;
        } else {
            swap.start();
        }
    }

    SequentialAnimation {
        id: swap
        ParallelAnimation {
            NumberAnimation {
                target: root.front
                property: "opacity"
                from: 0
                to: 1
                duration: 450
                easing.type: Easing.InOutQuad
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: root.name === "" ? 0 : 380
                }
                NumberAnimation {
                    target: root.back
                    property: "opacity"
                    to: 0
                    duration: 300
                }
            }
        }
        ScriptAction {
            script: root.back.sheet = ""
        }
    }
}
