import QtQuick
import Quickshell.Wayland

Item {
    id: source
    property int minutes: 5
    readonly property bool idle: monitor.isIdle
    IdleMonitor {
        id: monitor
        timeout: source.minutes * 60
    }
}
