import QtQuick
import QtQuick.Layouts
import qs.sdk

Popup {
    id: root
    readonly property var ctl: plugin ? plugin.main : null
    function tr(key) { return plugin ? plugin.t(key, key) : ""; }
    function s(value) { return plugin ? plugin.s(value) : value; }
    function label(value) { return String(value).replace(/[<>\r\n]/g, " "); }
    function openPanel() { if (shown && ctl) ctl.refresh(false); }
    onShownChanged: openPanel()
    onCtlChanged: openPanel()

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? root.plugin.theme.base : "transparent"
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.s(16)
        active: !!root.ctl
        sourceComponent: panel
    }

    Component {
        id: panel
        ColumnLayout {
            id: body
            readonly property var m: root.ctl
            readonly property var theme: root.plugin.theme
            readonly property bool syncing: !!m.follow
            readonly property bool available: m.allowed && !m.busy
            readonly property bool canPaint: available && m.validTarget
            readonly property string raw: field.text.trim().replace(/^#/, "")
            readonly property bool valid: m.role !== "" || /^[a-fA-F0-9]{6}$/.test(raw)
            readonly property color chosen: m.role ? theme[m.role] : (valid ? "#" + raw : theme.surface2)
            readonly property string message: !m.allowed ? "blocked" : m.busy ? "busy" :
                !valid && !m.role ? "invalid" : syncing && ["ready","sent","idle"].includes(m.status)
                    ? "following" : m.status
            property string profileName: ""
            spacing: root.s(10)

            RowLayout {
                Layout.fillWidth: true
                PluginIcon {
                    text: "󰏘"
                    color: body.theme.mauve
                    font.pixelSize: root.s(19)
                }
                PluginText {
                    Layout.fillWidth: true
                    text: root.tr("name")
                    font.bold: true
                    font.pixelSize: root.s(16)
                }
                PluginIconButton {
                    icon: "󰑐"
                    Accessible.name: root.tr("refresh")
                    enabled: body.available
                    opacity: enabled ? 1 : 0.4
                    onClicked: body.m.refresh(true)
                }
            }
            PluginDropdown {
                id: targets
                Layout.fillWidth: true
                enabled: body.available && !body.syncing && body.m.devices.length > 0
                options: [root.tr("all")].concat(body.m.devices.map((d, i) => (i + 1) + " · " + root.label(d.name)))
                placeholderText: root.tr("target")
                Binding on currentIndex {
                    value: body.m.target === "all" ? 0 : body.m.devices.findIndex(d => d.id === body.m.target) < 0
                        ? -1 : 1 + body.m.devices.findIndex(d => d.id === body.m.target)
                }
                onSelected: function(index) {
                    body.m.target = index === 0 ? "all" : body.m.devices[index - 1].id;
                    root.plugin.setSetting("target", body.m.target);
                    body.m.status = body.m.validTarget ? "ready" : "ambiguous";
                    body.m.detail = "";
                }
            }
            PluginCard {
                Layout.fillWidth: true
                Layout.preferredHeight: root.s(164)
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: root.s(14)
                    spacing: root.s(8)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: root.s(5)
                        Repeater {
                            model: body.m.roles
                            delegate: Rectangle {
                                id: swatch
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.s(28)
                                radius: Math.min(width, height) / 2
                                color: body.theme[modelData]
                                Accessible.role: Accessible.Button
                                Accessible.name: root.tr(modelData)
                                activeFocusOnTab: true
                                enabled: !body.syncing && !body.m.busy
                                border.width: activeFocus || hover.hovered ? root.s(2) : 0
                                border.color: body.theme.text
                                function pick() {
                                    body.m.role = modelData;
                                    field.text = "#" + body.m.hex(color, 100).toUpperCase();
                                }
                                Keys.onSpacePressed: pick()
                                Accessible.onPressAction: pick()
                                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: swatch.pick() }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: root.s(9)
                                    height: width
                                    radius: width / 2
                                    color: body.theme.crust
                                    visible: body.m.role === swatch.modelData
                                }
                            }
                        }
                    }
                    RowLayout {
                        PluginText {
                            Layout.fillWidth: true
                            text: root.tr(body.m.role || "custom")
                            elide: Text.ElideRight
                        }
                        Rectangle {
                            width: root.s(18)
                            height: width
                            radius: width / 2
                            color: "#" + body.m.hex(body.chosen, body.m.intensity)
                        }
                        PluginInput {
                            id: field
                            Layout.preferredWidth: root.s(117)
                            enabled: !body.syncing && !body.m.busy
                            placeholderText: "#RRGGBB"
                            Component.onCompleted: text = body.m.role ? "#" + body.m.hex(body.chosen, 100).toUpperCase() : body.m.custom
                            onTextEdited: function(value) { body.m.custom = value; body.m.role = ""; }
                            onCleared: { body.m.custom = ""; body.m.role = ""; }
                            Connections {
                                target: body
                                function onChosenChanged() {
                                    if (body.m.role) field.text = "#" + body.m.hex(body.chosen, 100).toUpperCase();
                                }
                            }
                        }
                    }
                    RowLayout {
                        PluginText { text: root.tr("intensity"); Layout.fillWidth: true }
                        PluginText { text: body.m.intensity + "%"; color: body.theme.subtext1 }
                    }
                    PluginSlider {
                        Layout.fillWidth: true
                        enabled: !body.syncing && !body.m.busy
                        from: 0
                        to: 100
                        stepSize: 1
                        value: body.m.intensity
                        onMoved: function(val) { body.m.intensity = Math.round(val); }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                PluginButton {
                    Layout.fillWidth: true
                    text: root.tr(body.syncing ? "stop" : "sync")
                    enabled: body.syncing || (body.canPaint && !!body.m.role)
                    opacity: enabled ? 1 : 0.45
                    onClicked: body.syncing ? body.m.stop() : body.m.start()
                }
                PluginButton {
                    Layout.fillWidth: true
                    text: root.tr("off")
                    enabled: body.canPaint
                    opacity: enabled ? 1 : 0.45
                    onClicked: body.m.apply("000000")
                }
                PluginButton {
                    Layout.fillWidth: true
                    text: root.tr("apply")
                    enabled: body.canPaint && body.valid && !body.syncing
                    opacity: enabled ? 1 : 0.45
                    accentColor: body.theme.mauve
                    textColor: body.theme.crust
                    onClicked: body.m.apply(body.m.hex(body.chosen, body.m.intensity))
                }
            }
            PluginText {
                text: root.tr("global")
                font.pixelSize: root.s(11)
                color: body.theme.subtext1
            }
            RowLayout {
                Layout.fillWidth: true
                PluginDropdown {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    enabled: body.available && options.length > 0
                    options: body.m.profiles.map(p => root.label(p))
                    placeholderText: root.tr(options.length ? "profile" : "none")
                    Binding on currentIndex { value: body.m.profiles.indexOf(body.profileName) }
                    onSelected: function(index) { body.profileName = body.m.profiles[index]; }
                }
                PluginButton {
                    text: root.tr("load")
                    enabled: body.available && !!body.profileName && body.m.profiles.includes(body.profileName)
                    opacity: enabled ? 1 : 0.45
                    onClicked: body.m.loadProfile(body.profileName)
                }
            }
            PluginText {
                Layout.fillWidth: true
                Layout.preferredHeight: root.s(34)
                text: root.tr(body.message) + (body.message === "partial" ? body.m.detail : "")
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: body.theme.subtext1
                font.pixelSize: root.s(12)
            }
        }
    }
}
