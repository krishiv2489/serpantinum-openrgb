import QtQuick
import qs.sdk

PluginMain {
    id: root

    readonly property bool allowed: !!plugin && plugin.permissions.has("exec")
    readonly property var roles: ["mauve", "pink", "red", "peach", "yellow", "green", "teal", "sapphire", "blue"]
    property var devices: []
    property var profiles: []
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
    readonly property string themeHex: follow && plugin ? hex(plugin.theme[follow.role], follow.level) : ""
    readonly property bool validTarget: target === "all" ? devices.length > 0 :
        devices.filter(d => d.id === target).length === 1

    property string modeId: ""
    property string zoneId: ""
    property string lastCustom: ""
    readonly property var device: validTarget && target !== "all" ? devices.find(d => d.id === target) : null
    readonly property var modes: device && device.modes ? device.modes : []
    readonly property var zones: device && device.zones ? device.zones : []
    readonly property var zone: zones.find(z => z.id === zoneId)
    readonly property bool hasPalette: modes.some(m => m.perLed) &&
        (zoneId ? !!zone && zone.count > 1 : device.ledCount > 1)
    readonly property var options: (hasPalette ? [{id:"palette", colour:true, perLed:true}] : [])
        .concat(modes.filter(m => !zoneId || m.perLed))
    readonly property var mode: options.find(m => m.id === modeId)
    readonly property bool scopeValid: validTarget && (!zoneId || !!zone) && (!modeId || !!mode)
    readonly property bool automatic: !!mode && !mode.colour
    readonly property string paletteHex: follow && follow.mode === "palette" && plugin
        ? palette(follow.role, follow.level) : ""
    onPaletteHexChanged: if (follow && initialized) {
        wanted = null;
        lastSent = "";
        debounce.restart();
    }

    function palette(first, level) {
        const start = Math.max(0, roles.indexOf(first));
        return roles.slice(start).concat(roles.slice(0, start))
            .map(r => hex(plugin.theme[r], level)).join("");
    }

    function command(value) {
        const args = ["paint", target, value];
        if (!modeId && !zoneId) return args;
        const spread = modeId === "palette";
        return args.concat([spread ? "" : modeId, zoneId,
            spread ? palette(role, intensity) : ""]);
    }

    function selectMode(id, colour) {
        if (!validTarget || (id && !options.some(m => m.id === id))) return;
        clearIntent();
        modeId = id;
        if (id === "palette" && !role) {
            role = "mauve";
            colour = plugin.theme[role];
        }
        if (automatic) stop();
        commit(colour);
    }

    function selectZone(id) {
        if (!validTarget || (id && !zones.some(z => z.id === id))) return;
        clearIntent();
        zoneId = id;
        if (!mode) modeId = "";
        status = "ready";
        if (follow) setFollow(true);
    }

    function useCustom(value) {
        if (!scopeValid || !/^#[0-9a-fA-F]{6}$/.test(value)) return;
        if (automatic || modeId === "palette") modeId = "";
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
        target = plugin.setting("target", "all") || "all";
        if (saved && roles.includes(saved.role) && typeof saved.target === "string"
            && saved.target && Number.isInteger(saved.level) && saved.level >= 0 && saved.level <= 100) {
            target = saved.target;
            role = saved.role;
            intensity = saved.level;
            modeId = saved.mode || "";
            zoneId = saved.zone || "";
            follow = saved;
        }
        initialized = true;
        if (follow) debounce.restart();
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
            debounce.stop();
            clearIntent();
            scanPending = false;
            lastSent = "";
            devices = [];
            profiles = [];
        } else if (initialized && follow) debounce.restart();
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
        ++generation;
        send.stop();
        debounce.stop();
        wanted = null;
        retrySync = false;
    }

    function sync() {
        if (!follow || !allowed || !themeHex || lastSent === themeHex) return;
        wanted = command(themeHex);
        flush();
    }

    function flush() {
        if (busy || !allowed || !wanted || send.running) return;
        const args = wanted;
        wanted = null;
        if (args[0] === "paint" && (args[1] !== target || (!follow && !validTarget))) return;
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
        if (!scopeValid) return;
        modeId = "";
        queue("000000");
    }

    function commit(colour) {
        if (!allowed || !scopeValid) return;
        if (follow && role) setFollow(true);
        else queue(hex(colour, intensity));
    }

    function setFollow(on) {
        if (!on) { stop(); return; }
        if (!allowed || !scopeValid) return;
        clearIntent();
        if (automatic) return;
        if (!role) role = "mauve";
        follow = {target: target, role: role, level: intensity, mode: modeId, zone: zoneId};
        plugin.setSetting("follow", follow);
        syncProblem = lastSent = "";
        debounce.restart();
    }

    function loadProfile(name) {
        if (!allowed || !profiles.includes(name)) return;
        stop();
        modeId = zoneId = "";
        wanted = ["profile", name];
        flush();
    }

    function chooseDevice(id) {
        if (!allowed || !devices.length) return;
        if (id !== "all" && devices.filter(d => d.id === id).length !== 1) {
            status = devices.some(d => d.id === id) ? "ambiguous" : "missing";
            return;
        }
        if (id === target) return;
        clearIntent();
        modeId = zoneId = "";
        target = id;
        plugin.setSetting("target", id);
        status = "ready";
        detail = "";
        if (follow) setFollow(true);
    }

    function refresh(retry) {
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
        const argv = ["python3", "-I", plugin.path + "/bridge.py"].concat(args);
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
            detail = status === "partial" ? " (" + result.sent + "/" + result.total + ")" : "";
            if (args[0] === "scan") {
                const found = Array.isArray(result.devices) ? result.devices : [];
                const previous = plugin.setting("lastCustom", "");
        if (/^#[0-9a-fA-F]{6}$/.test(previous)) lastCustom = previous;
        const saved = Array.isArray(result.profiles) ? result.profiles : [];
                if (JSON.stringify(found) !== JSON.stringify(devices)) devices = found;
                if (JSON.stringify(saved) !== JSON.stringify(profiles)) profiles = saved;
                if (status === "ready" && !devices.length) status = "empty";
                if (status === "ready" && validTarget && !scopeValid) status = "stale";
                if (status === "ready" && target && !validTarget)
                    status = devices.some(d => d.id === target) ? "ambiguous" : "missing";
            }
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

    function nextRequest() {
        if (wanted && !send.running) flush();
        if (scanPending && !busy) {
            scanPending = false;
            refresh(false);
        }
    }
}
