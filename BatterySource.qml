import QtQuick

QtObject {
    required property var plugin
    required property bool tracking
    readonly property bool permitted: !!plugin && plugin.permissions.has("system")
    readonly property var source: tracking && permitted ? plugin.system : null
    readonly property bool discharging: !!source && source.battery >= 0 && source.charging === false
}
