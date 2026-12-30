"""Run from the project root with PySide6-Essentials installed.
The real Main and Lights QML run against small SDK stand-ins. No USB or SDK traffic.
"""

import os, tempfile, pathlib, shutil

os.environ.update(QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView
from PySide6.QtCore import QObject, QUrl, QPointF, Qt
from PySide6.QtTest import QTest

app = QGuiApplication([])
tmp = tempfile.TemporaryDirectory()
p = pathlib.Path(tmp.name)
sdk = p / "qs/sdk"
sdk.mkdir(parents=True)
reusables = p / "qs/reusables"
reusables.mkdir()
(reusables / "qmldir").write_text("module qs.reusables\nSettingsRow 1.0 SettingsRow.qml\n")
(reusables / "SettingsRow.qml").write_text("""import QtQuick
import QtQuick.Layouts
Item {
    property bool searchable: true
    property real stackBelowWidth: 560
    property bool wrapText: false
    property string title
    property string description
    implicitHeight: 68
    default property alias content: controls.data
    RowLayout { id: controls; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
}
""")
io = p / "Quickshell/Io"
io.mkdir(parents=True)
(io / "qmldir").write_text(
    "module Quickshell.Io\nProcess 1.0 Process.qml\nSplitParser 1.0 SplitParser.qml\n"
)
(io / "SplitParser.qml").write_text(
    "import QtQuick\nQtObject {signal read(string data)}"
)
(io / "Process.qml").write_text("""import QtQuick
QtObject {
    property var command
    property bool stdinEnabled
    property var stdout
    property bool running
    signal started()
    signal exited(int code, int status)
    onRunningChanged: if (running) started(); else exited(0, 0)
    function write(data) { stdout.read('{"status":"streaming"}') }
}
""")
for name in [
    "Main.qml",
    "Lights.qml",
    "QuickLights.qml",
    "PresetPanel.qml",
    "ScenePanel.qml",
    "HsvPad.qml",
    "MousePreview.qml",
    "EffectStream.qml",
    "ManagedServer.qml",
    "ConnectionSetup.qml",
    "DeviceGroups.qml",
    "DeviceMap.qml",
    "LightingRules.qml",
    "LightingStore.qml",
    "RulesPanel.qml",
    "Preferences.qml",
    "BatterySource.qml",
    "IdleSource.qml",
    "GradientBand.qml",
    "GradientEditor.qml",
]:
    shutil.copy(name, p)
wayland = p / "Quickshell/Wayland"
wayland.mkdir()
(wayland / "qmldir").write_text("module Quickshell.Wayland\nIdleMonitor 1.0 IdleMonitor.qml\n")
(wayland / "IdleMonitor.qml").write_text("import QtQuick\nQtObject {property int timeout; property bool isIdle:true}")
items = {
    "PluginMain": "Item {property var plugin; signal loaded()}",
    "Popup": "Item {property var plugin; property bool shown}",
    "PluginButton": "Rectangle {property string text; property string icon; property color accentColor; property color textColor; signal clicked(); implicitHeight:32; implicitWidth:32; MouseArea {anchors.fill:parent;onClicked:parent.clicked()}}",
    "PluginCard": "Rectangle {property color baseColor}",
    "PluginText": "Text {}",
    "PluginIcon": "Text {}",
    "PluginIconButton": "PluginButton {}",
    "PluginSwitch": "Item {property bool checked; signal toggled(bool on);implicitHeight:24;implicitWidth:44}",
    "PluginInput": "Item {property string text;property string placeholderText;signal textEdited(string value);signal cleared(); implicitHeight:32}",
    "PluginSlider": "Item {property int from; property int to;property int stepSize;property real value;property real defaultValue; property bool isDragging; property color accentColor;signal dragFinished();signal moved(real val); implicitHeight:18}",
    "PluginDropdown": "Item {property int currentIndex;property var options;property string placeholderText; signal selected(int index, string value);implicitHeight:32}",
}
for k, v in items.items():
    (sdk / (k + ".qml")).write_text("import QtQuick\n" + v)
(sdk / "qmldir").write_text(
    "module qs.sdk\n" + "".join(f"{k} 1.0 {k}.qml\n" for k in items)
)
(p / "Test.qml").write_text("""import QtQuick
Item {
    width:360; height:450
    id:ctx
    property string fx:worker.streamConfig
    property string selection:worker.zoneId
    property string mode:worker.modeId
    property int stored:worker.presets.length
    function removeMember(){inventory=inventory.slice(0,1); worker.refresh(false)}
    function adaptive(kind,n){
        const leds=[], pixels=[], grid=[]
        for (let k=0;k<n;++k) {
            leds.push({id:"key"+k,name:"Key "+k,count:1,led:true})
            pixels.push(["#f38ba8","#cba6f7","#89b4fa","#94e2d5"][Math.floor(4*k/n)])
            if (k%12===0) grid.push([])
            grid[grid.length-1].push(k)
        }
        const modes=[{id:"rgb",name:"Direct",colour:true,perLed:true}]
        inventory=[{id:"a".repeat(64),name:"Desk",kind:kind,ledCount:n,modes:modes,zones:leds,pixels:pixels,
            matrix:kind==="keyboard"?grid:[]},
            {id:"b".repeat(64),name:"Fan",kind:"fan",ledCount:12,modes:modes,zones:[]}]
        worker.refresh(false)
    }
    function loadMouse(){
        inventory=[{id:"one",name:"Logitech G203 Lightsync",ledCount:3,mouse:true,
            active:"Direct",pixels:["#ffc000","#80ff00","#3377ff"],
            modes:[{id:"rgb",name:"Direct",colour:true,perLed:true},
                   {id:"cycle",name:"Cycle",colour:false,perLed:false}],
            zones:[{id:"body",name:"Mouse Zone",count:3,led:false},
                   {id:"left",name:"1 · Mouse Left",count:1,led:true},
                   {id:"mid",name:"2 · Mouse Center",count:1,led:true},
                   {id:"right",name:"3 · Mouse Right",count:1,led:true}]},
                   {id:"two",name:"G102 LIGHTSYNC Gaming Mouse",mouse:true}]
        worker.refresh(false)
    }
    function pauseSync(){ worker.setFollow(false) }
    function hidePopup(){ popup.shown=false }
    function showPopup(){ popup.shown=true }
    function changeAccent(){ ctx.blue="#00bbcc" }
    function currentGroup(){return worker.groupMouse}
    function solid(){worker.selectMode("",ctx.blue)}
    property var permissions:ctx
    property bool permitted: false
    property var main: worker
    property string path:"/tmp"
    property int count:0
    property string chosen:worker.target
    property bool closed:false
    property string last:""
    property bool hold:false
    property var deferred:null
    property real progress:popup.intro
    function finish(){ deferred(); deferred=null }
    function closePanel(){ popup.startExit(()=>{ closed=true }) }
    function burst(n){
        for (let i=0;i<n;i++) worker.queue(i===n-1?"abcdef":"ff0044")
    }
    function selectSecond(){worker.chooseDevice("two")}
    function selectFirst(){worker.chooseDevice("one")}
    function turnOff(){worker.off()}
    function startSync(){worker.setFollow(true)}
    function profile(){worker.loadProfile("Dark")}
    property string stateText:worker.status
    property var inventory:[]
    property var theme:ctx
    property color subtext0:"gray"
    property color base:"black"
    property color surface0:"gray"
    property color surface1:"#45475a"
    property color surface2:"gray"
    property color crust:"gray"
    property color subtext1:"gray"
    property color text:"white"
    property color mauve:"purple"
    property color blue:"blue"
    property color green:"green"
    property color teal:"teal"
    property color pink:"pink"
    property color peach:"orange"
    property color yellow:"yellow"
    property color red:"red"
    property color sapphire:"blue"
    property bool allowSystem:true
    property var system:ctx
    property int battery:75
    property bool charging:false
    function has(k){return k==="system"?allowSystem:permitted}
    function topology(){worker.devicesChangedOnServer(true)}
    function serverRestart(){worker.devicesChangedOnServer(false)}
    property int sceneCount:worker.library.scenes.length
    property int sceneWrites:0
    property int writeSize:0
    property int records:worker.library.history.length
    function sceneSetup(){
        const modes=[{id:"mode-0-1111111111111111",name:"Direct",colour:true,perLed:true}]
        inventory=["a","b"].map((key,i)=>{
            const id=key.repeat(64)
            const rgb=i?"abcdef":"ff000000ff000000ff"
            const record={id:id,mode:modes[0].id,layout:id,rgb:rgb}
            return {id:id,name:i?"Strip":"Mouse",kind:i?"strip":"mouse",layout:id,record:record,
                ledCount:rgb.length/6,modes:modes,zones:[]}
        })
        worker.refresh(false)
    }
    property var settings:({})
    property bool owned:worker.ownedServer
    property string connection:worker.setupState
    property bool hasBinary:true
    property string scanStatus:"ready"
    function setting(k,v){return settings[k]===undefined?v:settings[k]}
    function setSetting(k,v){const obj=Object.assign({}, settings);obj[k]=v;settings=obj}
    function manageServer(on){setSetting("autoStart",on)}
    function enableRestore(){setSetting("restoreLast",true)}
    function hasLast(){return !!settings.lastLighting}
    function wake(){worker.sleepSignal("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (false,)")}
    function suspendNow(){worker.sleepSignal("/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (true,)")}
    function disableRestore(){setSetting("restoreLast",false)}
    function manual(){worker.useCustom("#112233")}
    function spectrum(){worker.selectMode("spectrum",ctx.blue)}
    function resume(){worker.resumePending=true;worker.refresh(false)}
    function scan(){worker.retryConnection()}
    function t(k,v){return k==="idleMinutes"?"minutes {minutes}":v}
    function s(v){return v}
    property string lockState:"yes"
    function pollLock(){worker.rules.pollLock()}
    function hour(n){worker.rules.hour=n}
    function atNight(n){return worker.rules.inWindow(n,22,7)}
    function exec(a,cb){
        if (a[0]==="loginctl") {Qt.callLater(()=>cb(0,lockState,""));return true}
        count++
        if (a[3]==="scene"){sceneWrites++;writeSize=JSON.parse(a[4]).length}
        last=a.slice(3).join("/")
        const result = a[3]==="scan" ? {status:scanStatus,localBinary:hasBinary,devices:scanStatus==="ready"?inventory:[],profiles:["Dark"]} : {status:a[3]==="profile"?"profileSent":"sent"}
        const complete = ()=>cb(0, JSON.stringify(result),"")
        if (hold) deferred=complete
        else Qt.callLater(complete)
        return true
    }
    function setup(){
        inventory=[{id:"one",name:"Mouse",ledCount:3,
            modes:[{id:"rgb",name:"Direct",colour:true,perLed:true},
                   {id:"cycle",name:"Cycle",colour:false,perLed:false}],
            zones:[{id:"logo",name:"Logo",count:1}]},{id:"two",name:"Keyboard"}]
        worker.refresh(false)
    }

    property bool syncing:!!worker.follow
    Main {id:worker; plugin:ctx}
    function quickPanel(value){quick.visible=value;quick.shown=value}
    QuickLights {id:quick; visible:false; plugin:ctx; width:304; height:184;z:10}
    Lights {id:popup; anchors.fill:parent;plugin:ctx;shown:true}
}
""")
v = QQuickView()
v.engine().addImportPath(str(p))
v.setSource(QUrl.fromLocalFile(str(p / "Test.qml")))
assert not v.errors()
v.show()
r = v.rootObject()


def find(o, name):
    if o.objectName() == name:
        return o
    for x in o.childItems():
        z = find(x, name)
        if z:
            return z


def click(name):
    o = find(r, name)
    assert o and o.isVisible() and o.isEnabled(), name
    point = o.mapToScene(QPointF(o.width() / 2, o.height() / 2)).toPoint()
    QTest.mouseClick(v, Qt.LeftButton, Qt.NoModifier, point)
    QTest.qWait(50)


QTest.qWait(80)
assert r.property("count") == 0
r.setProperty("permitted", True)
QTest.qWait(80)
assert r.property("stateText") == "empty", r.property("stateText")
click("offlineSettings")
assert find(r, "pref_autoStart").property("checked") is False
click("leaveSettings")
r.setup()
QTest.qWait(650)
assert r.property("progress") == 1
assert r.property("chosen") == "all"
before = r.property("count")
click("openSettings")
scroll = find(r, "settingsScroll")
assert scroll.property("contentHeight") > scroll.height()
for key in ("autoStart", "restoreLast", "livePreview", "reduceMotion", "preferHsv", "tint"):
    row = find(r, "row_" + key)
    assert row.property("searchable") is False and row.property("stackBelowWidth") == 0, key
    assert row.property("wrapText") and row.property("title") and row.property("description"), key
for key in ("reduceMotion", "autoStart"):
    switch = find(r, "pref_" + key)
    switch.forceActiveFocus()
    QTest.qWait(40)
    row = find(r, "row_" + key)
    top = row.mapToItem(scroll, QPointF(0, 0)).y()
    assert -1 <= top and top + row.height() <= scroll.height() + 1, key
for key, default in [("restoreLast", True), ("livePreview", True), ("reduceMotion", False),
                     ("preferHsv", False), ("tint", True)]:
    switch = find(r, "pref_" + key)
    assert switch.property("checked") == default, key
    switch.toggled.emit(not default)
    assert switch.property("checked") != default, key
    if key != "preferHsv":
        switch.toggled.emit(default)
click("settingsRules")
click("leaveRules")
assert find(r, "pref_preferHsv").property("checked")
click("leaveSettings")
click("customPicker")
assert find(r, "svPad").isVisible()
click("doneMixing")
r.setSetting("preferHsv", False)
assert r.property("count") == before
print("PASS offline preferences, switch bindings, rules return path and HSV default")
click("deviceOrb")
assert r.property("chosen") == "one"
click("swatch-red")
QTest.qWait(200)
assert r.property("last") == "paint/one/ff0000", r.property("last")
assert r.atNight(22) and r.atNight(6)
assert not r.atNight(7) and not r.atNight(21)
click("openRules")
before = r.property("count")
find(r,"batteryRule").toggled.emit(True)
find(r,"batteryLimit").moved.emit(50)
QTest.qWait(640)
assert r.property("count")==before
click("leaveRules")
r.startSync()
QTest.qWait(720)
assert r.property("last")=="paint/one/800000",r.property("last")
r.setProperty("allowSystem", False)
QTest.qWait(700)
assert r.property("last") == "paint/one/ff0000"
r.setProperty("allowSystem", True)
QTest.qWait(700)
assert r.property("last") == "paint/one/800000"
click("openRules")
find(r,"idleRule").toggled.emit(True)
QTest.qWait(710)
assert find(r, "idleDuration").property("text") == "minutes 5"
assert r.property("last")=="paint/one/1a0000",r.property("last")
find(r,"lockRule").toggled.emit(True)
QTest.qWait(700)
assert r.property("last")=="paint/one/000000",r.property("last")
r.setProperty("lockState","no")
r.pollLock()
QTest.qWait(700)
assert r.property("last")=="paint/one/1a0000"
find(r,"idleRule").toggled.emit(False)
find(r,"batteryRule").toggled.emit(False)
find(r,"nightRule").toggled.emit(True)
QTest.qWait(60)
r.hour(23)
QTest.qWait(710)
assert r.property("last")=="paint/one/590000", r.property("last")
click("leaveRules")
click("swatch-blue")
QTest.qWait(710)
assert r.property("last")=="paint/one/000031",r.property("last")
r.pauseSync()
QTest.qWait(220)
assert r.property("last")=="paint/one/0000ff",r.property("last")
click("openRules")
find(r,"nightRule").toggled.emit(False)
find(r,"lockRule").toggled.emit(False)
click("leaveRules")
click("swatch-red")
QTest.qWait(240)
print("PASS automation precedence, night schedule and restore")
before = r.property("count")
field = find(r, "hexField")
field.textEdited.emit("#00")
QTest.qWait(200)
assert r.property("count") == before
field.textEdited.emit("#AA4400")
QTest.qWait(230)
assert r.property("last") == "paint/one/aa4400"
slider = find(r, "brightness")
slider.setProperty("isDragging", True)
slider.moved.emit(50)
QTest.qWait(200)
assert r.property("count") == before + 1
slider.setProperty("isDragging", False)
slider.dragFinished.emit()
QTest.qWait(230)
assert r.property("last") == "paint/one/552200"
slider.moved.emit(100)
click("swatch-red")
QTest.qWait(230)
r.burst(10)
find(r, "targets").selected.emit(2, "Keyboard")
assert r.property("chosen") == "two"
QTest.qWait(210)
assert r.property("last") == "paint/one/ff0000"
before = r.property("count")
r.burst(100)
QTest.qWait(230)
assert r.property("last") == "paint/two/abcdef"
assert r.property("count") == before + 1
print("100 rapid edits produced 1 bridge invocation")
r.setProperty("hold", True)
r.turnOff()
QTest.qWait(230)
assert r.property("last") == "paint/two/000000"
assert find(r, "swatch-green").isEnabled()
click("swatch-blue")
click("swatch-green")
QTest.qWait(200)
r.setProperty("hold", False)
r.finish()
QTest.qWait(80)
assert r.property("last") == "paint/two/008000", r.property("last")
r.startSync()
click("swatch-blue")
r.selectFirst()
QTest.qWait(650)
assert r.property("syncing") and r.property("last") == "paint/one/0000ff"
r.burst(10)
r.profile()
QTest.qWait(250)
assert not r.property("syncing") and r.property("last") == "scan"
assert r.hasLast()
click("customPicker")
find(r, "rgb-red").moved.emit(255)
QTest.qWait(220)
assert r.property("last") == "paint/one/ff00ff", r.property("last")
click("lastColour")
QTest.qWait(220)
assert r.property("last") == "paint/one/aa4400"
click("doneMixing")
modes = find(r, "modePicker")
zones = find(r, "zonePicker")
modes.selected.emit(1, "Theme palette")
QTest.qWait(230)
assert r.property("last").startswith("paint/one/800080///800080"), r.property("last")
modes.selected.emit(modes.property("options").toVariant().index("Cycle"), "Cycle")
QTest.qWait(230)
assert r.property("last").endswith("/cycle//")
assert not find(r, "followSwitch").isEnabled()
zones.selected.emit(1, "Logo")
click("swatch-blue")
QTest.qWait(230)
assert r.property("last") == "paint/one/0000ff//logo/"
r.startSync()
QTest.qWait(650)
assert r.property("last") == "paint/one/0000ff//logo/"
assert r.property("syncing")
r.pauseSync()
zones.selected.emit(0, "All zones")
r.loadMouse()
QTest.qWait(130)
assert len(zones.property("options").toVariant()) == 4
click("mouseLed1")
assert r.property("selection") == "mid"
click("swatch-red")
QTest.qWait(220)
assert r.property("last") == "paint/one/ff0000//mid/"
click("mouseLed1")
assert r.property("selection") == ""
click("swatch-blue")
modes.selected.emit(2, "Theme gradient")
QTest.qWait(220)
assert r.property("last").startswith("paint/one/0000ff/gradient//0000ff")
assert len(r.property("last").split("/")[-1]) == 12
before = r.property("count")
click("editGradient")
click("insertStop")
find(r, "stopHex").textEdited.emit("invalid")
assert not find(r, "applyGradient").isEnabled()
click("cancelGradient")
QTest.qWait(190)
assert r.property("count") == before
click("editGradient")
click("insertStop")
find(r, "stopHex").textEdited.emit("#112233")
click("stop2")
find(r, "stopHex").textEdited.emit("#FFCC00")
click("reverseGradient")
click("applyGradient")
QTest.qWait(230)
assert r.property("last").endswith("/gradient//ffcc001122330000ff"), r.property("last")
find(r, "modePicker").selected.emit(6, "Colour fade")
QTest.qWait(250)
import json

assert json.loads(r.property("fx"))["colours"] == "ffcc001122330000ff"
r.startSync()
r.changeAccent()
QTest.qWait(690)
assert json.loads(r.property("fx"))["colours"] == "ffcc0011223300bbcc"
click("editGradient")
click("stop2")
find(r, "stopHex").textEdited.emit("abcdef")
click("applyGradient")
QTest.qWait(230)
assert not r.property("syncing")
assert not find(r, "followSwitch").isEnabled()
assert json.loads(r.property("fx"))["colours"] == "ffcc00112233abcdef"
click("openPresets")
find(r, "presetName").setProperty("text", "Dusk")
click("savePreset")
click("back")
r.turnOff()
QTest.qWait(220)
click("openPresets")
click("usePreset0")
QTest.qWait(240)
assert json.loads(r.property("fx"))["colours"] == "ffcc00112233abcdef"
click("openPresets")
click("deletePreset0")
click("deletePreset0")
click("back")
for i, effect in enumerate(("comet", "ripple", "sparkle"), 7):
    find(r, "modePicker").selected.emit(i, effect)
    QTest.qWait(240)
    assert json.loads(r.property("fx"))["kind"] == effect
click("swatch-blue")
r.setProperty("blue", "#0000ff")
modes = find(r, "modePicker")
print("PASS custom stops, cancel, fixed colours, sync, presets and spatial effects")
modes.selected.emit(4, "Theme wave")
QTest.qWait(250)
import json

assert json.loads(r.property("fx"))["kind"] == "wave"
assert r.property("stateText") == "streaming"
animation = json.loads(r.property("fx"))
assert animation["preview"]
r.setSetting("livePreview", False)
QTest.qWait(30)
assert json.loads(r.property("fx")) == dict(animation, preview=False)
r.setSetting("livePreview", True)
QTest.qWait(30)
assert json.loads(r.property("fx")) == animation
r.startSync()
r.changeAccent()
QTest.qWait(710)
assert json.loads(r.property("fx"))["colours"].startswith("00bbcc")
find(r, "speedSlider").moved.emit(82)
assert json.loads(r.property("fx"))["speed"] == 82
r.hidePopup()
r.setSetting("lightingRules", {"lock":True})
r.setProperty("lockState","yes")
QTest.qWait(750)
assert not int(json.loads(r.property("fx"))["colours"],16)
r.setProperty("lockState","no")
r.pollLock()
QTest.qWait(730)
assert json.loads(r.property("fx"))["colours"].startswith("00bbcc")
r.setSetting("lightingRules", {})
assert not json.loads(r.property("fx"))["preview"]
r.showPopup()
QTest.qWait(80)
click("openPresets")
find(r, "presetName").setProperty("text", "Ocean")
click("savePreset")
assert r.property("stored") == 1
find(r, "primaryMouse").selected.emit(1, "Logitech")
assert r.currentGroup() == "one"
click("back")
r.turnOff()
QTest.qWait(250)
assert not r.property("fx")
click("openPresets")
click("usePreset0")
QTest.qWait(700)
assert json.loads(r.property("fx"))["speed"] == 82
click("openPresets")
click("deletePreset0")
click("deletePreset0")
assert r.property("stored") == 0
click("back")
r.solid()
QTest.qWait(650)
assert find(r, "random").property("accentColor") == r.property("surface1") != r.property("surface0")
click("random")
QTest.qWait(220)
assert r.property("last").startswith("paint/one/")
click("customPicker")
click("toggleHsv")
click("svPad")
QTest.qWait(220)
assert r.property("last").startswith("paint/one/")
click("doneMixing")
find(r, "modePicker").selected.emit(3, "Theme breathing")
QTest.qWait(240)
assert json.loads(r.property("fx"))["kind"] == "breathe"
before = r.property("count")
r.burst(10)
r.setProperty("permitted", False)
QTest.qWait(230)
assert r.property("count") == before and not r.property("fx")
assert r.property("connection") == "blocked"
r.setProperty("scanStatus", "offline")
r.setProperty("permitted", True)
QTest.qWait(120)
assert r.property("connection") == "offline" and not r.property("owned")
r.setProperty("hasBinary", False)
click("retryConnection")
assert r.property("connection") == "noBinary" and not r.property("owned")
r.setProperty("hasBinary", True)
click("retryConnection")
find(r, "autoServer").toggled.emit(True)
QTest.qWait(250)
assert r.property("owned") and r.property("connection") == "startingServer"
r.setProperty("scanStatus", "ready")
r.scan()
QTest.qWait(120)
assert r.property("connection") == "" and r.property("owned")
r.setProperty("permitted", False)
QTest.qWait(120)
assert not r.property("owned")
r.setProperty("permitted", True)
QTest.qWait(250)
assert not r.property("owned"), "existing SDK server must be reused"
r.setProperty("scanStatus", "failed")
r.scan()
QTest.qWait(120)
assert not r.property("owned"), "bad responses must not start servers"
r.setProperty("scanStatus", "offline")
r.scan()
QTest.qWait(120)
assert r.property("owned")
r.manageServer(False)
QTest.qWait(100)
assert not r.property("owned")
r.setProperty("scanStatus", "ready")
r.scan()
QTest.qWait(120)
r.enableRestore()
r.solid()
click("swatch-red")
QTest.qWait(260)
assert r.hasLast()
storedPaint = r.property("last")
r.resume()
QTest.qWait(280)
assert r.property("last") == storedPaint and storedPaint.startswith("paint/one/")
r.turnOff()
QTest.qWait(230)
assert r.hasLast()


def adaptive_setup(kind, count):
    r.adaptive(kind, count)
    QTest.qWait(90)
    find(r, "targets").selected.emit(1, "Desk")
    QTest.qWait(45)
    click("openMap")


adaptive_setup("keyboard", 48)
click("pixel36")
assert r.property("selection") == "key36"
click("mapColourred")
QTest.qWait(210)
assert r.property("last") == "paint/" + ("a" * 64) + "/ff0000//key36/"
click("leaveMap")
assert find(r, "zonePicker").property("options").toVariant()[-1].endswith("36")
for kind in [
    "ram",
    "gpu",
    "fan",
    "mouse",
    "mousepad",
    "headset",
    "strip",
    "board",
    "generic",
]:
    adaptive_setup(kind, 8)
    click("pixel4")
    assert r.property("selection") == "key4", (kind, r.property("selection"))
    click("leaveMap")
adaptive_setup("strip", 90)
click("nextPage")
click("pixel58")
assert r.property("selection") == "key58"
click("leaveMap")
click("openGroups")
find(r, "groupName").setProperty("text", "Desk")
for i in range(2):
    find(r, "member" + str(i)).toggled.emit(True)
click("saveGroup")
group = "group:" + ("a" * 64) + "," + ("b" * 64)
assert r.property("chosen") == group
click("swatch-red")
QTest.qWait(230)
assert r.property("last") == "paint/" + group + "/ff0000"
find(r, "modePicker").selected.emit(4, "Theme wave")
QTest.qWait(260)
assert json.loads(r.property("fx"))["target"] == group
r.startSync()
QTest.qWait(630)
assert r.property("syncing")
r.removeMember()
QTest.qWait(120)
assert not r.property("fx") and r.property("chosen") == group
assert r.property("stateText") == "missing"
click("openGroups")
click("deleteGroup")
click("deleteGroup")
click("leaveGroups")
assert r.property("chosen") == "none" and not r.property("syncing")
print("PASS adaptive layouts, group sync and missing-member protection")
r.sceneSetup()
QTest.qWait(120)
find(r, "targets").selected.emit(2, "Strip")
click("openSettings")
find(r, "deviceName").setProperty("text", "Desk strip")
click("favouriteDevice")
click("saveDevice")
click("leaveSettings")
assert find(r, "targets").property("options").toVariant()[1] == "★ Desk strip"
assert r.property("chosen") == "b" * 64
click("openPresets")
click("openScenes")
find(r, "sceneName").setProperty("text", "Office")
click("saveScene")
assert r.property("sceneCount") == 1
click("exportScene0")
transfer = find(r, "sceneJson")
saved = transfer.property("text")
assert json.loads(saved)["records"][0]["rgb"] == "ff000000ff000000ff"
click("deleteScene0")
click("deleteScene0")
assert r.property("sceneCount") == 0
transfer.setProperty("text", saved.replace("ff000000ff000000ff", "invalid"))
click("importScene")
assert r.property("sceneCount") == 0
transfer.setProperty("text", saved)
click("importScene")
assert r.property("sceneCount") == 1 and r.property("sceneWrites") == 0
r.removeMember()
QTest.qWait(100)
click("applyScene0")
assert r.property("sceneWrites") == 0
r.sceneSetup()
QTest.qWait(100)
click("applyScene0")
QTest.qWait(120)
assert r.property("sceneWrites") == 1 and r.property("records") == 2
r.hidePopup()
r.wake()
QTest.qWait(1650)
assert r.property("sceneWrites") == 2
r.removeMember()
QTest.qWait(120)
r.sceneSetup()
r.topology()
QTest.qWait(990)
assert r.property("sceneWrites") == 3 and r.property("writeSize") == 1
r.topology()
QTest.qWait(900)
assert r.property("sceneWrites") == 3
r.serverRestart()
QTest.qWait(950)
assert r.property("sceneWrites") == 4 and r.property("writeSize") == 2
r.showPopup()
QTest.qWait(300)
print("PASS device names, favourites, import validation, scene recovery and reconnect")
r.quickPanel(True)
QTest.qWait(120)
click("quick_red")
QTest.qWait(250)
assert r.property("last") == "paint/" + "b"*64 + "/ff0000", r.property("last")
find(r,"quickBrightness").moved.emit(50)
QTest.qWait(220)
assert r.property("last") == "paint/" + "b"*64 + "/800000"
click("quickOff")
QTest.qWait(230)
assert r.property("last") == "paint/" + "b"*64 + "/000000"
r.quickPanel(False)
print("PASS quick controls keep the selected target")
r.closePanel()
QTest.qWait(260)
assert r.property("closed") and r.property("progress") == 0
print("PASS live popup and controller")

# A new session with saved consent must start even if the bar is never opened.
startup = (p / "Test.qml").read_text().replace("shown:true", "shown:false")
startup = startup.replace(
    "property bool permitted: false", "property bool permitted: true"
)
startup = startup.replace(
    "property var settings:({})", "property var settings:({autoStart:true})"
)
startup = startup.replace(
    'property string scanStatus:"ready"', 'property string scanStatus:"offline"'
)
(p / "Startup.qml").write_text(startup)
login = QQuickView()
login.engine().addImportPath(str(p))
login.setSource(QUrl.fromLocalFile(str(p / "Startup.qml")))
assert not login.errors()
QTest.qWait(350)
session = login.rootObject()
assert session.property("owned") and session.property("count") == 1
session.manageServer(False)
QTest.qWait(80)
assert not session.property("owned")
print("PASS opt-in startup with popup closed")

# Boot with a saved LED colour. The SDK starts late, with the popup closed.
saved = 'lastLighting:{target:"one",zone:"logo",mode:"",role:"",custom:"#ABCDEF",level:100,speed:42}'
source = startup.replace("autoStart:true", saved)
(p / "Recovery.qml").write_text(source)
recovery = QQuickView()
recovery.engine().addImportPath(str(p))
recovery.setSource(QUrl.fromLocalFile(str(p / "Recovery.qml")))
assert not recovery.errors()
desk = recovery.rootObject()
QTest.qWait(300)
assert desk.property("last") == "scan" and desk.property("stateText") == "offline"
retry = desk.findChild(QObject, "sdkReconnect")
assert retry.property("interval") == 4000


def expire_retry(expected):
    # Advance one single-shot timeout without sleeping for the entire backoff.
    assert retry.property("running")
    before = desk.property("count")
    retry.setProperty("running", False)
    retry.triggered.emit()
    QTest.qWait(90)
    assert desk.property("count") == before + 1 and desk.property("last") == "scan"
    assert retry.property("running") and retry.property("interval") == expected


for interval in (8000, 16000, 30000, 30000):
    expire_retry(interval)
before = desk.property("count")
desk.showPopup()
QTest.qWait(100)
assert desk.property("count") == before + 1
expire_retry(4000)
desk.hidePopup()
expire_retry(8000)
desk.setProperty("scanStatus", "ready")
desk.setup()
QTest.qWait(350)
assert not retry.property("running") and retry.property("interval") == 4000
assert desk.property("last") == "paint/one/abcdef//logo/", desk.property("last")
print("PASS offline retry cap, immediate popup refresh and recovery")
desk.turnOff()
QTest.qWait(280)
before = desk.property("count")
desk.suspendNow()
QTest.qWait(1350)
assert desk.property("count") == before
desk.wake()
desk.wake()
QTest.qWait(1650)
assert desk.property("count") == before + 2
assert desk.property("last") == "paint/one/000000//logo/", desk.property("last")
desk.wake()
desk.manual()
QTest.qWait(1650)
assert desk.property("count") == before + 3 and desk.property("last") == "paint/one/112233//logo/"
desk.profile()
QTest.qWait(180)
before = desk.property("count")
desk.wake()
QTest.qWait(1550)
assert desk.property("count") == before + 3 and desk.property("last") == "scan"
desk.spectrum()
QTest.qWait(300)
assert json.loads(desk.property("fx"))["kind"] == "spectrum"
desk.startSync()
QTest.qWait(720)
desk.setProperty("scanStatus", "offline")
desk.wake()
QTest.qWait(1520)
assert not desk.property("fx") and desk.property("syncing")
desk.setProperty("scanStatus", "ready")
QTest.qWait(4800)
assert json.loads(desk.property("fx"))["kind"] == "spectrum"
desk.turnOff()
QTest.qWait(300)
desk.disableRestore()
before = desk.property("count")
desk.wake()
QTest.qWait(1550)
assert desk.property("count") == before and not desk.hasLast()
print("PASS login, scoped off, wake coalescing, manual override, profile, sync retry and opt-out")

# Saved follow wins even when an older manual selection is still present.
follow = 'follow:{target:"one",mode:"spectrum",zone:"",role:"blue",level:80},speed:12'
source = source.replace(saved, saved + "," + follow)
(p / "Synced.qml").write_text(source)
synced = QQuickView()
synced.engine().addImportPath(str(p))
synced.setSource(QUrl.fromLocalFile(str(p / "Synced.qml")))
assert not synced.errors()
theme = synced.rootObject()
# Let the initial theme debounce finish while offline. An editor refresh
# before the first retry must still restart the saved effect.
QTest.qWait(850)
assert theme.property("syncing") and theme.property("stateText") == "offline"
assert theme.findChild(QObject, "sdkReconnect").property("running")
theme.setProperty("scanStatus", "ready")
theme.setup()
QTest.qWait(850)
animation = json.loads(theme.property("fx"))
assert animation["kind"] == "spectrum" and animation["speed"] == 12
assert animation["target"] == "one" and animation["colours"].startswith("0000cc")
assert theme.property("last") == "scan"
print("PASS saved theme Spectrum at login with original speed and brightness")
