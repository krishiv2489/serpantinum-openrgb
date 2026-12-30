import QtQuick
import Quickshell.Io
import qs.sdk

PluginMain {
    id: root

    readonly property bool allowed: !!plugin && plugin.permissions.has("exec")
    readonly property var roles: ["mauve", "pink", "red", "peach", "yellow", "green", "teal", "sapphire", "blue"]
    property var devices: []
    property var profiles: []
    readonly property alias library: storage
    LightingStore { id: storage; plugin: root.plugin }
    readonly property var orderedDevices: devices.slice().sort((a,b) =>
        Number(storage.favourite(b.id)) - Number(storage.favourite(a.id)))
    readonly property var sceneRecords: devices.filter(d => uniqueDevice(d.id) &&
        storage.validRecord(d.record) && (!groupMouse || !d.mouse || d.id === groupMouse)).map(d => d.record)
    function loadScene(records) {
        if (!allowed || busy || !storage.validScene(records)) return false;
        if (!records.every(row => uniqueDevice(row.id))) {
            status = "missing";
            return false;
        }
        stop();
        haltStream();
        modeId = zoneId = "";
        request(["scene", JSON.stringify(records)]);
        return true;
    }
    function renameDevice(text, star) {
        return !!device && storage.rename(device.id, text, star);
    }
    property string target: ""
    property string role: "mauve"
    property int intensity: 100
    property string custom: ""
    property var follow: null
    property string status: "idle"
    property string detail: ""
    property bool busy: false
    // Only the newest intent survives. A request already sent can finish.
    property var wanted: null
    property int generation: 0
    property bool retrySync: false
    property bool scanPending: false
    property bool initialized: false
    property string lastSent: ""
    property string syncProblem: ""
    property string syncDetail: ""
    readonly property alias rules: automation
    LightingRules {
        id: automation
        plugin: root.plugin
        tracking: root.initialized && root.allowed && !!root.follow
    }
    readonly property int effectiveLevel: Math.min(follow ? follow.level : intensity, automation.limit)
    readonly property string themeHex: follow && plugin ? outputHex(plugin.theme[follow.role], follow.level) : ""

    function outputHex(colour, level) {
        const adjusted = automation.nighttime
            ? Qt.rgba(colour.r, colour.g * 0.80, colour.b * 0.55, 1) : colour;
        return hex(adjusted, Math.min(level, automation.limit));
    }
    property var groups: []
    readonly property bool grouped: target.startsWith("group:")
    readonly property var currentGroup: groups.find(g => g.id === target)
    readonly property var members: currentGroup ? currentGroup.id.slice(6).split(",") : []
    readonly property var selectedDevices: grouped ? devices.filter(d => members.includes(d.id)) :
        (device ? [device] : [])
    readonly property bool validTarget: target === "all" ? devices.length > 0 :
        grouped ? members.length >= 2 && members.every(id => uniqueDevice(id)) : uniqueDevice(target)
    readonly property bool groupSpatial: grouped && validTarget && selectedDevices.every(d =>
        d.ledCount > 1 && (d.modes || []).some(m => m.perLed))

    function uniqueDevice(id) {
        return devices.filter(d => d.id === id).length === 1;
    }
    function saveGroup(name, ids, previous) {
        const label = name.trim();
        if (!allowed || !label || label.length > 24 || /[<>\r\n]/.test(label) ||
                ids.length < 2 || ids.length > 16 ||
                !ids.every((id,i) => /^[a-f0-9]{64}$/.test(id) && ids.indexOf(id) === i && uniqueDevice(id)))
            return false;
        const key = "group:" + ids.slice().sort().join(",");
        const kept = groups.filter(g => g.id !== previous);
        if (kept.length >= 12 || kept.some(g => g.id === key || g.name.toLowerCase() === label.toLowerCase()))
            return false;
        if (previous && previous !== key && savedLighting && savedLighting.target === previous)
            plugin.setSetting("lastLighting", null);
        if (previous && previous === target && previous !== key) {
            stop();
            haltStream();
        }
        groups = kept.concat([{id:key, name:label}]);
        plugin.setSetting("groups", groups);
        chooseDevice(key);
        return true;
    }
    function deleteGroup(id) {
        if (!allowed || !groups.some(g => g.id === id)) return;
        if (id === target) {
            haltStream();
            stop();
            modeId = zoneId = "";
            target = "none";
            plugin.setSetting("target", "none");
        }
        if (savedLighting && savedLighting.target === id) plugin.setSetting("lastLighting", null);
        groups = groups.filter(g => g.id !== id);
        plugin.setSetting("groups", groups);
    }
    readonly property bool autoStart: !!plugin && plugin.setting("autoStart", false) === true
    readonly property bool restoreLast: !!plugin && plugin.setting("restoreLast", true) === true
    readonly property bool tint: !!plugin && plugin.setting("tint", true) === true
    readonly property bool preferHsv: !!plugin && plugin.setting("preferHsv", false) === true
    readonly property bool reduceMotion: !!plugin && plugin.setting("reduceMotion", false) === true
    readonly property bool livePreview: !!plugin && plugin.setting("livePreview", true) === true
    readonly property bool previewActive: livePreview && panelOpen && !grouped
    readonly property bool manage: initialized && allowed && autoStart
    property bool localBinary: true
    readonly property bool ownedServer: server.running
    readonly property string setupState: !allowed ? "blocked" :
        server.starting ? "startingServer" : server.issue ||
        (status === "offline" && !localBinary ? "noBinary" :
        ["offline", "dependency", "python", "helperMissing", "empty"].includes(status) ? status :
            (!devices.length && ["failed", "badResponse"].includes(status) ? "serverError" : ""))
    property bool resumePending: false

    readonly property var savedLighting: restoreLast ? plugin.setting("lastLighting", null) : null
    readonly property bool hasHistory: restoreLast && storage.history.length > 0
    readonly property bool watchWake: initialized && allowed && (!!follow || !!savedLighting || hasHistory)
    property bool restoreDevices: false
    property bool sdkAvailable: false
    property var priorDevices: null
    // A blocking SDK read costs no polling or extra lighting writes. Restart
    // the listener only after a successful rescan, never after an exec error.
    Process {
        id: inventoryMonitor
        command: ["python3", "-I", root.plugin ? root.plugin.path + "/bridge.py" : "", "watch"]
        running: root.watchWake && root.sdkAvailable
        stdout: SplitParser {
            onRead: function(line) {
                if (!root.watchWake) return;
                try {
                    const event = JSON.parse(line);
                    if (["changed","disconnected","offline"].includes(event.status))
                        root.devicesChangedOnServer(event.status === "changed");
                } catch (_) {}
            }
        }
    }
    function devicesChangedOnServer(listChanged) {
        if (!watchWake) return;
        priorDevices = listChanged && !wakeDelay.running ? devices.map(d => d.id) : null;
        sdkAvailable = false;
        if (!wakeDelay.running) topologyDelay.restart();
    }
    Timer {
        id: topologyDelay
        interval: 650
        onTriggered: {
            if (!root.watchWake) return;
            if (root.busy || root.wanted) { restart(); return; }
            root.restoreDevices = root.hasHistory;
            if (!root.streamConfig && root.savedLighting && !root.follow &&
                    root.savedLighting.target === root.target) root.resumePending = true;
            root.refresh(!!root.follow);
        }
    }
    function restoreRecords(previous) {
        restoreDevices = false;
        if (!allowed || !hasHistory || wanted) return false;
        const primary = follow || savedLighting;
        const rows = storage.history.filter(row => {
            if (!storage.validRecord(row) || !uniqueDevice(row.id) || (previous && previous.includes(row.id))) return false;
            if (primary && (primary.profile || primary.target === "all")) return false;
            if (primary && primary.target === row.id && !primary.zone && primary.target === target) return false;
            if (primary && primary.target && primary.target.startsWith("group:") &&
                    primary.target.slice(6).split(",").includes(row.id)) return false;
            const connected = devices.find(d => d.id === row.id);
            return connected.layout === row.layout && connected.modes.some(m => m.id === row.mode);
        });
        if (!rows.length) return false;
        request(["recover", JSON.stringify(rows)]);
        return true;
    }
    property int replayGeneration: -1

    // login1 sends true before suspend and false after resume. Wait for USB
    // enumeration, then check the SDK again even if the colour hasn't changed.
    Process {
        id: loginMonitor
        running: root.watchWake
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1",
                  "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: function(line) { root.sleepSignal(line); }
        }
    }
    function sleepSignal(line) {
        if (watchWake && line.includes("org.freedesktop.login1.Manager.PrepareForSleep (false,"))
            wakeDelay.restart();
    }
    // Without gdbus, a long gap in desktop timer ticks is a best-effort hint.
    Timer {
        running: root.watchWake && !loginMonitor.running
        repeat: true
        interval: 4000
        property double previous: 0
        onRunningChanged: previous = Date.now()
        onTriggered: {
            const now = Date.now();
            if (previous && now - previous > interval + 2000) wakeDelay.restart();
            previous = now;
        }
    }
    Timer {
        id: wakeDelay
        interval: 1200
        onTriggered: {
            if (!root.watchWake || root.wanted) return;
            topologyDelay.stop();
            root.priorDevices = null;
            root.restoreDevices = root.hasHistory;
            const saved = root.savedLighting;
            const replay = saved && (!saved.target || saved.target === root.target);
            if (!root.follow && !replay && !root.restoreDevices) return;
            if (root.busy) {
                restart();
                return;
            }
            if (root.follow) {
                automation.hour = new Date().getHours();
                automation.pollLock();
            }
            root.haltStream();
            root.lastSent = root.syncProblem = "";
            root.resumePending = !root.follow && !!replay;
            root.retryConnection();
        }
    }

    ManagedServer {
        id: server
        permitted: root.manage
        script: root.plugin ? root.plugin.path + "/server.py" : ""
        onScan: if (root.manage && (!root.busy || !starting)) root.refresh(!!root.follow)
    }

    function retryConnection() {
        server.reset();
        refresh(true);
    }
    function setAutoStart(enabled) {
        if (allowed) plugin.setSetting("autoStart", enabled);
    }
    onManageChanged: if (manage) startup.restart()
    onRestoreLastChanged: {
        if (!initialized) return;
        if (!restoreLast) {
            resumePending = false;
            restoreDevices = false;
            // Do not mutate the settings object while its binding is evaluating.
            Qt.callLater(() => {
                if (plugin && !restoreLast) {
                    plugin.setSetting("lastLighting", null);
                    plugin.setSetting("deviceLighting", []);
                }
            });
        }
    }
    Timer {
        id: startup
        interval: 100
        onTriggered: {
            if (root.allowed && (root.manage || root.resumePending || root.follow || root.restoreDevices))
                root.refresh(!!root.follow);
        }
    }

    function rememberLighting(off) {
        if (!restoreLast || follow || !scopeValid) return;
        const saved = selection("");
        saved.off = off === true;
        if (target === "all") saved.mouse = groupMouse;
        plugin.setSetting("lastLighting", saved);
    }
    function resumeLighting() {
        if (!resumePending || !allowed || !savedLighting || follow) return;
        const saved = savedLighting;
        resumePending = false;
        if (saved.profile) {
            if (profiles.filter(name => name === saved.profile).length !== 1) {
                status = "missingProfile";
                return;
            }
            loadProfile(saved.profile);
        } else {
            if (saved.target !== target || saved.follow || (target === "all" && saved.mouse !== groupMouse)) return;
            if (!applySelection(saved)) {
                status = "stale";
                return;
            }
        }
        replayGeneration = generation;
    }

    property int speed: 50
    property bool panelOpen: false
    property var presets: []
    property string groupMouse: ""
    property string streamConfig: ""
    property var livePixels: []
    readonly property var mice: devices.filter(d => d.mouse)
    readonly property var ledEntries: zones.filter(z => z.led)
    readonly property bool threeLights: !!device && !!device.mouse && device.ledCount === 3 && ledEntries.length === 3
    readonly property var pixels: streamConfig && livePixels.length ? livePixels :
        (device && device.pixels ? device.pixels : [])
    readonly property var spatialEffects: ["wave", "comet", "ripple", "sparkle"]
    readonly property var animations: ["breathe", "spectrum", "fade"].concat(spatialEffects)
    readonly property bool dynamicMode: animations.includes(modeId)
    readonly property bool rampMode: modeId === "gradient" || modeId === "fade"
    property var stops: []
    readonly property var ramp: stops.length ? stops : defaultStops()
    readonly property bool canFollow: !automatic && (!rampMode || ramp.some(s => roles.includes(s)))
    readonly property bool usePalette: ["palette", "gradient", "wave", "spectrum", "fade"].includes(modeId)
    readonly property bool direct: validTarget && selectedDevices.length > 0 &&
        selectedDevices.every(d => (d.modes || []).some(m => m.perLed && m.name.toLowerCase() === "direct"))
    readonly property var effects: {
        const choices = [];
        if (hasPalette) choices.push("palette", "gradient");
        if (direct) {
            choices.push("breathe");
            if (hasPalette) choices.push("wave");
            choices.push("spectrum", "fade");
            if (hasPalette) choices.push("comet", "ripple", "sparkle");
        }
        return choices.map(id => ({id: id, software: true, colour: true, perLed: true}));
    }

    EffectStream {
        id: stream
        script: root.plugin ? root.plugin.path + "/effects.py" : ""
        payload: root.allowed ? root.streamConfig : ""
        onReport: function(value) {
            if (!root.streamConfig) return;
            if (["dependency", "invalid", "unsupported", "stale", "ambiguous"].includes(value))
                root.haltStream();
            root.status = value;
            if (value === "streaming") root.rememberLighting();
            if (value === "reconnecting" && root.manage && !root.busy) root.refresh(false);
        }
        onPreview: function(colours) {
            if (!root.streamConfig || !root.previewActive) return;
            if (root.zoneId) {
                const i = root.ledEntries.findIndex(z => z.id === root.zoneId);
                const next = (root.device.pixels || []).slice();
                if (i >= 0) next[i] = colours[0];
                else if (root.zone && Array.isArray(root.zone.indices))
                    root.zone.indices.forEach((n,j) => { if (colours[j]) next[n] = colours[j]; });
                root.livePixels = next;
            } else root.livePixels = colours;
        }
    }

    function haltStream() {
        streamConfig = "";
        livePixels = [];
        if (status === "streaming" || status === "reconnecting") status = "idle";
    }

    function tuneStream() {
        if (!streamConfig) return;
        const config = JSON.parse(streamConfig);
        config.preview = previewActive;
        config.speed = speed;
        streamConfig = JSON.stringify(config);
    }

    onPreviewActiveChanged: {
        if (!previewActive) livePixels = [];
        Qt.callLater(tuneStream);
    }
    function setSpeed(value) {
        speed = Math.max(1, Math.min(100, Math.round(value)));
        plugin.setSetting("speed", speed);
        tuneStream();
        if (streamConfig && !follow) rememberLighting();
    }

    function defaultStops() {
        const start = Math.max(0, roles.indexOf(role));
        return [roles[start], roles[(start + 4) % roles.length]];
    }
    function validStops(list) {
        return Array.isArray(list) && list.length >= 2 && list.length <= 5 &&
            list.every(s => typeof s === "string" && (roles.includes(s) || /^#[0-9a-fA-F]{6}$/.test(s)));
    }
    function stopColour(s) {
        if (roles.includes(s)) return plugin.theme[s];
        return Qt.rgba(parseInt(s.slice(1,3),16)/255, parseInt(s.slice(3,5),16)/255,
                       parseInt(s.slice(5,7),16)/255, 1);
    }
    function gradient() {
        return ramp.map(s => outputHex(stopColour(s), intensity)).join("");
    }
    function applyRamp(list) {
        if (!allowed || !scopeValid || !rampMode || !validStops(list)) return false;
        stops = list.slice();
        role = stops.find(s => roles.includes(s)) || "mauve";
        if (!canFollow) stop();
        commit(stopColour(stops[0]));
        return true;
    }
    function pickRole(name) {
        if (automatic) modeId = "";
        if (rampMode && stops.length) stops = [name].concat(stops.slice(1));
        role = name;
        commit(plugin.theme[name]);
    }

    function chooseGroupMouse(id) {
        if (id && !mice.some(d => d.id === id)) return;
        groupMouse = id;
        plugin.setSetting("groupMouse", id);
        if (target === "all") {
            clearIntent();
            if (follow) setFollow(true);
        }
    }

    function randomColour() {
        useCustom("#" + ("000000" + Math.floor(Math.random() * 16777216).toString(16)).slice(-6));
    }

    function selection(label) {
        return {name:label, target:target, zone:zoneId, mode:modeId, role:role,
            custom:custom, level:intensity, speed:speed, follow:!!follow, stops:rampMode ? stops : []};
    }

    function savePreset(name) {
        const label = name.trim().slice(0, 32);
        if (!allowed || !scopeValid || !label || /[<>\r\n]/.test(label)) return false;
        const next = presets.filter(p => p.name !== label);
        if (next.length >= 12) return false;
        presets = next.concat([selection(label)]);
        plugin.setSetting("presets", presets);
        return true;
    }

    function removePreset(index) {
        presets = presets.filter((p, i) => i !== index);
        plugin.setSetting("presets", presets);
    }

    function loadPreset(index) {
        return applySelection(presets[index]);
    }

    function applySelection(p) {
        if (!p || !allowed || !scopeValid || p.target !== target) return false;
        const area = zones.find(z => z.id === p.zone);
        if (p.zone && !area) return false;
        const count = area ? area.count : (device ? device.ledCount : 0);
        const nativeMode = modes.find(m => m.id === p.mode && (!area || m.perLed));
        const spatial = groupSpatial || (count > 1 && modes.some(m => m.perLed));
        if (p.mode && !nativeMode && !(
            (direct && ["breathe","spectrum","fade"].includes(p.mode)) ||
            (spatial && ["gradient","palette"].includes(p.mode)) ||
            (direct && spatial && spatialEffects.includes(p.mode)))) return false;
        if (p.stops && p.stops.length && !validStops(p.stops)) return false;
        if ((!roles.includes(p.role) && !(p.role === "" && /^#[0-9a-fA-F]{6}$/.test(p.custom))) ||
            !Number.isInteger(p.level) || p.level < 0 || p.level > 100 ||
            !Number.isInteger(p.speed) || p.speed < 1 || p.speed > 100) return false;
        haltStream();
        stop();
        zoneId = p.zone;
        modeId = p.mode;
        stops = validStops(p.stops) ? p.stops.slice() : [];
        role = p.role;
        custom = p.custom;
        intensity = p.level;
        setSpeed(p.speed);
        if (p.off === true) off();
        else if (p.follow && role && canFollow) setFollow(true);
        else if (role) commit(plugin.theme[role]);
        else useCustom(custom);
        return true;
    }

    property string modeId: ""
    property string zoneId: ""
    property string lastCustom: ""
    readonly property var device: validTarget && !grouped && target !== "all" ? devices.find(d => d.id === target) : null
    readonly property var modes: device && device.modes ? device.modes : []
    readonly property var zones: {
        if (!device || !device.zones) return [];
        const whole = device.zones.filter(z => !z.led);
        return device.zones.filter(z => z.led || whole.length !== 1 ||
            z.count !== device.ledCount || z.id === zoneId);
    }
    readonly property var menuZones: zones.filter(z => !z.led || ledEntries.length <= 32 || z.id === zoneId)
    readonly property var zone: zones.find(z => z.id === zoneId)
    readonly property bool hasPalette: groupSpatial || modes.some(m => m.perLed) &&
        (zoneId ? !!zone && zone.count > 1 : device.ledCount > 1)
    readonly property var options: effects
        .concat(modes.filter(m => !zoneId || m.perLed))
    readonly property var mode: options.find(m => m.id === modeId)
    readonly property bool scopeValid: validTarget && (!zoneId || !!zone) && (!modeId || !!mode)
    readonly property bool automatic: !!mode && !mode.colour
    readonly property string paletteHex: follow && usePalette && plugin
        ? (rampMode ? gradient() : palette(follow.role, follow.level)) : ""
    onPaletteHexChanged: if (follow && initialized) {
        wanted = null;
        lastSent = "";
        debounce.restart();
    }

    function palette(first, level) {
        const start = Math.max(0, roles.indexOf(first));
        return roles.slice(start).concat(roles.slice(0, start))
            .map(r => outputHex(plugin.theme[r], level)).join("");
    }

    function command(value) {
        const args = ["paint", target, value];
        if (target === "all" && groupMouse) return args.concat([groupMouse]);
        if (dynamicMode) {
            const colours = modeId === "fade" ? gradient() :
                usePalette ? palette(role, intensity) : value;
            return ["effect", target, JSON.stringify({target:target, zone:zoneId,
                colours:colours, kind:modeId, speed:speed, preview:previewActive})];
        }
        if (modeId === "gradient") return args.concat(["gradient", zoneId, gradient()]);
        if (!modeId && !zoneId) return args;
        const spread = modeId === "palette";
        return args.concat([spread ? "" : modeId, zoneId,
            spread ? palette(role, intensity) : ""]);
    }

    function selectMode(id, colour) {
        if (!validTarget || (id && !options.some(m => m.id === id))) return;
        clearIntent();
        if (!animations.includes(id)) haltStream();
        if (!rampMode || !["gradient","fade"].includes(id)) stops = [];
        modeId = id;
        if (usePalette && !role) {
            role = "mauve";
            colour = plugin.theme[role];
        }
        if (automatic) stop();
        commit(colour);
    }

    function selectZone(id) {
        if (!validTarget || (id && !zones.some(z => z.id === id))) return;
        clearIntent();
        haltStream();
        zoneId = id;
        if (!mode || (dynamicMode && !follow)) modeId = "";
        status = "ready";
        if (follow) setFollow(true);
    }

    function useCustom(value) {
        if (!scopeValid || !/^#[0-9a-fA-F]{6}$/.test(value)) return;
        if (automatic || usePalette) {
            haltStream();
            modeId = "";
        }
        custom = value.toUpperCase();
        role = "";
        if (lastCustom !== custom) {
            lastCustom = custom;
            plugin.setSetting("lastCustom", lastCustom);
        }
        const c = Qt.rgba(parseInt(value.slice(1,3),16)/255, parseInt(value.slice(3,5),16)/255,
                          parseInt(value.slice(5,7),16)/255, 1);
        commit(c);
    }

    function hex(c, percent) {
        return [c.r, c.g, c.b].map(v => ("0" + Math.round(v * 255 * percent / 100).toString(16)).slice(-2)).join("");
    }

    function restore() {
        if (!plugin || initialized) return;
        const previous = plugin.setting("lastCustom", "");
        if (/^#[0-9a-fA-F]{6}$/.test(previous)) lastCustom = previous;
        const saved = plugin.setting("follow", null);
        speed = Math.min(100, Math.max(1, Number(plugin.setting("speed", 50)) || 50));
        groupMouse = plugin.setting("groupMouse", "");
        const savedGroups = plugin.setting("groups", []);
        if (Array.isArray(savedGroups))
            groups = savedGroups.filter(g => g && typeof g.name === "string" &&
                /^group:[0-9a-f]{64}(,[0-9a-f]{64}){1,15}$/.test(g.id)).slice(0,12);
        const savedPresets = plugin.setting("presets", []);
        if (Array.isArray(savedPresets)) presets = savedPresets.filter(p => p && typeof p.name === "string").slice(0,12);
        target = plugin.setting("target", "all") || "all";
        if (saved && roles.includes(saved.role) && typeof saved.target === "string"
            && saved.target && Number.isInteger(saved.level) && saved.level >= 0 && saved.level <= 100) {
            target = saved.target;
            role = saved.role;
            intensity = saved.level;
            modeId = saved.mode || "";
            zoneId = saved.zone || "";
            if (rampMode && validStops(saved.stops)) stops = saved.stops.slice();
            if (canFollow) follow = saved;
        }
        restoreDevices = hasHistory;
        resumePending = !follow && !!savedLighting;
        if (resumePending && typeof savedLighting.target === "string") target = savedLighting.target;
        initialized = true;
        if (resumePending || follow || restoreDevices) startup.restart();
    }

    Component.onCompleted: restore()
    onLoaded: restore()
    onPluginChanged: restore()
    onThemeHexChanged: {
        if (follow && initialized) {
            ++generation;
            wanted = null;
            lastSent = "";
            debounce.restart();
        }
    }
    onAllowedChanged: {
        if (!allowed) {
            haltStream();
            clearIntent();
            scanPending = false;
            lastSent = "";
            sdkAvailable = false;
            devices = [];
            profiles = [];
        } else if (initialized) {
            restoreDevices = hasHistory;
            resumePending = !follow && !!savedLighting;
            if (resumePending || follow || restoreDevices) startup.restart();
        }
    }

    Timer {
        id: debounce
        interval: 550
        onTriggered: root.sync()
    }

    Timer {
        id: send
        interval: 150
        onTriggered: root.flush()
    }

    function clearIntent() {
        priorDevices = null;
        wakeDelay.stop();
        if (topologyDelay.running) {
            topologyDelay.stop();
            scanPending = true;
            Qt.callLater(nextRequest);
        }
        restoreDevices = false;
        resumePending = false;
        ++generation;
        send.stop();
        debounce.stop();
        wanted = null;
        retrySync = false;
    }

    function sync() {
        if (grouped && !currentGroup) return;
        if (!follow || !allowed || !scopeValid || !themeHex || lastSent === themeHex) return;
        wanted = command(themeHex);
        flush();
    }

    function flush() {
        if (busy || !allowed || !wanted || send.running) return;
        const args = wanted;
        wanted = null;
        if (args[0] === "paint" && (args[1] !== target || !scopeValid)) return;
        if (args[0] === "effect") {
            if (args[1] !== target || target === "all" || !dynamicMode) return;
            const updating = !!streamConfig;
            streamConfig = args[2];
            if (updating && !follow) rememberLighting();
            tuneStream();
            return;
        }
        haltStream();
        if (args[0] === "profile" && !profiles.includes(args[1])) {
            status = "missingProfile";
            return;
        }
        request(args);
    }

    function stop() {
        clearIntent();
        lastSent = syncProblem = "";
        if (follow) {
            follow = null;
            plugin.setSetting("follow", false);
            status = "idle";
        }
    }

    function queue(value) {
        if (!allowed || !scopeValid) return;
        stop();
        wanted = command(value);
        send.restart();
    }

    function off() {
        if (!allowed || !scopeValid) return;
        haltStream();
        modeId = "";
        queue("000000");
        if (wanted) wanted.off = true;
    }

    function commit(colour) {
        if (!allowed || !scopeValid) return;
        if (follow && role) setFollow(true);
        else queue(hex(colour, intensity));
    }

    function setFollow(on) {
        if (!on) {
            const wasFollowing = !!follow;
            stop();
            if (wasFollowing && allowed && scopeValid && role) {
                wanted = command(hex(plugin.theme[role], intensity));
                send.restart();
            }
            return;
        }
        if (!allowed || !scopeValid) return;
        clearIntent();
        if (!canFollow) return;
        if (!role) role = "mauve";
        if (restoreLast) plugin.setSetting("lastLighting", null);
        follow = {target: target, role: role, level: intensity, mode: modeId, zone: zoneId, stops:rampMode ? stops : []};
        plugin.setSetting("follow", follow);
        syncProblem = lastSent = "";
        debounce.restart();
    }

    function loadProfile(name) {
        if (!allowed || !profiles.includes(name)) return;
        stop();
        haltStream();
        modeId = zoneId = "";
        wanted = ["profile", name];
        flush();
    }

    function chooseDevice(id) {
        if (!allowed || !devices.length) return;
        const group = groups.find(g => g.id === id);
        if (group && !id.slice(6).split(",").every(uid => uniqueDevice(uid))) {
            status = "missing";
            return;
        }
        if (id !== "all" && !group && !uniqueDevice(id)) {
            status = devices.some(d => d.id === id) ? "ambiguous" : "missing";
            return;
        }
        if (id === target) return;
        clearIntent();
        haltStream();
        modeId = zoneId = "";
        target = id;
        plugin.setSetting("target", id);
        status = "ready";
        detail = "";
        if (follow) setFollow(true);
    }

    function refresh(retry) {
        // A user action, wake or hardware notification takes priority over a
        // delayed scan. Keep the pending theme sync if this scan recovers.
        const recovering = reconnect.running;
        reconnect.reset();
        requestScan(retry || recovering);
    }

    function requestScan(retry) {
        if (!allowed) return;
        if (retry && follow) retrySync = true;
        if (busy) scanPending = true;
        else request(["scan"]);
    }

    function request(args) {
        if (busy || !allowed) return;
        const ticket = generation;
        const scan = args[0] === "scan";
        busy = true;
        const recovery = args[0] === "recover";
        const commandArgs = recovery ? ["scene", args[1]] : args;
        const argv = ["python3", "-I", plugin.path + "/bridge.py"].concat(commandArgs);
        const launched = plugin.exec(argv, (code, out, err) => {
            let result = {status: code === -1 ? "python" : "failed"};
            if (code === 0) {
                try {
                    const data = JSON.parse(out.trim());
                    if (data && typeof data.status === "string") result = data;
                    else result.status = "badResponse";
                } catch (_) { result.status = "badResponse"; }
            } else if (code === 2 && String(err).includes("bridge.py")) {
                result.status = "helperMissing";
            }
            busy = false;
            if (!allowed) return;
            if (!scan && ticket !== generation) {
                nextRequest();
                return;
            }
            status = result.status;
            if (status === "offline") {
                sdkAvailable = false;
                priorDevices = null;
                localBinary = result.localBinary !== false;
                if (localBinary) server.offline();
            }
            if (scan && status === "ready") {
                sdkAvailable = true;
                server.connected();
            }
            if (!scan && ticket === replayGeneration) {
                replayGeneration = -1;
                if (["offline", "missing", "failed"].includes(status) && savedLighting) resumePending = true;
            }
            if (args[0] === "paint" && ["sent","native"].includes(status)) {
                rememberLighting(args.off);
                if (restoreLast && !follow) {
                    if (args[1] === "all") plugin.setSetting("deviceLighting", []);
                    else storage.remember(result.record ? [result.record] : [], grouped ? members : [args[1]]);
                }
            }
            if (args[0] === "profile" && status === "profileSent" && restoreLast) {
                plugin.setSetting("lastLighting", {profile:args[1]});
                plugin.setSetting("deviceLighting", []);
            }
            if (args[0] === "scene" && status === "sent") {
                if (restoreLast) {
                    storage.remember(JSON.parse(args[1]), []);
                    plugin.setSetting("lastLighting", null);
                }
                scanPending = true;
            }
            if (recovery) {
                if (status === "sent") scanPending = true;
                else if (["offline","missing","failed"].includes(status)) restoreDevices = hasHistory;
                else if (resumePending || follow) scanPending = true;
            }
            detail = status === "partial" ? " (" + result.sent + "/" + result.total + ")" : "";
            if (args[0] === "scan") {
                const found = Array.isArray(result.devices) ? result.devices : [];
                const saved = Array.isArray(result.profiles) ? result.profiles : [];
                if (JSON.stringify(found) !== JSON.stringify(devices)) devices = found;
                if (JSON.stringify(saved) !== JSON.stringify(profiles)) profiles = saved;
                if (streamConfig && !scopeValid && status === "ready") {
                    haltStream();
                    if (!follow && savedLighting) resumePending = true;
                }
                if (status === "ready" && !devices.length) status = "empty";
                const globalReplay = resumePending && savedLighting && savedLighting.profile;
                if (!globalReplay && status === "ready" && validTarget && !scopeValid) status = "stale";
                if (!globalReplay && status === "ready" && target && !validTarget)
                    status = devices.some(d => d.id === target) ? "ambiguous" : "missing";
            }
            if (scan && result.status === "ready" && !scanPending && !topologyDelay.running) {
                const previous = priorDevices;
                priorDevices = null;
                // A change to another USB device must not overwrite the active
                // controller. A full server restart and wake have no prior list.
                if (previous && validTarget && target !== "all" &&
                        (grouped ? members.every(id => previous.includes(id)) : previous.includes(target))) {
                    resumePending = false;
                    retrySync = false;
                }
                if (devices.length && restoreDevices && restoreRecords(previous)) return;
            }
            if (scan && status === "ready" && resumePending && !scanPending) resumeLighting();
            if (args[0] === "paint" && args[1] !== "all" && !grouped && result.active && args[1] === target) {
                devices = devices.map(d => d.id === target ?
                    Object.assign({}, d, {active:result.active, pixels:result.pixels, record:result.record}) : d);
            }
            if (args[0] === "profile" && status === "profileSent") scanPending = true;
            if (args[0] === "paint" && follow) {
                syncProblem = status === "sent" ? "" : status;
                syncDetail = detail;
                lastSent = status === "sent" ? args[2] : "";
            }
            if (args[0] === "scan" && status === "ready" && follow && syncProblem) {
                status = syncProblem;
                detail = syncDetail;
            }
            if (scan && retrySync && !scanPending) {
                retrySync = false;
                if (scopeValid && follow) {
                    lastSent = "";
                    debounce.restart();
                }
            }
            nextRequest();
        });
        if (!launched) {
            busy = false;
            status = "blocked";
        }
    }

    readonly property bool canReconnect: allowed && !streamConfig && !server.starting && !server.issue &&
        (panelOpen || !!follow || resumePending || restoreDevices)
    onCanReconnectChanged: if (!canReconnect) reconnect.reset()

    Timer {
        id: reconnect
        objectName: "sdkReconnect"
        readonly property int initialDelay: 4000
        interval: initialDelay
        function reset() {
            stop();
            interval = initialDelay;
        }
        onTriggered: {
            if (!root.canReconnect || root.busy || root.wanted) return;
            // Only an elapsed background retry advances the backoff.
            if (!root.panelOpen) interval = Math.min(30000, interval * 2);
            root.requestScan(!!root.follow);
        }
    }
    function nextRequest() {
        if (canReconnect && ["offline","empty","missing","failed"].includes(status))
            reconnect.restart();
        else reconnect.reset();
        if (wanted && !send.running) flush();
        if (scanPending && !busy) {
            scanPending = false;
            refresh(false);
        }
    }
}
