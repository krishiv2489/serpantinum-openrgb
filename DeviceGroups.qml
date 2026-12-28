import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: page
    required property var ctl
    required property var plugin
    signal back()
    property string editing: ""
    property var checkedIds: []
    property string message: ""
    property bool confirming: false
    function tr(key) { return plugin.t(key, key); }
    function edit(group) {
        editing = group ? group.id : "";
        label.text = group ? group.name : "";
        checkedIds = group ? group.id.slice(6).split(",").filter(id => ctl.uniqueDevice(id)) : [];
        confirming = false;
        message = group && checkedIds.length !== group.id.slice(6).split(",").length ? "offlineMembers" : "";
    }
    Component.onCompleted: edit(ctl.currentGroup)
    spacing: plugin.s(10)
    RowLayout {
        PluginButton {
            objectName: "leaveGroups"
            text: page.tr("back")
            onClicked: page.back()
        }
        PluginText {
            Layout.fillWidth: true
            text: page.tr("groups")
            font.bold: true
            font.pixelSize: page.plugin.s(16)
        }
        PluginButton {
            visible: !!page.editing
            objectName: "deleteGroup"
            icon: page.confirming ? "󰄬" : "󰆴"
            Accessible.name: page.tr("removeGroup")
            onClicked: {
                if (page.confirming) {
                    page.ctl.deleteGroup(page.editing);
                    page.edit(null);
                } else {
                    page.confirming = true;
                    page.message = "confirmDelete";
                }
            }
        }
    }
    PluginDropdown {
        objectName: "chooseGroup"
        Layout.fillWidth: true
        options: [page.tr("newGroup")].concat(page.ctl.groups.map(g => g.name))
        Binding on currentIndex { value: 1 + page.ctl.groups.findIndex(g => g.id === page.editing) }
        onSelected: function(index) { page.edit(index ? page.ctl.groups[index-1] : null); }
    }
    PluginInput {
        id: label
        objectName: "groupName"
        Layout.fillWidth: true
        placeholderText: page.tr("groupName")
    }
    PluginText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: page.plugin.theme.subtext1
        font.pixelSize: page.plugin.s(12)
        text: page.tr(page.message || "groupHint")
    }
    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: page.plugin.s(6)
        model: page.ctl.devices
        delegate: RowLayout {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            height: page.plugin.s(36)
            PluginText {
                text: row.modelData.name
                textFormat: Text.PlainText
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
            PluginSwitch {
                objectName: "member" + row.index
                Accessible.name: row.modelData.name
                enabled: page.ctl.uniqueDevice(row.modelData.id)
                Binding on checked { value: page.checkedIds.includes(row.modelData.id) }
                onToggled: function(on) {
                    page.confirming = false;
                    page.message = "";
                    const rest = page.checkedIds.filter(id => id !== row.modelData.id);
                    page.checkedIds = on ? rest.concat([row.modelData.id]) : rest;
                }
            }
        }
    }
    PluginButton {
        objectName: "saveGroup"
        Layout.fillWidth: true
        text: page.tr("saveGroup") + " · " + page.checkedIds.length
        enabled: !!label.text.trim() && page.checkedIds.length >= 2 && page.checkedIds.length <= 16
        opacity: enabled ? 1 : 0.5
        onClicked: {
            if (page.ctl.saveGroup(label.text, page.checkedIds, page.editing)) page.back();
            else page.message = "groupError";
        }
    }
}
