import QtQuick
import Quickshell.Services.UPower

Item {
    readonly property bool discharging: UPower.onBattery
}
