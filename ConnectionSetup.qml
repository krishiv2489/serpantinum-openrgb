import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: page
    signal openSettings()
    required property var plugin
    required property var ctl
    readonly property string stateKey: ctl.setupState
    function tr(key) { return plugin.t(key, key); }
    spacing: plugin.s(12)
    RowLayout {
        spacing: page.plugin.s(12)
        PluginIcon {
            text: "󰌶"
            color: page.plugin.theme.mauve
            font.pixelSize: page.plugin.s(26)
        }
        PluginText {
            Layout.fillWidth: true
            text: "OpenRGB"
            font.bold: true
            font.pixelSize: page.plugin.s(17)
        }
        PluginIconButton {
            objectName: "offlineSettings"
            visible: page.ctl.allowed
            icon: "󰒓"
            Accessible.name: page.tr("settings")
            onClicked: page.openSettings()
        }
    }
    Item { Layout.fillHeight: true }
    PluginText {
        Layout.fillWidth: true
        text: page.tr(page.stateKey === "startingServer" ? "startingServer" :
            page.stateKey === "empty" ? "noDevices" : "connection")
        font.pixelSize: page.plugin.s(17)
        font.bold: true
        wrapMode: Text.Wrap
    }
    PluginText {
        Layout.fillWidth: true
        text: page.tr(page.stateKey === "startingServer" ? "detecting" : page.stateKey || "busy")
        color: page.plugin.theme.subtext1
        wrapMode: Text.Wrap
    }
    Item { Layout.fillHeight: true }
    ColumnLayout {
        visible: page.ctl.allowed && (page.ctl.autoStart || page.stateKey === "offline")
        spacing: page.plugin.s(8)
        RowLayout {
            PluginText {
                Layout.fillWidth: true
                text: page.tr("autoStart")
                wrapMode: Text.Wrap
            }
            PluginSwitch {
                objectName: "autoServer"
                Accessible.name: page.tr("autoStart")
                Binding on checked { value: page.ctl.autoStart }
                onToggled: function(on) { page.ctl.setAutoStart(on); }
            }
        }
        PluginText {
            Layout.fillWidth: true
            text: page.tr("localOnly")
            color: page.plugin.theme.subtext1
            font.pixelSize: page.plugin.s(12)
            wrapMode: Text.Wrap
        }
    }
    PluginButton {
        objectName: "retryConnection"
        Layout.fillWidth: true
        visible: page.ctl.allowed
        enabled: !page.ctl.busy && page.stateKey !== "startingServer"
        text: page.tr("retry")
        onClicked: page.ctl.retryConnection()
    }
}
