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

    property bool managing: false
    property string section: ""
    Connections {
        target: root.ctl
        function onTargetChanged() { if (root.section === "layout" || root.section === "gradient") root.section = ""; }
    }
    onCanScanChanged: {
        if (ctl) ctl.panelOpen = canScan;
        if (canScan) ctl.refresh(false);
        else { managing = false; section = ""; }
    }
    Component.onDestruction: if (ctl) ctl.panelOpen = false
    onVisibleChanged: { intro = 0; if (visible) enter.restart(); }
    Component.onCompleted: if (visible) enter.restart()

    NumberAnimation { id: enter; target: root; property: "intro"; to: 1; duration: root.ctl && root.ctl.reduceMotion ? 0 : 260; easing.type: Easing.OutExpo }
    SequentialAnimation {
        id: leave
        NumberAnimation { target: root; property: "intro"; to: 0; duration: root.ctl && root.ctl.reduceMotion ? 0 : 140; easing.type: Easing.InQuart }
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
            sourceComponent: root.section === "settings" ? settingsPage :
                root.section === "settingsRules" ? rulesPage :
                root.ctl && root.ctl.setupState ? connectionPage :
                root.section === "gradient" && root.ctl && root.ctl.rampMode ? gradientPage :
                root.section === "rules" ? rulesPage :
                root.section === "groups" ? groupPage :
                root.section === "layout" && root.ctl && root.ctl.device ? layoutPage :
                root.section === "scenes" ? scenesPage :
                root.managing ? presetsPage : panel
        }
    }

    Component {
        id: settingsPage
        Preferences {
            plugin: root.plugin
            ctl: root.ctl
            onBack: root.section = ""
            onOpenRules: root.section = "settingsRules"
        }
    }
    Component {
        id: rulesPage
        RulesPanel {
            plugin: root.plugin
            rules: root.ctl.rules
            onBack: root.section = root.section === "settingsRules" ? "settings" : ""
        }
    }
    Component {
        id: gradientPage
        GradientEditor {
            ctl: root.ctl
            plugin: root.plugin
            onBack: root.section = ""
        }
    }
    Component {
        id: groupPage
        DeviceGroups {
            ctl: root.ctl
            plugin: root.plugin
            onBack: root.section = ""
        }
    }
    Component {
        id: layoutPage
        DeviceMap {
            ctl: root.ctl
            plugin: root.plugin
            onBack: root.section = ""
        }
    }
    Component {
        id: connectionPage
        ConnectionSetup {
            onOpenSettings: root.section = "settings"
            ctl: root.ctl
            plugin: root.plugin
        }
    }

    Component {
        id: scenesPage
        ScenePanel {
            plugin: root.plugin
            ctl: root.ctl
            onBack: root.section = ""
            onApplied: { root.managing = false; root.section = ""; }
        }
    }
    Component {
        id: presetsPage
        PresetPanel {
            onOpenScenes: root.section = "scenes"
            ctl: root.ctl
            plugin: root.plugin
            onBack: root.managing = false
        }
    }

    Component {
        id: panel
        ColumnLayout {
            id: body
            readonly property var m: root.ctl
            readonly property var theme: root.plugin.theme
            readonly property bool ready: m.allowed && m.scopeValid   // not "busy": avoids flicker
            readonly property color chosen: m.role ? theme[m.role] : (m.custom || theme.mauve)
            readonly property bool problem: !m.allowed || ["invalid", "reconnecting", "stale", "badResponse", "helperMissing", "blocked", "dependency", "python", "offline", "empty", "missing",
                "ambiguous", "missingProfile", "partial", "failed", "unsupported"].includes(m.status)
            spacing: root.plugin.s(10)

            property bool mixing: false
            property bool hsv: false
            readonly property string activeMode: m.streamConfig ? root.tr(m.modeId) :
                (m.device && m.device.active ? m.device.active : "")
            function pickCustom(value) {
                field.text = value.toUpperCase();
                channels = [1,3,5].map(i => parseInt(value.slice(i,i+2),16));
                m.useCustom(value);
            }
            property string previous: ""
            property var channels: [0, 0, 0]
            function mix() {
                const value = "#" + channels.map(n => ("0" + n.toString(16)).slice(-2)).join("").toUpperCase();
                field.text = value;
                m.useCustom(value);
            }
            function showHex() { if (field) field.text = "#" + m.hex(chosen, 100).toUpperCase(); }
            onChosenChanged: showHex()

            // Header: the orb previews the colour your mouse is getting
            RowLayout {
                Layout.preferredHeight: root.plugin.s(48)
                Layout.maximumHeight: root.plugin.s(48)
                spacing: root.plugin.s(8)
                Rectangle {
                    visible: !body.m.threeLights
                    Layout.preferredWidth: root.plugin.s(48)
                    Layout.minimumHeight: root.plugin.s(48)
                    Layout.maximumWidth: root.plugin.s(48)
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
                        text: body.m.grouped || body.m.target === "all" ? "󰽙" :
                            ({"keyboard":"󰌌","ram":"󰍛","board":"󰚗","fan":"󰈐","gpu":"󰢮",
                              "strip":"󱁑","headset":"󰋋","mousepad":"󰹟","mouse":"󰍽"})[body.m.device && body.m.device.kind] || "󰌶"
                        font.pixelSize: root.plugin.s(22)
                        color: parent.color.hslLightness > 0.45 ? "black" : "white"
                    }
                }
                MousePreview {
                    visible: body.m.threeLights
                    ctl: body.m
                    theme: body.theme
                    unit: root.plugin.s(48) / 48
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: root.plugin.s(2)
                    PluginText { text: "OpenRGB"; font.bold: true; font.pixelSize: root.plugin.s(17) }
                    PluginText {
                        Layout.fillWidth: true
                        text: body.problem ? root.tr(body.m.allowed ? body.m.status : "blocked") + (body.m.status === "partial" ? body.m.detail : "")
                            : body.m.rampMode ? root.tr(body.m.modeId) + " · " + body.m.ramp.length + " " + root.tr("colourStops")
                            : body.activeMode ? body.activeMode + (body.m.follow ? " · " + root.tr("following") :
                                body.m.automatic ? " · " + root.tr("automatic") : " · " + root.tr(body.m.role || "custom"))
                            : body.m.automatic ? root.tr("automatic")
                            : body.m.follow ? root.tr("following")
                            : body.m.grouped ? body.m.members.length + " " + root.tr("members")
                            : body.m.target === "all" ? root.tr("oneDevice")
                            : root.tr(body.m.role || "custom")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        color: body.problem ? body.theme.red : body.theme.subtext1
                        font.pixelSize: root.plugin.s(11)
                    }
                }
                PluginIconButton {
                    objectName: "openPresets"
                    icon: "󰆓"
                    Accessible.name: root.tr("looks")
                    onClicked: root.managing = true
                }
                PluginIconButton {
                    objectName: "refreshDevices"
                    icon: "󰑐"
                    Accessible.name: root.tr("refresh")
                    onClicked: body.m.refresh(true)
                }
                PluginIconButton {
                    objectName: "openSettings"
                    icon: "󰒓"
                    Accessible.name: root.tr("settings")
                    onClicked: root.section = "settings"
                }
            }

            RowLayout {
                spacing: root.plugin.s(8)
                PluginDropdown {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    objectName: "targets"
                    enabled: body.m.allowed && body.m.devices.length > 0
                    readonly property var choices: body.m.orderedDevices.concat(body.m.groups)
                    options: enabled ? [root.tr("all")].concat(choices.map(d =>
                        (d.id.startsWith("group:") ? "◆ " : "") + root.clean(body.m.library.label(d)))) : []
                    placeholderText: root.tr("target")
                    Binding on currentIndex {
                        value: !body.m.validTarget ? -1 : body.m.target === "all" ? 0 :
                            1 + body.m.orderedDevices.concat(body.m.groups).findIndex(d => d.id === body.m.target)
                    }
                    onSelected: function(index) {
                        if (index >= 0 && index <= choices.length)
                            body.m.chooseDevice(index === 0 ? "all" : choices[index - 1].id);
                    }
                }
                PluginIconButton {
                    objectName: "openGroups"
                    icon: "󰽙"
                    Accessible.name: root.tr("groups")
                    onClicked: root.section = "groups"
                }
            }

            RowLayout {
                spacing: root.plugin.s(8)
                PluginDropdown {
                    objectName: "modePicker"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: root.plugin.s(158)
                    enabled: body.m.allowed && body.m.options.length > 0
                    options: [root.tr("solid")].concat(body.m.options.map(m =>
                        m.software ? root.tr(m.id + "Short", root.tr(m.id === "palette" ? "spread" : m.id)) : root.clean(m.name)))
                    placeholderText: root.tr("mode")
                    Binding on currentIndex {
                        value: !body.m.modeId ? 0 : !body.m.mode ? -1 :
                            1 + body.m.options.findIndex(m => m.id === body.m.modeId)
                    }
                    onSelected: function(i) {
                        if (i >= 0 && i <= body.m.options.length)
                            body.m.selectMode(i ? body.m.options[i - 1].id : "", body.chosen);
                    }
                }
                PluginDropdown {
                    objectName: "zonePicker"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: root.plugin.s(158)
                    enabled: body.m.allowed && body.m.menuZones.length > 0
                    options: [root.tr("whole")].concat(body.m.menuZones.map(z => root.clean(z.name).replace(/^\d+ · Mouse /, "")))
                    placeholderText: root.tr("zone")
                    Binding on currentIndex {
                        value: !body.m.zoneId ? 0 : !body.m.zone ? -1 :
                            1 + body.m.menuZones.findIndex(z => z.id === body.m.zoneId)
                    }
                    onSelected: function(i) {
                        if (i >= 0 && i <= body.m.menuZones.length)
                            body.m.selectZone(i ? body.m.menuZones[i - 1].id : "");
                    }
                }
                PluginButton {
                    objectName: "openMap"
                    visible: !!body.m.device
                    text: root.tr("map")
                    onClicked: root.section = "layout"
                }
            }

            PluginCard {
                Layout.fillWidth: true
                Layout.preferredHeight: root.plugin.s(180)
                opacity: body.ready ? 1 : 0.45
                enabled: body.ready
                ColumnLayout {
                    id: colours
                    visible: !body.mixing
                    anchors.fill: parent
                    anchors.margins: root.plugin.s(14)
                    spacing: root.plugin.s(body.m.modeId === "fade" ? 5 : body.m.dynamicMode ? 7 : 10)

                    // Theme swatches: one tap applies, no Apply button
                    RowLayout {
                        spacing: 0
                        Repeater {
                            model: body.m.roles
                            delegate: Item {
                                id: swatch
                                objectName: "swatch-" + modelData
                                required property string modelData
                                readonly property bool picked: (body.m.rampMode ? body.m.ramp[0] : body.m.role) === modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: root.plugin.s(28)
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: root.tr(modelData)
                                function pick() {
                                    body.m.pickRole(modelData);
                                    body.showHex();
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
                        Item {
                            id: wheel
                            objectName: "customPicker"
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.plugin.s(28)
                            activeFocusOnTab: true
                            Accessible.role: Accessible.Button
                            Accessible.name: root.tr("mix")
                            function openMixer() {
                                body.channels = [body.chosen.r, body.chosen.g, body.chosen.b].map(c => Math.round(c * 255));
                                body.previous = body.m.lastCustom;
                                body.mixing = true;
                                body.hsv = body.m.preferHsv;
                            }
                            Keys.onSpacePressed: openMixer()
                            Accessible.onPressAction: openMixer()
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: wheel.openMixer() }
                            Canvas {
                                anchors.centerIn: parent
                                width: root.plugin.s(24)
                                height: width
                                onPaint: {
                                    const ctx = getContext("2d");
                                    const r = width / 2;
                                    for (let i = 0; i < 48; ++i) {
                                        ctx.beginPath();
                                        ctx.moveTo(r, r);
                                        ctx.arc(r, r, r, i * Math.PI / 24, (i + 1.4) * Math.PI / 24);
                                        ctx.fillStyle = Qt.hsva(i / 48, 0.72, 1, 1);
                                        ctx.fill();
                                    }
                                }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: root.plugin.s(14)
                                height: width
                                radius: width / 2
                                color: body.m.role ? body.theme.surface0 : body.chosen
                                border.width: wheel.activeFocus ? root.plugin.s(2) : 0
                                border.color: body.theme.text
                            }
                        }
                    }

                    RowLayout {
                        PluginText { Layout.fillWidth: true; text: root.tr("brightness", "Brightness") }
                        PluginText {
                            text: body.m.rules.reason ? root.tr(body.m.rules.reason) + " · " + body.m.effectiveLevel + "%"
                                : body.m.intensity + "%"
                            color: body.m.rules.reason ? body.theme.mauve : body.theme.subtext0
                        }
                    }
                    PluginSlider {
                        id: level
                        objectName: "brightness"
                        Accessible.name: root.tr("brightness")
                        Layout.fillWidth: true
                        from: 0; to: 100; stepSize: 1; defaultValue: 100
                        value: body.m.intensity
                        enabled: !body.m.automatic
                        accentColor: body.chosen
                        onMoved: function(val) {
                            body.m.intensity = Math.round(val);
                            if (!level.isDragging) body.m.commit(body.chosen);
                        }
                        onDragFinished: body.m.commit(body.chosen)
                    }
                    GridLayout {
                        visible: body.m.dynamicMode
                        columns: body.m.rampMode ? 3 : 2
                        rowSpacing: root.plugin.s(6)
                        columnSpacing: root.plugin.s(8)
                        PluginText {
                            Layout.fillWidth: !body.m.rampMode
                            text: root.tr("speed")
                        }
                        PluginText {
                            Layout.row: 0
                            Layout.column: body.m.rampMode ? 2 : 1
                            color: body.theme.subtext0
                            text: Math.round(speed.value) + "%"
                        }
                        PluginSlider {
                            id: speed
                            objectName: "speedSlider"
                            Accessible.name: root.tr("speed")
                            accentColor: body.theme.mauve
                            Layout.row: body.m.rampMode ? 0 : 1
                            Layout.column: body.m.rampMode ? 1 : 0
                            Layout.columnSpan: body.m.rampMode ? 1 : 2
                            Layout.fillWidth: true
                            from: 1
                            to: 100
                            stepSize: 1
                            Binding on value { value: body.m.speed }
                            onMoved: function(v) { if (!isDragging) body.m.setSpeed(v); }
                            onDragFinished: body.m.setSpeed(value)
                        }
                    }
                    RowLayout {
                        visible: body.m.rampMode
                        GradientBand {
                            Layout.fillWidth: true
                            Layout.preferredHeight: root.plugin.s(16)
                            ctl: body.m
                            stops: body.m.ramp
                        }
                        PluginButton {
                            objectName: "editGradient"
                            text: root.tr("editColours")
                            onClicked: root.section = "gradient"
                        }
                    }
                    RowLayout {
                        visible: !body.m.dynamicMode && !body.m.rampMode
                        PluginInput {
                        id: field
                        objectName: "hexField"
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        placeholderText: "#RRGGBB"
                        Component.onCompleted: text = "#" + body.m.hex(body.chosen, 100).toUpperCase()
                        onTextEdited: function(value) {
                            const raw = value.trim().replace(/^#/, "");
                            if (!/^[0-9a-fA-F]{6}$/.test(raw)) return;   // wait for a full code
                            body.m.useCustom("#" + raw);
                        }
                        }
                        PluginIconButton {
                            objectName: "random"
                            accentColor: body.theme.surface1
                            icon: "󰒟"
                            Accessible.name: root.tr("random")
                            onClicked: body.m.randomColour()
                        }
                    }
                }
                ColumnLayout {
                    visible: body.mixing
                    anchors.fill: parent
                    anchors.margins: root.plugin.s(14)
                    spacing: root.plugin.s(6)
                    Repeater {
                        model: body.hsv ? [] : ["red", "green", "blue"]
                        delegate: RowLayout {
                            id: channel
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            PluginText { text: ["R", "G", "B"][channel.index] }
                            PluginSlider {
                                id: adjust
                                objectName: "rgb-" + channel.modelData
                                Accessible.name: root.tr(channel.modelData)
                                Layout.fillWidth: true
                                from: 0
                                to: 255
                                stepSize: 1
                                accentColor: body.theme[channel.modelData]
                                Binding on value { value: body.channels[channel.index] }
                                onMoved: function(v) {
                                    const next = body.channels.slice();
                                    next[channel.index] = Math.round(v);
                                    body.channels = next;
                                    if (!adjust.isDragging) body.mix();
                                }
                                onDragFinished: body.mix()
                            }
                            PluginText {
                                Layout.preferredWidth: root.plugin.s(30)
                                horizontalAlignment: Text.AlignRight
                                text: body.channels[channel.index]
                            }
                        }
                    }
                    HsvPad {
                        id: pad
                        visible: body.hsv
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        plugin: root.plugin
                        initial: body.chosen
                        onPicked: function(value) { body.pickCustom("#" + body.m.hex(value,100)); }
                    }
                    RowLayout {
                        PluginButton {
                            objectName: "toggleHsv"
                            text: body.hsv ? "RGB" : "HSV"
                            onClicked: body.hsv = !body.hsv
                        }
                        PluginButton {
                            objectName: "lastColour"
                            Layout.fillWidth: true
                            enabled: !!body.previous
                            opacity: enabled ? 1 : 0.5
                            text: root.tr("last")
                            onClicked: {
                                const c = body.previous;
                                body.channels = [1,3,5].map(i => parseInt(c.slice(i,i+2),16));
                                body.mix();
                                if (body.hsv) pad.reset();
                            }
                        }
                        PluginButton {
                            objectName: "doneMixing"
                            Layout.fillWidth: true
                            text: root.tr("done")
                            onClicked: { body.hsv = false; body.mixing = false; }
                        }
                    }
                }
            }

            RowLayout {
                PluginText { Layout.fillWidth: true; text: root.tr("follow_theme", "Follow shell theme") }
                PluginButton {
                    objectName: "openRules"
                    text: root.tr("rules")
                    onClicked: root.section = "rules"
                }
                PluginSwitch {
                    objectName: "followSwitch"
                    Accessible.name: root.tr("follow_theme")
                    enabled: (body.ready && body.m.canFollow) || !!body.m.follow
                    Binding on checked { value: !!body.m.follow }
                    onToggled: function(on) { body.m.setFollow(on); }
                }
            }

            RowLayout {
                Layout.preferredHeight: root.plugin.s(32)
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
