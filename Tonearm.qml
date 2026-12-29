import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property real progress: 0
    property bool down: false
    property color shadowColor
    property color dark
    property color metal
    property color shine
    property color warm

    readonly property real reach: 25.6
    readonly property var pivot: [28.7, 12.6, 10.6]
    readonly property var spindle: [5.5, 0.4]
    readonly property real grooveOuter: 14.4
    readonly property real grooveInner: 6.3

    readonly property real target: down ? angleFor(grooveOuter + (grooveInner - grooveOuter) * Math.min(1, Math.max(0, progress))) : -7
    property real angle: -7
    onTargetChanged: follow()
    Component.onCompleted: follow()

    function follow() {
        if (swing.running && Math.abs(target - swing.to) < 1)
            return;
        if (Math.abs(target - angle) < 1) {
            angle = target;
            return;
        }
        swing.stop();
        swing.from = angle;
        swing.to = target;
        swing.start();
    }
    NumberAnimation {
        id: swing
        target: root
        property: "angle"
        duration: 1300
        easing.type: Easing.InOutSine
    }

    property real lift: down ? 0 : 1

    Behavior on lift {
        SequentialAnimation {
            PauseAnimation {
                duration: root.down ? 1300 : 0
            }
            NumberAnimation {
                duration: 450
                easing.type: Easing.InOutSine
            }
        }
    }

    function angleFor(radius) {
        const dx = spindle[0] - pivot[0], dz = spindle[1] - pivot[2];
        const d = Math.hypot(dx, dz);
        const inner = Math.acos((reach * reach + d * d - radius * radius) / (2 * reach * d));
        return -(Math.atan2(-dx, -dz) - inner) * 180 / Math.PI;
    }

    function project(x, y, z) {
        const cp = 0.8910065242, sp = 0.4539904997;
        const dy = y - 71.0187649661, dz = z + 115.8308481445;
        const depth = dz * cp - dy * sp;
        return Qt.point(960 + 2010 * x / depth, 720 - 2010 * (dy * cp + dz * sp) / depth);
    }

    function at(along, side, height) {
        const a = angle * Math.PI / 180;
        const dx = Math.sin(a), dz = -Math.cos(a);
        return project(pivot[0] + dx * along - dz * side, height, pivot[2] + dz * along + dx * side);
    }

    readonly property real tip: 11.9 + lift * 1.5
    readonly property real hub: 14.0
    function heightAt(along) {
        return hub + (tip + 0.7 - hub) * along / reach;
    }

    readonly property var tube: [0, 0.25, 0.5, 0.75, 1].map(k => at(reach * 0.86 * k, Math.sin(k * Math.PI * 1.0) * 0.55, heightAt(reach * 0.86 * k)))
    readonly property var cast: [0.10, 0.4, 0.7, 1].map(k => {
        const p = at(reach * k, -0.4, 11.5);
        return Qt.point(p.x - 6 - lift * 7, p.y + 5 + lift * 5);
    })
    readonly property var shell: [at(reach * 0.80, -0.55, heightAt(reach * 0.80)), at(reach * 0.80, 0.55, heightAt(reach * 0.80)), at(reach * 0.86, 0.95, heightAt(reach * 0.86)), at(reach * 1.0, 0.8, tip + 0.6), at(reach * 1.0, -0.8, tip + 0.6), at(reach * 0.86, -0.95, heightAt(reach * 0.86))]
    readonly property var shellFront: [shell[4], shell[3], at(reach * 1.0, 0.75, tip - 0.5), at(reach * 1.0, -0.75, tip - 0.5)]
    readonly property var weight: [at(-2.6, 0, hub), at(-6.4, 0, hub + 0.1)]
    readonly property point centre: at(0, 0, hub)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.shadowColor
            strokeWidth: 8
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathPolyline {
                path: root.cast
            }
        }
        ShapePath {
            strokeColor: root.dark
            strokeWidth: 10
            fillColor: "transparent"
            PathPolyline {
                path: [root.centre, root.weight[1]]
            }
        }
        ShapePath {
            strokeColor: root.dark
            strokeWidth: 30
            fillColor: "transparent"
            PathPolyline {
                path: root.weight
            }
        }
        ShapePath {
            strokeColor: root.metal
            strokeWidth: 6
            fillColor: "transparent"
            PathPolyline {
                path: root.weight.map(p => Qt.point(p.x + 8, p.y - 1))
            }
        }
        ShapePath {
            strokeColor: root.dark
            strokeWidth: 9.5
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: root.tube
            }
        }
        ShapePath {
            strokeColor: root.metal
            strokeWidth: 7
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: root.tube
            }
        }
        ShapePath {
            strokeColor: root.shine
            strokeWidth: 2.2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathPolyline {
                path: root.tube.map(p => Qt.point(p.x + 1.7, p.y - 0.8))
            }
        }
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillColor: root.dark
            PathPolyline {
                path: root.shellFront.concat([root.shellFront[0]])
            }
        }
        ShapePath {
            strokeColor: root.shine
            strokeWidth: 1.2
            fillColor: root.warm
            joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: root.shell.concat([root.shell[0]])
            }
        }
        ShapePath {
            strokeColor: root.metal
            strokeWidth: 2
            fillColor: root.dark
            PathAngleArc {
                centerX: root.centre.x
                centerY: root.centre.y
                radiusX: 23
                radiusY: 12
                startAngle: 0
                sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillColor: root.shine
            PathAngleArc {
                centerX: root.centre.x
                centerY: root.centre.y - 1
                radiusX: 7
                radiusY: 3.8
                startAngle: 0
                sweepAngle: 360
            }
        }
    }
}
