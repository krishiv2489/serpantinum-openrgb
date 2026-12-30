import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables as Shell

ColumnLayout {
    id: page
    required property var plugin
    required property var ctl
    signal back()
    signal openRules()
    function tr(key) { return plugin.t(key, key); }
    function s(n) { return plugin.s(n); }
    readonly property var theme: plugin.theme
    readonly property var sections: [
        {title:"startup", keys:["autoStart", "restoreLast"]},
        {title:"appearance", keys:["tint", "livePreview", "preferHsv", "reduceMotion"]}
    ]
    spacing: s(12)

    RowLayout {
        spacing: page.s(10)
        PluginButton {
            objectName: "leaveSettings"
            text: page.tr("done")
            onClicked: page.back()
        }
        PluginText {
            Layout.fillWidth: true
            text: page.tr("settings")
            font.bold: true
            font.pixelSize: page.s(16)
        }
    }

    Flickable {
        id: scroll
        objectName: "settingsScroll"
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: settingsColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ColumnLayout {
            id: settingsColumn
            width: scroll.width - page.s(7)
            spacing: page.s(14)
            ColumnLayout {
                id: deviceRow
                visible: !!page.ctl.device
                Layout.fillWidth: true
                spacing: page.s(6)
                readonly property var current: page.ctl.device
                property bool star: false
                function reload() {
                    const item = current && page.ctl.library.names.find(n => n.id === current.id);
                    nickname.text = item ? item.name : "";
                    star = !!item && item.star === true;
                }
                Component.onCompleted: reload()
                onCurrentChanged: if (nickname) reload()
                PluginText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: deviceRow.current ? deviceRow.current.name : ""
                    color: page.theme.subtext0
                    font.pixelSize: page.s(12)
                    font.bold: true
                }
                RowLayout {
                    PluginInput {
                        id: nickname
                        objectName: "deviceName"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        placeholderText: page.tr("nickname")
                        onTextEdited: deviceNotice.text = ""
                    }
                    PluginIconButton {
                        objectName: "favouriteDevice"
                        icon: deviceRow.star ? "󰓎" : "󰓒"
                        Accessible.name: page.tr("favourite")
                        onClicked: {
                            deviceRow.star = !deviceRow.star;
                            deviceNotice.text = "";
                        }
                    }
                    PluginButton {
                        objectName: "saveDevice"
                        text: page.tr("save")
                        onClicked: deviceNotice.text = page.tr(
                            page.ctl.renameDevice(nickname.text, deviceRow.star) ? "saved" : "nicknameError")
                    }
                }
                PluginText {
                    id: deviceNotice
                    visible: !!text
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.pixelSize: page.s(11)
                    color: page.theme.subtext1
                }
            }
            Repeater {
                model: page.sections
                delegate: ColumnLayout {
                    id: section
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: page.s(6)
                    PluginText {
                        text: page.tr(section.modelData.title)
                        color: page.theme.subtext0
                        font.pixelSize: page.s(12)
                        font.bold: true
                    }
                    Repeater {
                        model: section.modelData.keys
                        delegate: Shell.SettingsRow {
                            id: entry
                            required property string modelData
                            objectName: "row_" + modelData
                            Layout.fillWidth: true
                            searchable: false
                            stackBelowWidth: 0
                            wrapText: true
                            title: page.tr(modelData === "restoreLast" ? "restoreShort" : modelData)
                            description: page.tr(modelData + "Hint")

                            PluginSwitch {
                                objectName: "pref_" + entry.modelData
                                Accessible.name: entry.title
                                Accessible.description: entry.description
                                Binding on checked { value: page.ctl[entry.modelData] }
                                onToggled: function(on) {
                                    if (entry.modelData === "autoStart") page.ctl.setAutoStart(on);
                                    else page.plugin.setSetting(entry.modelData, on);
                                }
                                onActiveFocusChanged: {
                                    if (!activeFocus) return;
                                    const top = entry.mapToItem(settingsColumn, 0, 0).y;
                                    const bottom = top + entry.height;
                                    if (top < scroll.contentY) scroll.contentY = top;
                                    else if (bottom > scroll.contentY + scroll.height)
                                        scroll.contentY = bottom - scroll.height;
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            parent: scroll
            anchors.right: parent.right
            visible: scroll.contentHeight > scroll.height
            y: scroll.visibleArea.yPosition * scroll.height
            width: page.s(3)
            height: scroll.visibleArea.heightRatio * scroll.height
            radius: width / 2
            color: page.theme.surface2
        }
    }
    PluginButton {
        Layout.fillWidth: true
        objectName: "settingsRules"
        text: page.tr("lightingRules")
        onClicked: page.openRules()
    }
}
