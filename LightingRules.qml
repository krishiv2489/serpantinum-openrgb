import QtQuick

Item {
    id: rules
    required property var plugin
    required property bool tracking
    visible: false
    readonly property var settings: plugin ? plugin.setting("lightingRules", {}) || {} : ({})
    readonly property bool battery: settings.battery === true
    readonly property bool night: settings.night === true
    readonly property bool idle: settings.idle === true
    readonly property bool lock: settings.lock === true
    readonly property int start: number("start", 22, 0, 23)
    readonly property int end: number("end", 7, 0, 23)
    readonly property int minutes: number("minutes", 5, 1, 60)
    readonly property int batteryLimit: number("batteryLimit", 60, 0, 100)
    readonly property int nightLimit: number("nightLimit", 35, 0, 100)
    readonly property int idleLimit: number("idleLimit", 10, 0, 100)
    property int hour: new Date().getHours()
    property bool locked: false
    property bool lockUnavailable: false
    property bool checking: false
    property int generation: 0
    readonly property bool checkLock: tracking && lock
    readonly property bool discharging: power.discharging
    readonly property bool inactive: activity.status === Loader.Ready && !!activity.item && activity.item.idle
    readonly property bool nighttime: tracking && night && inWindow(hour, start, end)
    readonly property bool needsSystem: battery && !power.permitted
    readonly property bool unavailable: lockUnavailable || (battery && tracking && !power.source)
        || (idle && activity.status === Loader.Error)
    readonly property int limit: !tracking ? 100 : checkLock && locked ? 0 : Math.min(
        discharging ? batteryLimit : 100,
        inactive ? idleLimit : 100,
        nighttime ? nightLimit : 100)
    readonly property string reason: {
        if (checkLock && locked) return "lockedNow";
        if (inactive && limit === idleLimit) return "idleNow";
        if (nighttime && limit === nightLimit) return "nightNow";
        if (discharging) return "batteryNow";
        return "";
    }

    function number(key, fallback, low, high) {
        const value = settings[key];
        return Number.isInteger(value) && value >= low && value <= high ? value : fallback;
    }

    function save(key, value) {
        const next = Object.assign({}, settings);
        next[key] = value;
        plugin.setSetting("lightingRules", next);
    }

    function inWindow(now, from, until) {
        if (from < until) return now >= from && now < until;
        return from !== until && (now >= from || now < until);
    }

    BatterySource {
        id: power
        tracking: rules.tracking && rules.battery
        plugin: rules.plugin
    }
    Loader {
        id: activity
        active: rules.tracking && rules.idle
        source: "IdleSource.qml"
        onLoaded: item.minutes = Qt.binding(() => rules.minutes)
    }
    Timer {
        interval: 30000
        triggeredOnStart: true
        repeat: true
        running: rules.tracking && rules.night
        onTriggered: rules.hour = new Date().getHours()
    }
    onCheckLockChanged: {
        ++generation;
        checking = false;
        locked = false;
        lockUnavailable = false;
        if (checkLock) Qt.callLater(pollLock);
    }
    function pollLock() {
        if (!checkLock || checking) return;
        const ticket = generation;
        checking = true;
        const started = plugin.exec(["loginctl", "show-session", "auto", "--property=LockedHint", "--value"],
            (code, output) => {
                if (ticket !== generation || !checkLock) return;
                checking = false;
                const result = String(output).trim();
                lockUnavailable = code !== 0 || (result !== "yes" && result !== "no");
                if (!lockUnavailable) locked = result === "yes";
            });
        if (!started) {
            checking = false;
            lockUnavailable = true;
        }
    }
    Timer {
        interval: rules.lockUnavailable ? 60000 : 10000
        running: rules.checkLock
        repeat: true
        onTriggered: rules.pollLock()
    }
}
