import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: page
    required property var plugin
    required property var rules
    signal back()
    function tr(key) { return plugin.t(key, key); }
    function s(value) { return plugin.s(value); }
    readonly property var hours: Array.from({length:24}, (_,i) => ("0"+i).slice(-2)+":00")
    spacing: s(10)
    RowLayout {
        PluginButton {
            objectName: "leaveRules"
            text: page.tr("done")
            onClicked: page.back()
        }
        PluginText {
            Layout.fillWidth: true
            text: page.tr("lightingRules")
            font.bold: true
            font.pixelSize: page.s(16)
        }
    }
    PluginText {
        Layout.fillWidth: true
        color: page.rules.unavailable ? page.plugin.theme.red : page.plugin.theme.subtext1
        font.pixelSize: page.s(12)
        wrapMode: Text.Wrap
        text: page.tr(page.rules.needsSystem ? "needsSystem" : page.rules.unavailable ? "sensorError" : page.rules.tracking ? "rulesHint" : "enableSync")
    }
    Flickable {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: content
            width: scroll.width
            spacing: page.s(12)
            Repeater {
                model: ["battery", "night", "idle", "lock"]
                delegate: ColumnLayout {
                    id: row
                    required property string modelData
                    readonly property bool selected: page.rules[modelData]
                    Layout.fillWidth: true
                    spacing: page.s(7)
                    RowLayout {
                        Layout.preferredHeight: page.s(30)
                        PluginText {
                            Layout.fillWidth: true
                            text: page.tr(row.modelData + "Rule")
                        }
                        PluginSwitch {
                            objectName: row.modelData + "Rule"
                            Accessible.name: page.tr(row.modelData + "Rule")
                            Binding on checked { value: row.selected }
                            onToggled: function(on) { page.rules.save(row.modelData, on); }
                        }
                    }
                    RowLayout {
                        visible: row.selected && row.modelData === "night"
                        Repeater {
                            model: ["start","end"]
                            delegate: ColumnLayout {
                                required property string modelData
                                id: timeField
                                Layout.fillWidth: true
                                spacing: page.s(4)
                                PluginText {
                                    text: page.tr(timeField.modelData === "start" ? "nightFrom" : "nightUntil")
                                    color: page.plugin.theme.subtext1
                                    font.pixelSize: page.s(11)
                                }
                                PluginDropdown {
                                    readonly property string key: timeField.modelData
                                    objectName: key + "Hour"
                                    Accessible.name: page.tr(key + "Hour")
                                    Layout.fillWidth: true
                                    options: page.hours
                                    Binding on currentIndex { value: page.rules[timeField.modelData] }
                                    onSelected: function(i) {
                                        if (i >= 0 && i < 24) page.rules.save(timeField.modelData, i);
                                    }
                                }
                            }
                        }
                    }
                    PluginText {
                        visible: row.selected && row.modelData === "night" && page.rules.start === page.rules.end
                        color: page.plugin.theme.red
                        text: page.tr("sameHours")
                        font.pixelSize: page.s(12)
                    }
                    RowLayout {
                        visible: row.selected && row.modelData === "idle"
                        PluginText {
                            Layout.preferredWidth: page.s(48)
                            text: page.tr("after")
                            font.pixelSize: page.s(12)
                            color: page.plugin.theme.subtext1
                        }
                        PluginSlider {
                            id: delay
                            Layout.fillWidth: true
                            from: 1
                            to: 60
                            stepSize: 1
                            accentColor: page.plugin.theme.mauve
                            Accessible.name: page.tr("idleDelay")
                            Binding on value { value: page.rules.minutes }
                            onMoved: function(v) { if (!isDragging) page.rules.save("minutes",Math.round(v)); }
                            onDragFinished: page.rules.save("minutes",Math.round(value))
                        }
                        PluginText {
                            objectName: row.modelData === "idle" ? "idleDuration" : ""
                            Layout.minimumWidth: page.s(56)
                            horizontalAlignment: Text.AlignRight
                            text: page.tr("idleMinutes").replace("{minutes}", Math.round(delay.value))
                        }
                    }
                    RowLayout {
                        visible: row.selected && row.modelData !== "lock"
                        PluginText {
                            Layout.preferredWidth: page.s(48)
                            text: page.tr("limit")
                            font.pixelSize: page.s(12)
                            color: page.plugin.theme.subtext1
                        }
                        PluginSlider {
                            id: cap
                            objectName: row.modelData + "Limit"
                            readonly property string key: row.modelData + "Limit"
                            Layout.fillWidth: true
                            from: 0
                            to: 100
                            stepSize: 1
                            accentColor: page.plugin.theme.mauve
                            Accessible.name: page.tr("maxBrightness")
                            Binding on value { value: page.rules[cap.key] || 0 }
                            onMoved: function(v) { if (!isDragging) page.rules.save(key,Math.round(v)); }
                            onDragFinished: page.rules.save(key,Math.round(value))
                        }
                        PluginText { Layout.preferredWidth: page.s(56); horizontalAlignment: Text.AlignRight; text: Math.round(cap.value) + "%" }
                    }
                }
            }
        }
    }
}
