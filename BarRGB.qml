import QtQuick
import qs.sdk

BarFace {
    id: root
    readonly property var controller: plugin ? plugin.main : null
    readonly property bool following: !!controller && controller.follow !== null && controller.allowed
    tooltip: following ? plugin.t("following", "Following shell theme") : "OpenRGB"
    onClicked: root.togglePopup("lights")

    RgbRing {
        size: root.s(17)
        theme: root.plugin ? root.plugin.theme : null
        tintRole: root.following && root.plugin.setting("tint", true)
            ? root.controller.follow.role : ""
    }
}
