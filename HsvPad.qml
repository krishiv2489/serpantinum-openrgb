import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: pad
    required property var plugin
    required property color initial
    signal picked(color value)
    property real hue: 0
    property real sat: 0
    property real val: 1
    readonly property color current: Qt.hsva(hue, sat, val, 1)
    spacing: plugin.s(8)
    onVisibleChanged: if (visible) reset()
    function reset() {
        hue = Math.max(0, initial.hsvHue);
        sat = initial.hsvSaturation;
        val = initial.hsvValue;
    }
    function clamp(x) { return Math.max(0, Math.min(1,x)); }
    Rectangle {
        id: field
        objectName: "svPad"
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: pad.plugin.s(8)
        color: Qt.hsva(pad.hue, 1, 1, 1)
        activeFocusOnTab: true
        Accessible.name: pad.plugin.t("sv", "Saturation and value")
        function move(dx, dy) {
            pad.sat = pad.clamp(pad.sat + dx);
            pad.val = pad.clamp(pad.val + dy);
            pad.picked(pad.current);
        }
        Keys.onLeftPressed: move(-0.01,0)
        Keys.onRightPressed: move(0.01,0)
        Keys.onUpPressed: move(0,0.01)
        Keys.onDownPressed: move(0,-0.01)
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "white" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "black" }
            }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width-width, pad.sat * parent.width - width/2))
            y: Math.max(0, Math.min(parent.height-height, (1-pad.val)*parent.height - height/2))
            width: pad.plugin.s(14)
            height: width
            radius: width/2
            color: pad.current
            border.color: pad.val > .72 && pad.sat < .4 ? "black" : "white"
            border.width: pad.plugin.s(2)
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            function update(x,y) {
                pad.sat = pad.clamp(x/width);
                pad.val = pad.clamp(1-y/height);
            }
            onPressed: mouse => update(mouse.x,mouse.y)
            onPositionChanged: mouse => { if (pressed) update(mouse.x,mouse.y); }
            onReleased: mouse => { update(mouse.x,mouse.y); pad.picked(pad.current); }
        }
    }
    RowLayout {
        PluginText { text: pad.plugin.t("hue", "Hue") }
        PluginSlider {
            id: hueSlider
            objectName: "hueSlider"
            Layout.fillWidth: true
            from: 0
            to: 359
            stepSize: 1
            accentColor: Qt.hsva(pad.hue,1,1,1)
            Binding on value { value: pad.hue * 360 }
            onMoved: function(v) {
                pad.hue = v / 360;
                if (!isDragging) pad.picked(pad.current);
            }
            onDragFinished: pad.picked(pad.current)
        }
        PluginText { text: Math.round(pad.hue * 360) + "°" }
    }
}
