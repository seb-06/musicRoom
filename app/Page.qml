import QtQuick
import QtQuick.Layouts

Flickable {
    id: root

    property string section
    property string title
    property string note
    default property alias groups: grid.data
    readonly property var paths: Object.keys(Hub.store.schema).filter(p => p.startsWith(section + ".") && !Hub.locked(p) && p !== "behaviour.enabled" && p !== "covers.albums")
    readonly property bool changed: paths.some(p => JSON.stringify(Hub.value(p)) !== JSON.stringify(Hub.plain(p)))

    contentHeight: grid.y + grid.implicitHeight + 28
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    function reveal(item) {
        let up = item;
        while (up && up !== grid)
            up = up.parent;
        if (!up)
            return;
        const y = item.mapToItem(contentItem, 0, 0).y;
        if (y < contentY + 12)
            slide.to = Math.max(0, y - 60);
        else if (y + item.height > contentY + height - 12)
            slide.to = Math.min(contentHeight - height, y + item.height - height + 60);
        else
            return;
        slide.restart();
    }
    NumberAnimation {
        id: slide
        target: root
        property: "contentY"
        duration: 220
        easing.type: Easing.OutCubic
    }
    Connections {
        target: root.visible && Hub.keys ? root.Window.window : null
        function onActiveFocusItemChanged() {
            if (root.Window.activeFocusItem)
                root.reveal(root.Window.activeFocusItem);
        }
    }

    Label {
        id: name
        x: 6
        text: root.title
        font.pixelSize: 26
        font.weight: Font.Bold
        wrapMode: Text.NoWrap
    }
    Label {
        id: about
        x: 6
        y: 34
        width: root.width - 180
        text: root.note
        color: Hub.dim
    }
    Action {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 6
        quiet: true
        icon: "undo"
        label: "Reset page"
        visible: root.changed
        onAct: {
            const usual = {};
            for (const p of root.paths)
                usual[p] = Hub.plain(p);
            Hub.store.change(usual);
        }
    }

    GridLayout {
        id: grid
        y: about.y + about.height + 18
        width: root.width - 14
        columns: width >= 700 ? 2 : 1
        columnSpacing: 14
        rowSpacing: 14
    }

    Rectangle {
        parent: root
        anchors.right: parent.right
        width: 5
        radius: 2.5
        color: Hub.dim
        opacity: root.moving || slide.running ? 0.55 : 0.18
        visible: root.contentHeight > root.height + 1
        height: Math.max(36, root.height * root.visibleArea.heightRatio)
        y: root.visibleArea.yPosition * root.height
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
    }
}
