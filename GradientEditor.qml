import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: editor
    required property var plugin
    required property var ctl
    signal back()
    property var draft: []
    property int current: 0
    property bool invalid: false
    readonly property string selected: draft[current] || "mauve"
    readonly property var theme: plugin.theme
    function tr(key) { return plugin.t(key, key); }
    function s(n) { return plugin.s(n); }
    function choose(i) {
        current = i;
        invalid = false;
        field.text = "#" + ctl.hex(ctl.stopColour(selected),100).toUpperCase();
    }
    function change(value) {
        const copy = draft.slice();
        copy[current] = value;
        draft = copy;
        invalid = false;
    }
    function insertStop() {
        const copy = draft.slice();
        const i = Math.min(current+1,copy.length-1);
        copy.splice(i,0,ctl.roles.find(r => !copy.includes(r)) || "blue");
        draft = copy;
        choose(i);
    }
    Component.onCompleted: {
        draft = ctl.ramp.slice();
        choose(0);
    }
    spacing: s(10)
    RowLayout {
        PluginButton {
            objectName: "cancelGradient"
            text: editor.tr("cancel")
            onClicked: editor.back()
        }
        PluginText {
            Layout.fillWidth: true
            text: editor.tr("colours")
            font.bold: true
            font.pixelSize: editor.s(16)
        }
        PluginButton {
            objectName: "reverseGradient"
            text: editor.tr("reverse")
            onClicked: {
                editor.draft = editor.draft.slice().reverse();
                editor.choose(editor.draft.length-1-editor.current);
            }
        }
    }
    GradientBand {
        Layout.fillWidth: true
        Layout.preferredHeight: editor.s(45)
        ctl: editor.ctl
        stops: editor.draft
    }
    RowLayout {
        spacing: 0
        Layout.preferredHeight: editor.s(38)
        Layout.maximumHeight: editor.s(38)
        Repeater {
            model: editor.draft.length
            delegate: Item {
                id: marker
                required property int index
                objectName: "stop" + index
                Layout.fillWidth: true
                Layout.fillHeight: true
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: editor.tr("colourStop") + " " + (index+1)
                Keys.onSpacePressed: editor.choose(index)
                Accessible.onPressAction: editor.choose(index)
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: editor.choose(marker.index) }
                Rectangle {
                    anchors.centerIn: parent
                    width: editor.s(32)
                    height: width
                    radius: width/2
                    color: "transparent"
                    border.width: editor.s(2)
                    border.color: marker.activeFocus || marker.index === editor.current ? editor.theme.text : "transparent"
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: editor.s(5)
                        radius: width/2
                        color: editor.ctl.stopColour(editor.draft[marker.index] || "mauve")
                    }
                }
            }
        }
    }
    RowLayout {
        PluginButton {
            Layout.fillWidth: true
            objectName: "insertStop"
            text: editor.tr("addStop")
            enabled: editor.draft.length < 5
            opacity: enabled ? 1 : 0.45
            onClicked: editor.insertStop()
        }
        PluginButton {
            Layout.fillWidth: true
            objectName: "removeStop"
            text: editor.tr("removeStop")
            enabled: editor.draft.length > 2
            opacity: enabled ? 1 : 0.45
            onClicked: {
                editor.draft = editor.draft.filter((v,i) => i !== editor.current);
                editor.choose(Math.min(editor.current,editor.draft.length-1));
            }
        }
    }
    PluginDropdown {
        id: source
        Layout.fillWidth: true
        objectName: "stopRole"
        options: [editor.tr("fixedColour")].concat(editor.ctl.roles.map(r => editor.tr(r)))
        Binding on currentIndex { value: 1 + editor.ctl.roles.indexOf(editor.selected) }
        onSelected: function(i) {
            if (i < 0 || i > editor.ctl.roles.length) return;
            editor.change(i ? editor.ctl.roles[i-1] : "#" + editor.ctl.hex(editor.ctl.stopColour(editor.selected),100));
            editor.choose(editor.current);
        }
    }
    PluginInput {
        id: field
        objectName: "stopHex"
        Layout.fillWidth: true
        placeholderText: "#RRGGBB"
        onTextEdited: function(value) {
            const raw = value.trim().replace(/^#/,"");
            editor.invalid = !/^[0-9A-Fa-f]{6}$/.test(raw);
            if (!editor.invalid) editor.change("#" + raw.toUpperCase());
        }
    }
    PluginText {
        Layout.fillWidth: true
        Layout.fillHeight: true
        wrapMode: Text.Wrap
        text: editor.tr(editor.invalid ? "invalid" : "stopHint")
        color: editor.invalid ? editor.theme.red : editor.theme.subtext1
        font.pixelSize: editor.s(12)
    }
    PluginButton {
        Layout.fillWidth: true
        objectName: "applyGradient"
        text: editor.tr("applyColours")
        enabled: !editor.invalid && editor.ctl.scopeValid && editor.ctl.allowed
        opacity: enabled ? 1 : 0.45
        onClicked: if (editor.ctl.applyRamp(editor.draft)) editor.back()
    }
}
