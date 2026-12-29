import QtQuick
import qs.sdk

BarFace {
    id: root
    readonly property var controller: plugin ? plugin.main : null
    readonly property bool following: !!controller && controller.follow !== null && controller.allowed
    tooltip: plugin ? (following ? plugin.t("following", "Synced") : plugin.t("name", "OpenRGB"))
        + " · " + plugin.t("quickHint", "Right-click for quick controls") : ""
    onClicked: root.togglePopup("lights")
    onRightClicked: root.togglePopup("quick")

    RgbRing {
        size: root.s(17)
        theme: root.plugin ? root.plugin.theme : null
        tintRole: root.following && root.plugin.setting("tint", true)
            ? root.controller.follow.role : ""
    }
}
