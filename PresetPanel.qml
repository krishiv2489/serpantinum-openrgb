import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: panel
    required property var plugin
    required property var ctl
    signal back()
    signal openScenes()
    property string notice: ""
    property int confirmIndex: -1
    function tr(key) { return plugin.t(key, key); }
    spacing: plugin.s(10)
    RowLayout {
        PluginButton {
            text: panel.tr("back")
            objectName: "back"
            onClicked: panel.back()
        }
        PluginText {
            text: panel.tr("looks")
            Layout.fillWidth: true
            font.bold: true
            font.pixelSize: panel.plugin.s(16)
        }
        PluginButton {
            objectName: "openScenes"
            text: panel.tr("scenes")
            onClicked: panel.openScenes()
        }
    }
    PluginText {
        Layout.fillWidth: true
        text: panel.notice || panel.tr("saveHint")
        wrapMode: Text.Wrap
        color: panel.plugin.theme.subtext1
        font.pixelSize: panel.plugin.s(12)
    }
    RowLayout {
        PluginInput {
            id: label
            objectName: "presetName"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            placeholderText: panel.tr("presetName")
        }
        PluginButton {
            objectName: "savePreset"
            text: panel.tr("save")
            enabled: panel.ctl.scopeValid && panel.ctl.allowed && !!label.text.trim()
            opacity: enabled ? 1 : 0.5
            onClicked: {
                if (panel.ctl.savePreset(label.text)) {
                    panel.notice = panel.tr("saved");
                    label.text = "";
                    panel.confirmIndex = -1;
                } else panel.notice = panel.tr("presetError");
            }
        }
    }
    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: panel.plugin.s(6)
        clip: true
        model: panel.ctl.presets
        PluginText {
            visible: list.count === 0
            anchors.centerIn: parent
            text: panel.tr("noPresets")
            color: panel.plugin.theme.subtext1
        }
        delegate: RowLayout {
            id: row
            required property var modelData
            required property int index
            width: list.width
            readonly property bool sameTarget: modelData.target === panel.ctl.target
            PluginButton {
                objectName: "usePreset" + row.index
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: row.modelData.name.slice(0, 21)
                opacity: row.sameTarget ? 1 : .6
                onClicked: {
                    if (panel.ctl.loadPreset(row.index)) panel.back();
                    else panel.notice = panel.tr(row.sameTarget ? "stale" : "wrongTarget");
                }
            }
            PluginButton {
                objectName: "deletePreset" + row.index
                icon: panel.confirmIndex === row.index ? "󰄬" : "󰆴"
                Accessible.name: panel.tr(panel.confirmIndex === row.index ? "confirmDelete" : "deletePreset")
                onClicked: {
                    if (panel.confirmIndex === row.index) {
                        panel.confirmIndex = -1;
                        panel.notice = "";
                        panel.ctl.removePreset(row.index);
                    } else {
                        panel.confirmIndex = row.index;
                        panel.notice = panel.tr("confirmDelete");
                    }
                }
            }
        }
    }
    PluginText {
        visible: panel.ctl.mice.length > 1 || !!panel.ctl.groupMouse
        Layout.fillWidth: true
        text: panel.tr("mouseHint")
        wrapMode: Text.Wrap
        font.pixelSize: panel.plugin.s(12)
        color: panel.plugin.theme.subtext1
    }
    PluginDropdown {
        visible: panel.ctl.mice.length > 1 || !!panel.ctl.groupMouse
        objectName: "primaryMouse"
        Layout.fillWidth: true
        options: [panel.tr("allMice")].concat(panel.ctl.mice.map(d => d.name.replace(/[<>\r\n]/g, " ")))
        placeholderText: panel.tr("missing")
        Binding on currentIndex {
            value: !panel.ctl.groupMouse ? 0 : optionsIndex()
            function optionsIndex() {
                const i = panel.ctl.mice.findIndex(d => d.id === panel.ctl.groupMouse);
                return i < 0 ? -1 : i + 1;
            }
        }
        onSelected: function(i) {
            if (i >= 0 && i <= panel.ctl.mice.length)
                panel.ctl.chooseGroupMouse(i ? panel.ctl.mice[i - 1].id : "");
        }
    }
}
