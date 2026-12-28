import QtQuick
import QtQuick.Layouts
import qs.sdk

ColumnLayout {
    id: page
    required property var ctl
    required property var plugin
    signal back()
    readonly property var theme: plugin.theme
    readonly property var device: ctl.device || ({})
    readonly property string kind: device.kind || "generic"
    readonly property var leds: ctl.ledEntries
    readonly property var zones: ctl.zones.filter(z => !z.led)
    readonly property var points: leds.length ? leds : zones
    readonly property var matrix: device.matrix || []
    readonly property bool mapped: !!leds.length && !!matrix.length
    property int sheet: 0
    readonly property int limit: kind === "ram" || kind === "headset" || kind === "mouse" ? 16 : 32
    readonly property var keys: {
        const result = [];
        if (mapped) {
            for (let y=0; y<matrix.length; ++y) {
                for (let x=0; x<matrix[y].length; ++x) {
                    const n = matrix[y][x];
                    if (n !== null && points[n]) result.push({n:n,x:x,y:y});
                }
            }
        }
        return result;
    }
    readonly property var remaining: {
        const taken = keys.map(k => k.n);
        return points.map((p,i) => i).filter(i => !taken.includes(i));
    }
    readonly property bool showMatrix: keys.length > 0 && sheet === 0
    readonly property int pages: Math.max(1, (keys.length ? 1 : 0) + Math.ceil(remaining.length / limit))
    readonly property var shown: {
        if (showMatrix) return keys;
        const start = Math.max(0, sheet - (keys.length ? 1 : 0)) * limit;
        return remaining.slice(start, start+limit).map(n => ({n:n}));
    }
    onPagesChanged: sheet = Math.min(sheet, pages-1)
    function tr(key) { return plugin.t(key, key); }
    function s(n) { return plugin.s(n); }
    // Fractional coordinates in the device illustration. Non-matrix layouts
    // always follow SDK order and never infer a channel from its physical side.
    function point(item, i) {
        const count = shown.length;
        const t = (i + 0.5) / Math.max(count, 1);
        if (showMatrix) return [0.03+0.94*(item.x+0.5)/matrix[0].length,0.04+0.92*(item.y+0.5)/matrix.length];
        if (kind === "fan") {
            const angle = Math.PI*2*i/count;
            return [0.5+0.405*field.height/Math.max(1,field.width)*Math.sin(angle),0.5-0.405*Math.cos(angle)];
        }
        if (kind === "ram") return [0.5,0.08+0.84*t];
        if (kind === "headset" || kind === "mouse") {
            const mid = Math.ceil(count/2);
            if (kind === "mouse" && count <= 3) return [0.28+0.44*t, i===1 ? 0.77 : 0.62];
            return [i < mid ? (kind==="mouse" ? .31:.23) : (kind==="mouse" ? .69:.77),0.49+0.38*((i%mid)+0.5)/mid];
        }
        if (kind === "mousepad") {
            const d = t*4;
            if (d<1) return [0.08+0.84*d,0.13];
            if (d<2) return [0.92,0.13+0.74*(d-1)];
            if (d<3) return [0.92-0.84*(d-2),0.87];
            return [0.08,0.87-0.74*(d-3)];
        }
        if (kind === "gpu" || kind === "strip") {
            const cols = Math.min(16,count);
            return [0.08+0.84*((i%cols)+0.5)/cols,
                    (kind==="gpu"?0.72:0.5) + (count>16 ? (i<16?-0.05:0.05) : 0)];
        }
        const cols = Math.min(8,Math.ceil(Math.sqrt(count*1.8)),count);
        return [0.06+0.88*((i%cols)+0.5)/cols,0.08+0.84*(Math.floor(i/cols)+0.5)/Math.ceil(count/cols)];
    }
    spacing: s(8)
    RowLayout {
        PluginButton {
            objectName: "leaveMap"
            text: page.tr("done")
            onClicked: page.back()
        }
        PluginText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: page.device.name || ""
            textFormat: Text.PlainText
            font.bold: true
            elide: Text.ElideRight
        }
    }
    PluginDropdown {
        Layout.fillWidth: true
        objectName: "mapZone"
        readonly property var choices: page.zones.concat(page.ctl.zone && page.ctl.zone.led ? [page.ctl.zone] : [])
        options: [page.tr("whole")].concat(choices.map(z => z.name.replace(/[<>\r\n]/g," ")))
        id: areas
        Binding on currentIndex {
            value: !page.ctl.zoneId ? 0 : page.ctl.zone ? 1 + areas.choices.findIndex(z => z.id === page.ctl.zoneId) : -1
        }
        onSelected: function(i) {
            if (i >= 0 && i <= choices.length) page.ctl.selectZone(i ? choices[i-1].id : "");
        }
    }
    Rectangle {
        id: field
        Layout.preferredHeight: page.s(245)
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: page.s(14)
        color: page.theme.surface0
        clip: true
        Canvas {
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            property color ink: page.theme.subtext0
            onInkChanged: requestPaint()
            property string shape: page.kind
            onShapeChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = ink;
                ctx.lineWidth = page.s(2);
                ctx.globalAlpha = 0.48;
                function ring(x,y,r) {
                    ctx.beginPath(); ctx.arc(x*width,y*height,r*height,0,Math.PI*2); ctx.stroke();
                }
                function box(x,y,w,h) { ctx.strokeRect(x*width,y*height,w*width,h*height); }
                if (shape==="fan") {
                    ring(.5,.5,.41); ring(.5,.5,.10);
                    for(let k=0;k<7;k++){
                        ctx.save(); ctx.translate(width/2,height/2); ctx.rotate(k*2*Math.PI/7);
                        ctx.beginPath(); ctx.moveTo(0,-height*.10);
                        ctx.quadraticCurveTo(height*.23,-height*.16,height*.10,-height*.32);
                        ctx.stroke(); ctx.restore();
                    }
                } else if (shape==="mousepad") box(.08,.13,.84,.74);
                else if (shape==="gpu") {
                    box(.06,.17,.88,.66); box(.18,.83,.35,.05);
                    for (let x of [.24,.50,.76]) {
                        ring(x,.43,Math.min(.132,width/height*.109));
                        ring(x,.43,.035);
                    }
                } else if (shape==="ram") {
                    box(.39,.055,.22,.89); box(.61,.12,.024,.72);
                } else if (shape==="strip") box(.06,.38,.88,.24);
                else if (shape==="headset") {
                    ctx.beginPath(); ctx.arc(width*.5,height*.52,width*.27,Math.PI,2*Math.PI); ctx.stroke();
                    box(.16,.45,.14,.46); box(.70,.45,.14,.46);
                } else if (shape==="mouse") {
                    ctx.beginPath(); ctx.ellipse(width*.21,height*.06,width*.58,height*.88); ctx.stroke();
                    box(.47,.19,.06,.16);
                } else if (shape==="board") {
                    box(.07,.07,.86,.86); box(.24,.17,.22,.33);
                    for (let k=0;k<4;k++) box(.6+k*.05,.15,.025,.37);
                    box(.18,.68,.57,.06); box(.18,.8,.46,.05);
                }
            }
        }
        Repeater {
            model: page.shown
            delegate: Item {
                id: pad
                required property int index
                required property var modelData
                readonly property var entry: page.points[modelData.n] || ({})
                readonly property var pos: page.point(modelData,index)
                readonly property bool picked: page.ctl.zoneId === entry.id
                readonly property real size: page.showMatrix ? Math.min(.94*field.width/page.matrix[0].length,.92*field.height/page.matrix.length,page.s(36)) :
                    page.kind === "ram" ? Math.min(page.s(25),field.height*.84/page.shown.length) :
                    page.kind === "headset" || page.kind === "mouse" ? Math.min(page.s(24),field.height*.38/Math.ceil(page.shown.length/2)) :
                    ["fan","mousepad","strip","gpu"].includes(page.kind) ? page.s(page.shown.length>16?13:17) : page.s(30)
                width: size
                height: size
                x: pos[0]*field.width-width/2
                y: pos[1]*field.height-height/2
                objectName: "pixel" + modelData.n
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: entry.name || ""
                function choose() { if (entry.id) page.ctl.selectZone(entry.id); }
                Keys.onSpacePressed: choose()
                Keys.onReturnPressed: choose()
                Accessible.onPressAction: choose()
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: pad.choose() }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: page.s(1)
                    radius: page.kind === "keyboard" ? page.s(3) : width/2
                    color: (pad.entry.led && (page.ctl.threeLights ? page.ctl.pixels : (page.device.pixels || []))[pad.modelData.n]) || page.theme.surface2
                    border.width: pad.picked || pad.activeFocus || hover.hovered ? page.s(2) : 1
                    border.color: pad.picked ? (color.hslLightness>.5 ? "black" : "white") :
                        pad.activeFocus || hover.hovered ? page.theme.text : page.theme.surface1
                    Rectangle {
                        visible: pad.picked
                        anchors.fill: parent
                        anchors.margins: -page.s(2)
                        color: "transparent"
                        border.color: page.theme.mauve
                        border.width: page.s(2)
                        radius: parent.radius + page.s(2)
                    }
                    PluginText {
                        anchors.centerIn: parent
                        visible: page.kind === "keyboard" && parent.width >= page.s(12)
                        font.pixelSize: page.s(9)
                        textFormat: Text.PlainText
                        text: (pad.entry.name || "").replace(/^\d+ · /,"").replace(/^Key[: ]+/, "").slice(0,2)
                        color: parent.color.hslLightness > 0.55 ? "black" : "white"
                    }
                }
            }
        }
    }
    RowLayout {
        PluginButton {
            visible: page.pages>1
            text: "‹"
            Accessible.name: page.tr("previousPage")
            enabled: page.sheet>0
            onClicked: page.sheet--
        }
        PluginText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: page.tr(!page.points.length ? "wholeOnly" : page.showMatrix ? "matrixHint" : "orderHint") +
                (page.pages>1 ? "  " + (page.sheet+1) + "/" + page.pages : "")
            font.pixelSize: page.s(12)
            color: page.theme.subtext1
            wrapMode: Text.Wrap
        }
        PluginButton {
            visible: page.pages>1
            text: "›"
            objectName: "nextPage"
            Accessible.name: page.tr("nextPage")
            enabled: page.sheet+1<page.pages
            onClicked: page.sheet++
        }
    }
    RowLayout {
        Layout.preferredHeight: page.s(32)
        Layout.maximumHeight: page.s(32)
        spacing: 0
        Repeater {
            model: page.ctl.roles
            delegate: Item {
                id: chip
                required property string modelData
                objectName: "mapColour" + modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                enabled: page.ctl.scopeValid
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: page.tr(modelData)
                function apply() {
                    page.ctl.role = modelData;
                    if (page.ctl.automatic) page.ctl.modeId = "";
                    page.ctl.commit(page.theme[modelData]);
                }
                Keys.onSpacePressed: apply()
                Accessible.onPressAction: apply()
                TapHandler { onTapped: chip.apply() }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                Rectangle {
                    anchors.centerIn: parent
                    width: page.s(23)
                    height: width
                    radius: width/2
                    color: page.theme[chip.modelData]
                    border.width: chip.activeFocus ? page.s(2) : 0
                    border.color: page.theme.text
                }
            }
        }
    }
}
