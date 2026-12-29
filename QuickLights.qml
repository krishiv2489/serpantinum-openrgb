import QtQuick
import QtQuick.Layouts
import qs.sdk

Popup {
    id: root
    readonly property var ctl: plugin ? plugin.main : null
    readonly property bool connected: !!ctl && ctl.allowed && !ctl.setupState
    readonly property bool ready: connected && ctl.scopeValid && !ctl.busy
    readonly property bool scan: shown && !!ctl && ctl.allowed
    onScanChanged: if (scan) ctl.refresh(false)
    function tr(key) { return plugin ? plugin.t(key, key) : ""; }
    function s(n) { return plugin ? plugin.s(n) : n; }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? root.plugin.theme.base : "transparent"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.s(14)
            spacing: root.s(8)
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: root.s(2)
                    PluginText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        font.bold: true
                        text: !root.connected ? root.tr("name") :
                            root.ctl.device ? root.ctl.library.nameOf(root.ctl.device) :
                            root.ctl.currentGroup ? root.ctl.currentGroup.name :
                            root.ctl.target === "all" ? root.tr("all") : root.tr("target")
                    }
                    PluginText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        font.pixelSize: root.s(11)
                        color: root.plugin ? root.plugin.theme.subtext1 : "transparent"
                        text: !root.connected ? root.tr("connection") :
                            !root.ctl.scopeValid ? root.tr("missing") :
                            root.ctl.zone ? root.ctl.zone.name : root.tr("whole")
                    }
                }
                PluginButton {
                    text: root.tr("expand")
                    objectName: "expandQuick"
                    onClicked: {
                        const popups = root.plugin.popups;
                        popups.close("quick");
                        popups.open("lights");
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.s(28)
                spacing: 0
                Repeater {
                    model: root.ctl ? root.ctl.roles : []
                    delegate: Item {
                        id: chip
                        required property string modelData
                        objectName: "quick_" + modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        enabled: root.ready
                        opacity: enabled ? 1 : 0.45
                        Accessible.role: Accessible.Button
                        Accessible.name: root.tr(modelData)
                        activeFocusOnTab: true
                        function apply() { if (enabled) root.ctl.pickRole(modelData); }
                        Accessible.onPressAction: apply()
                        Keys.onSpacePressed: apply()
                        Keys.onReturnPressed: apply()
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: chip.apply() }
                        Rectangle {
                            anchors.centerIn: parent
                            width: root.s(22)
                            height: width
                            radius: width / 2
                            color: root.plugin.theme[chip.modelData]
                            border.width: chip.activeFocus || hover.hovered ||
                                root.ctl.role === chip.modelData ? root.s(2) : 0
                            border.color: root.plugin.theme.text
                        }
                    }
                }
            }
            RowLayout {
                PluginSlider {
                    id: brightness
                    objectName: "quickBrightness"
                    Layout.fillWidth: true
                    Accessible.name: root.tr("brightness")
                    enabled: root.ready && !root.ctl.automatic
                    from: 0
                    to: 100
                    stepSize: 1
                    defaultValue: 100
                    Binding on value { value: root.ctl ? root.ctl.intensity : 100 }
                    function commit(value) {
                        if (!enabled) return;
                        root.ctl.intensity = Math.round(value);
                        root.ctl.commit(root.ctl.stopColour(root.ctl.role || root.ctl.custom));
                    }
                    onMoved: function(v) { if (!isDragging) commit(v); }
                    onDragFinished: commit(value)
                }
                PluginText {
                    text: root.connected ? Math.round(brightness.value) + "%" : "—"
                }
            }
            RowLayout {
                PluginButton {
                    objectName: "quickOff"
                    text: root.tr("off")
                    enabled: root.ready
                    onClicked: root.ctl.off()
                }
                Item { Layout.fillWidth: true }
                PluginText { text: root.tr("sync") }
                PluginSwitch {
                    objectName: "quickFollow"
                    enabled: root.ready && (root.ctl.canFollow || !!root.ctl.follow)
                    Accessible.name: root.tr("follow_theme")
                    Binding on checked { value: !!root.ctl && !!root.ctl.follow }
                    onToggled: function(on) { root.ctl.setFollow(on); }
                }
            }
        }
    }
}
