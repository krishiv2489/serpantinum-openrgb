import QtQuick
import qs.sdk

BarFace {
    id: root
    readonly property var controller: plugin ? plugin.main : null
    readonly property bool following: !!controller && controller.follow !== null && controller.allowed
    tooltip: following ? plugin.t("following", "Following shell theme") : "OpenRGB"
    onClicked: root.togglePopup("lights")

    PluginIcon {
        text: "󰏘"
        font.pixelSize: root.s(16)
        color: root.following && root.plugin.setting("tint", true)
            ? root.plugin.theme[root.controller.follow.role] : (root.plugin ? root.plugin.theme.text : "transparent")
    }
}
