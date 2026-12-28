import QtQuick
import Quickshell.Io

Item {
    id: manager
    required property string script
    required property bool permitted
    property string issue: ""
    property int failures: 0
    property bool starting: false
    property bool stopping: false
    readonly property bool running: child.running
    signal scan()
    visible: false

    // A refused SDK connection is the only trigger. Never launch on a timeout,
    // a bad response, missing hardware, or an empty inventory.
    function offline() {
        if (!permitted || running || retry.running || issue || stopping) return;
        starting = true;
        child.running = true;
        probe.restart();
        timeout.restart();
    }
    function connected() {
        starting = false;
        issue = "";
        retry.stop();
        probe.stop();
        timeout.stop();
        if (!running) failures = 0;
        else if (!stable.running) stable.start();
    }
    function reset() {
        issue = "";
        failures = 0;
        retry.stop();
    }
    function shutdown() {
        starting = false;
        probe.stop();
        timeout.stop();
        stable.stop();
        retry.stop();
        if (running) {
            stopping = true;
            child.running = false;
        }
    }
    onPermittedChanged: {
        reset();
        if (!permitted) shutdown();
    }
    Component.onDestruction: shutdown()

    Process {
        id: child
        command: ["python3", "-I", manager.script]
        onExited: function(code, exitStatus) {
            probe.stop();
            timeout.stop();
            stable.stop();
            manager.starting = false;
            if (manager.stopping || !manager.permitted) {
                manager.stopping = false;
                return;
            }
            const errors = {70:"noBinary",72:"alreadyOpen",73:"oldBinary",74:"launchFailed"};
            if (errors[code]) {
                manager.issue = errors[code];
                return;
            }
            // Another launcher can win the lock. Always rescan before restarting.
            if (++manager.failures > 3) {
                manager.issue = "launchFailed";
                return;
            }
            retry.interval = 2000 * Math.pow(2, manager.failures - 1);
            retry.restart();
        }
    }
    Timer {
        id: probe
        interval: 1500
        repeat: true
        onTriggered: manager.scan()
    }
    Timer {
        id: stable
        interval: 60000
        onTriggered: manager.failures = 0
    }
    Timer {
        id: timeout
        interval: 60000
        onTriggered: {
            manager.issue = "launchFailed";
            manager.shutdown();
        }
    }
    Timer {
        id: retry
        onTriggered: if (manager.permitted) manager.scan()
    }
}
