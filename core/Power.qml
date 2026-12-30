import QtQuick
import Quickshell.Services.UPower

Item {
    readonly property bool low: UPower.onBattery
}
