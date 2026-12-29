import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property string name: ""
    property color color: Hub.ink
    property real size: 22
    property real weight: 1.8

    readonly property var paths: ({
            room: "M4 4.5h16v15H4z M12 4.5v15 M4 12h16",
            desk: "M12 12.6c-2.7 0-5 2.4-5 4.5 0 1.6 1.2 2.5 2.7 2.5.9 0 1.5-.4 2.3-.4s1.4.4 2.3.4c1.5 0 2.7-.9 2.7-2.5 0-2.1-2.3-4.5-5-4.500z M4.3 10.700a1.5 1.9 0 1 0 3 0a1.5 1.9 0 1 0-3 0 M8.2 6.500a1.5 2 0 1 0 3 0a1.5 2 0 1 0-3 0 M12.8 6.500a1.5 2 0 1 0 3 0a1.5 2 0 1 0-3 0 M16.7 10.700a1.5 1.9 0 1 0 3 0a1.5 1.9 0 1 0-3 0",
            covers: "M3.5 8h12v12h-12z M8 8V4h12.500v12.500h-5",
            turntable: "M3.5 12a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0-17 0 M9.8 12a2.2 2.2 0 1 0 4.4 0a2.2 2.2 0 1 0-4.4 0",
            text: "M4 5.500h16 M4 10h10.5 M4 14.500h14 M4 19h7",
            colour: "M12 3.500c3.6 4.2 6 7.2 6 10.300a6 6 0 0 1-12 0c0-3.1 2.4-6.1 6-10.300z",
            behaviour: "M4 8h8.5 M17 8h3 M4 16h3 M11.5 16h8.5 M12.5 8a2.250 2.250 0 1 0 4.5 0a2.250 2.250 0 1 0-4.5 0 M7 16a2.250 2.250 0 1 0 4.5 0a2.250 2.250 0 1 0-4.5 0",
            folder: "M3.5 7a1.5 1.5 0 0 1 1.5-1.500h4l2 2.500h8a1.5 1.5 0 0 1 1.5 1.500v7.500a1.5 1.5 0 0 1-1.5 1.500h-14a1.5 1.5 0 0 1-1.5-1.500z",
            check: "M5.5 12.500l4.5 4.500l9-10",
            lock: "M6.5 11h11v8.500h-11z M8.5 11v-3a3.5 3.5 0 0 1 7 0v3",
            undo: "M5 9h9a5 5 0 0 1 0 10h-5 M8.5 5.500l-3.5 3.500l3.5 3.5",
            close: "M6.5 6.500l11 11 M17.5 6.500l-11 11",
            warn: "M12 4.500l8.5 15h-17z M12 10v4 M12 16.900v.100",
            file: "M6 3.500h8l4 4v13h-12z M14 3.500v4h4",
            plus: "M12 5.500v13 M5.5 12h13",
            search: "M4.5 10.500a6 6 0 1 0 12 0a6 6 0 1 0-12 0 M15 15l5 5",
            down: "M6.5 9.500l5.5 5.500l5.5-5.5"
        })

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: root.paths[root.name] ?? ""
            }
        }
    }
}
