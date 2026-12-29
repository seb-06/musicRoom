import QtQuick

Item {
    id: root

    property var names: []
    property string suffix: ""
    readonly property bool ready: {
        for (let i = 0; i < sheets.count; i++)
            if (!sheets.itemAt(i)?.ready)
                return false;
        return sheets.count > 0;
    }

    readonly property bool moving: {
        for (let i = 0; i < sheets.count; i++)
            if (sheets.itemAt(i)?.moving)
                return true;
        return false;
    }

    width: 1920
    height: 1080

    Repeater {
        id: sheets
        model: 11
        Layer {
            required property int index
            z: index
            name: root.names[index] ?? ""
            suffix: root.suffix
        }
    }
}
