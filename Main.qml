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
    property bool pending: false
    property bool scanPending: false
    property bool initialized: false
    property string lastSent: ""
    property string syncProblem: ""
    property string syncDetail: ""
    readonly property string themeHex: follow && plugin ? hex(plugin.theme[follow.role], follow.level) : ""
    readonly property bool validTarget: target === "all" ? devices.length > 0 :
        devices.filter(d => d.id === target).length === 1

    function hex(c, percent) {
        return [c.r, c.g, c.b].map(v => ("0" + Math.round(v * 255 * percent / 100).toString(16)).slice(-2)).join("");
    }

    function restore() {
        if (!plugin || initialized) return;
        const saved = plugin.setting("follow", null);
        target = plugin.setting("target", "");
        if (saved && roles.includes(saved.role) && typeof saved.target === "string"
            && saved.target && Number.isInteger(saved.level) && saved.level >= 0 && saved.level <= 100) {
            target = saved.target;
            role = saved.role;
            intensity = saved.level;
            follow = saved;
        }
        initialized = true;
        if (follow) debounce.restart();
    }

    Component.onCompleted: restore()
    onLoaded: restore()
    onPluginChanged: restore()
    onThemeHexChanged: if (follow && initialized) debounce.restart()
    onAllowedChanged: {
        if (!allowed) {
            debounce.stop();
            pending = scanPending = false;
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

    function sync() {
        if (!follow || !allowed || !themeHex || lastSent === themeHex) return;
        if (busy) pending = true;
        else request(["paint", follow.target, themeHex]);
    }

    function start() {
        if (!validTarget || busy || !allowed || !roles.includes(role)) return;
        syncProblem = "";
        follow = {target: target, role: role, level: intensity};
        plugin.setSetting("follow", follow);
        lastSent = "";
        sync();
    }

    function stop() {
        debounce.stop();
        pending = false;
        lastSent = "";
        if (follow) {
            follow = null;
            syncProblem = "";
            plugin.setSetting("follow", false);
            status = "idle";
        }
    }

    function apply(value) {
        if (busy || !allowed || !validTarget) return;
        stop();
        request(["paint", target, value]);
    }

    function loadProfile(name) {
        if (busy || !allowed || !profiles.includes(name)) return;
        stop();
        request(["profile", name]);
    }

    function refresh(retry) {
        if (!allowed) return;
        if (retry && follow) {
            lastSent = "";
            pending = true;
        }
        if (busy) scanPending = true;
        else request(["scan"]);
    }

    function request(args) {
        if (busy || !allowed) return;
        busy = true;
        const argv = ["python3", "-I", plugin.path + "/bridge.py"].concat(args);
        const launched = plugin.exec(argv, (code, out, err) => {
            let result = {status: code === -1 ? "python" : "failed"};
            if (code === 0) {
                try { result = JSON.parse(out); } catch (_) {}
            }
            busy = false;
            if (!allowed) return;
            status = result.status;
            detail = status === "partial" ? " (" + result.sent + "/" + result.total + ")" : "";
            if (args[0] === "scan") {
                devices = result.devices || [];
                profiles = result.profiles || [];
                if (status === "ready" && !devices.length) status = "empty";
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
            if (scanPending) {
                scanPending = false;
                refresh(false);
            } else if (pending) {
                pending = false;
                if (follow && !["offline", "dependency", "python"].includes(status)) debounce.restart();
            }
        });
        if (!launched) {
            busy = false;
            status = "blocked";
        }
    }
}
