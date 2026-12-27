import QtQuick
import Quickshell.Io

Item {
    id: stream
    required property string script
    property string payload: ""
    property bool started: false
    signal report(string status)
    signal preview(var colours)
    visible: false

    function publish() {
        if (payload && started && worker.running)
            worker.write(payload + "\n");
    }
    onPayloadChanged: {
        if (!payload) {
            retry.stop();
            started = false;
            worker.running = false;
        } else if (!worker.running) {
            worker.running = true;
        } else publish();
    }
    Timer {
        id: retry
        interval: 4000
        onTriggered: if (stream.payload && !worker.running) worker.running = true
    }
    Process {
        id: worker
        command: ["python3", "-I", "-u", stream.script]
        stdinEnabled: true
        onStarted: {
            stream.started = true;
            stream.publish();
        }
        stdout: SplitParser {
            onRead: function(data) {
                if (!stream.payload) return;
                try {
                    const event = JSON.parse(data);
                    if (event.pixels) stream.preview(event.pixels);
                    else stream.report(event.status);
                }
                catch (_) { stream.report("badResponse"); }
            }
        }
        onExited: {
            stream.started = false;
            if (stream.payload) {
                stream.report("reconnecting");
                retry.restart();
            }
        }
    }
}
