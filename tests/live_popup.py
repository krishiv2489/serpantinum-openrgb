"""Run from the project root with PySide6-Essentials installed.
The real Main and Lights QML run against small SDK stand-ins. No USB or SDK traffic.
"""

import os, tempfile, pathlib, shutil

os.environ.update(QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView
from PySide6.QtCore import QUrl, QPointF, Qt
from PySide6.QtTest import QTest

app = QGuiApplication([])
tmp = tempfile.TemporaryDirectory()
p = pathlib.Path(tmp.name)
sdk = p / "qs/sdk"
sdk.mkdir(parents=True)
for name in ["Main.qml", "Lights.qml"]:
    shutil.copy(name, p)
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
    width:360; height:420
    id:ctx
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
    property color surface1:"gray"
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
    function has(k){return permitted}
    function setting(k,v){return v}
    function setSetting(k,v){}
    function t(k,v){return v}
    function s(v){return v}
    function exec(a,cb){
        count++
        last=a.slice(3).join("/")
        const result = a[3]==="scan" ? {status:"ready",devices:inventory,profiles:["Dark"]} : {status:"sent"}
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
r.setup()
QTest.qWait(650)
assert r.property("progress") == 1
assert r.property("chosen") == "all"
click("deviceOrb")
assert r.property("chosen") == "one"
click("swatch-red")
QTest.qWait(200)
assert r.property("last") == "paint/one/ff0000", r.property("last")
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
assert not r.property("syncing") and r.property("last") == "profile/Dark"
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
modes.selected.emit(3, "Cycle")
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
before = r.property("count")
r.burst(10)
r.setProperty("permitted", False)
QTest.qWait(230)
assert r.property("count") == before
r.closePanel()
QTest.qWait(260)
assert r.property("closed") and r.property("progress") == 0
print("PASS live popup and controller")
