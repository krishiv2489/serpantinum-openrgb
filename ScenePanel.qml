import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: page
    required property var plugin
    required property var ctl
    signal back()
    signal applied()
    readonly property var library: ctl.library
    property string notice: ""
    property int deleting: -1
    function tr(key) { return plugin.t(key, key); }
    spacing: plugin.s(10)
    RowLayout {
        PluginButton {
            objectName: "leaveScenes"
            text: page.tr("back")
            onClicked: page.back()
        }
        PluginText {
            Layout.fillWidth: true
            text: page.tr("scenes")
            font.bold: true
            font.pixelSize: page.plugin.s(16)
        }
        PluginIconButton {
            Accessible.name: page.tr("refresh")
            icon: "󰑐"
            enabled: !page.ctl.busy
            onClicked: {
                page.notice = "";
                page.ctl.refresh(false);
            }
        }
    }
    PluginText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        font.pixelSize: page.plugin.s(12)
        color: page.plugin.theme.subtext1
        text: page.tr(page.notice || "sceneHint").replace("{count}", page.ctl.sceneRecords.length)
    }
    RowLayout {
        PluginInput {
            id: label
            objectName: "sceneName"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            placeholderText: page.tr("sceneName")
        }
        PluginButton {
            objectName: "saveScene"
            text: page.tr("save")
            enabled: !page.ctl.busy && !page.ctl.wanted && !!label.text.trim() && !!page.ctl.sceneRecords.length
            opacity: enabled ? 1 : 0.5
            onClicked: {
                if (page.library.save(label.text, page.ctl.sceneRecords)) {
                    page.notice = "saved";
                    label.text = "";
                    page.deleting = -1;
                } else page.notice = "sceneInvalid";
            }
        }
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: page.plugin.s(6)
        model: page.library.scenes
        PluginText {
            visible: list.count === 0
            anchors.centerIn: parent
            text: page.tr("noScenes")
            color: page.plugin.theme.subtext1
        }
        delegate: RowLayout {
            id: row
            required property var modelData
            required property int index
            width: list.width
            PluginButton {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                objectName: "applyScene" + row.index
                text: page.library.validName(row.modelData.name) ? row.modelData.name.slice(0, 20) : "—"
                enabled: !page.ctl.busy
                onClicked: {
                    if (page.ctl.loadScene(page.library.scenes[row.index].records)) page.applied();
                    else page.notice = "sceneUnavailable";
                }
            }
            PluginIconButton {
                objectName: "exportScene" + row.index
                icon: "󰆏"
                Accessible.name: page.tr("exportScene")
                onClicked: {
                    transfer.text = page.library.encode(row.index);
                    page.notice = "exportHint";
                }
            }
            PluginIconButton {
                objectName: "deleteScene" + row.index
                icon: page.deleting === row.index ? "󰄬" : "󰆴"
                Accessible.name: page.tr(page.deleting === row.index ? "confirmDelete" : "deleteScene")
                onClicked: {
                    if (page.deleting === row.index) {
                        page.deleting = -1;
                        page.notice = "";
                        page.library.remove(row.index);
                    } else {
                        page.deleting = row.index;
                        page.notice = "confirmDelete";
                    }
                }
            }
        }
    }
    RowLayout {
        PluginInput {
            id: transfer
            objectName: "sceneJson"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            placeholderText: page.tr("sceneJson")
        }
        PluginButton {
            objectName: "importScene"
            text: page.tr("importScene")
            enabled: !!transfer.text.trim()
            opacity: enabled ? 1 : 0.5
            onClicked: {
                if (page.library.decode(transfer.text)) {
                    transfer.text = "";
                    page.notice = "saved";
                    page.deleting = -1;
                } else page.notice = "sceneInvalid";
            }
        }
    }
}
