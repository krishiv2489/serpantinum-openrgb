import QtQuick
import QtQuick.Layouts
import qs.sdk

Popup {
    id: root
    readonly property var ctl: plugin ? plugin.main : null
    property real intro: 0          // 0 = hidden, 1 = fully open
    property var done: null         // shell callback, run after the exit animation

    function tr(key, fallback) { return plugin ? plugin.t(key, fallback || key) : ""; }
    function clean(v) { return String(v).replace(/[<>\r\n]/g, " "); }
    readonly property bool canScan: shown && !!ctl && ctl.allowed
    // The shell calls this before closing; it waits until done() runs
    function startExit(cb) { done = cb; enter.stop(); leave.restart(); }

    onCanScanChanged: if (canScan) ctl.refresh(false)
    onVisibleChanged: { intro = 0; if (visible) enter.restart(); }
    Component.onCompleted: if (visible) enter.restart()

    NumberAnimation { id: enter; target: root; property: "intro"; to: 1; duration: 600; easing.type: Easing.OutExpo }
    SequentialAnimation {
        id: leave
        NumberAnimation { target: root; property: "intro"; to: 0; duration: 160; easing.type: Easing.InQuart }
        ScriptAction {
            script: {
                const callback = root.done;
                root.done = null;
                if (typeof callback === "function") callback();
            }
        }
    }

    PluginCard {
        anchors.fill: parent
        baseColor: root.plugin ? root.plugin.theme.base : "transparent"
        opacity: root.intro
        scale: 0.95 + 0.05 * root.intro
        transform: Translate { y: root.plugin ? root.plugin.s(20) * (1 - root.intro) : 0 }

        Loader {
            anchors.fill: parent
            anchors.margins: root.plugin ? root.plugin.s(16) : 0
            active: !!root.ctl
            sourceComponent: panel
        }
    }

    Component {
        id: panel
        ColumnLayout {
            id: body
            readonly property var m: root.ctl
            readonly property var theme: root.plugin.theme
            readonly property bool ready: m.allowed && m.validTarget   // not "busy": avoids flicker
            readonly property color chosen: m.role ? theme[m.role] : (m.custom || theme.mauve)
            readonly property bool problem: !m.allowed || ["badResponse", "helperMissing", "blocked", "dependency", "python", "offline", "empty", "missing",
                "ambiguous", "missingProfile", "partial", "failed", "unsupported"].includes(m.status)
            spacing: root.plugin.s(12)

            function showHex() { if (m.role) field.text = "#" + m.hex(chosen, 100).toUpperCase(); }
            onChosenChanged: showHex()

            // Header: the orb previews the colour your mouse is getting
            RowLayout {
                Layout.preferredHeight: root.plugin.s(48)
                spacing: root.plugin.s(12)
                Rectangle {
                    Layout.preferredWidth: root.plugin.s(48)
                    Layout.minimumHeight: root.plugin.s(48)
                    radius: width / 2
                    color: "#" + body.m.hex(body.chosen, body.m.intensity)
                    // Direct cycling remains available if a nested dropdown cannot open.
                    objectName: "deviceOrb"
                    Accessible.role: Accessible.Button
                    Accessible.name: root.tr("nextDevice")
                    activeFocusOnTab: body.m.devices.length > 0
                    function nextDevice() {
                        const devices = body.m.devices;
                        if (!devices.length) return;
                        const i = devices.findIndex(d => d.id === body.m.target);
                        body.m.chooseDevice(devices[(i + 1) % devices.length].id);
                    }
                    Keys.onSpacePressed: nextDevice()
                    Accessible.onPressAction: nextDevice()
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: parent.nextDevice() }
                    Behavior on color { ColorAnimation { duration: 250 } }
                    PluginIcon {
                        anchors.centerIn: parent
                        text: "󰍽"
                        font.pixelSize: root.plugin.s(22)
                        color: parent.color.hslLightness > 0.45 ? "black" : "white"
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(2)
                    PluginText { text: "OpenRGB"; font.bold: true; font.pixelSize: root.plugin.s(17) }
                    PluginText {
                        Layout.fillWidth: true
                        text: body.problem ? root.tr(body.m.allowed ? body.m.status : "blocked") + (body.m.status === "partial" ? body.m.detail : "")
                            : body.m.follow ? root.tr("following")
                            : root.tr(body.m.role || "custom")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        color: body.problem ? body.theme.red : body.theme.subtext0
                        font.pixelSize: root.plugin.s(11)
                    }
                }
                PluginIconButton {
                    icon: "󰑐"
                    Accessible.name: root.tr("refresh")
                    onClicked: body.m.refresh(true)
                }
            }

            PluginDropdown {
                Layout.fillWidth: true
                objectName: "targets"
                enabled: body.m.allowed && body.m.devices.length > 0
                options: enabled ? [root.tr("all")].concat(body.m.devices.map(d => root.clean(d.name))) : []
                placeholderText: root.tr("target")
                Binding on currentIndex {
                    value: !body.m.validTarget ? -1 : body.m.target === "all" ? 0 :
                        1 + body.m.devices.findIndex(d => d.id === body.m.target)
                }
                onSelected: function(index) {
                    if (index >= 0 && index <= body.m.devices.length)
                        body.m.chooseDevice(index === 0 ? "all" : body.m.devices[index - 1].id);
                }
            }

            PluginCard {
                Layout.fillWidth: true
                Layout.preferredHeight: colours.implicitHeight + root.plugin.s(28)
                opacity: body.ready ? 1 : 0.45
                enabled: body.ready
                ColumnLayout {
                    id: colours
                    anchors.fill: parent
                    anchors.margins: root.plugin.s(14)
                    spacing: root.plugin.s(10)

                    // Theme swatches: one tap applies, no Apply button
                    RowLayout {
                        spacing: 0
                        Repeater {
                            model: body.m.roles
                            delegate: Item {
                                id: swatch
                                objectName: "swatch-" + modelData
                                required property string modelData
                                readonly property bool picked: body.m.role === modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.plugin.s(28)
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: root.tr(modelData)
                                function pick() {
                                    body.m.role = modelData;
                                    body.showHex();
                                    body.m.commit(body.chosen);
                                }
                                Keys.onSpacePressed: pick()
                                Accessible.onPressAction: pick()
                                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: swatch.pick() }
                                Rectangle {   // selection ring
                                    anchors.centerIn: parent
                                    width: root.plugin.s(28); height: width; radius: width / 2
                                    color: "transparent"
                                    border.width: root.plugin.s(2)
                                    border.color: body.theme[swatch.modelData]
                                    visible: swatch.picked || swatch.activeFocus
                                }
                                Rectangle {   // the dot itself shrinks inside the ring
                                    anchors.centerIn: parent
                                    width: root.plugin.s(swatch.picked ? 18 : hover.hovered ? 26 : 22)
                                    height: width; radius: width / 2
                                    color: body.theme[swatch.modelData]
                                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                }
                            }
                        }
                    }

                    RowLayout {
                        PluginText { Layout.fillWidth: true; text: root.tr("brightness", "Brightness") }
                        PluginText { text: body.m.intensity + "%"; color: body.theme.subtext0 }
                    }
                    PluginSlider {
                        id: level
                        objectName: "brightness"
                        Layout.fillWidth: true
                        from: 0; to: 100; stepSize: 1; defaultValue: 100
                        value: body.m.intensity
                        accentColor: body.chosen
                        onMoved: function(val) {
                            body.m.intensity = Math.round(val);
                            if (!level.isDragging) body.m.commit(body.chosen);
                        }
                        onDragFinished: body.m.commit(body.chosen)
                    }
                    PluginInput {
                        id: field
                        objectName: "hexField"
                        Layout.fillWidth: true
                        placeholderText: "#RRGGBB"
                        Component.onCompleted: text = "#" + body.m.hex(body.chosen, 100).toUpperCase()
                        onTextEdited: function(value) {
                            const raw = value.trim().replace(/^#/, "");
                            if (!/^[0-9a-fA-F]{6}$/.test(raw)) return;   // wait for a full code
                            body.m.custom = "#" + raw;
                            body.m.role = "";
                            body.m.commit(body.chosen);
                        }
                    }
                }
            }

            RowLayout {
                PluginText { Layout.fillWidth: true; text: root.tr("follow_theme", "Follow shell theme") }
                PluginSwitch {
                    objectName: "followSwitch"
                    enabled: body.ready || !!body.m.follow
                    Binding on checked { value: !!body.m.follow }
                    onToggled: function(on) { body.m.setFollow(on); }
                }
            }

            RowLayout {
                spacing: root.plugin.s(8)
                PluginButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: root.plugin.s(126)
                    Layout.minimumWidth: 0
                    icon: "󰐥"
                    text: root.tr("off", "Lights off")
                    enabled: body.ready
                    onClicked: body.m.off()
                }
                PluginDropdown {
                    Layout.fillWidth: true
                    Layout.preferredWidth: root.plugin.s(174)
                    Layout.minimumWidth: 0
                    visible: body.m.profiles.length > 0
                    options: body.m.profiles.map(p => root.clean(p))
                    placeholderText: root.tr("profile", "Profile")
                    id: profiles
                    Accessible.description: root.tr("profileHint")
                    currentIndex: -1
                    onSelected: function(index) {
                        body.m.loadProfile(body.m.profiles[index]);
                        profiles.currentIndex = -1;
                    }
                }
            }
        }
    }
}
