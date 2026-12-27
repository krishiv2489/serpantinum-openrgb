import QtQuick

// Three physical regions, from left to right as reported by OpenRGB.
Item {
    id: mouse
    required property var ctl
    required property var theme
    required property real unit
    implicitHeight: 48 * unit
    implicitWidth: 46 * unit
    Rectangle {
        anchors.centerIn: parent
        width: 34 * mouse.unit
        height: 46 * mouse.unit
        radius: 17 * mouse.unit
        color: mouse.theme.surface1
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: mouse.unit * 1.5
            height: parent.height * 0.47
            color: mouse.theme.base
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5 * mouse.unit
            width: 5 * mouse.unit
            height: 11 * mouse.unit
            radius: width / 2
            color: mouse.theme.text
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 20 * mouse.unit
            width: parent.width
            height: mouse.unit
            color: mouse.theme.base
        }
    }
    Repeater {
        model: mouse.visible ? mouse.ctl.ledEntries : []
        delegate: Item {
            id: hit
            required property int index
            required property var modelData
            objectName: "mouseLed" + index
            width: mouse.width / 3
            height: mouse.height
            x: width * index
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: modelData.name
            function choose() {
                mouse.ctl.selectZone(mouse.ctl.zoneId === modelData.id ? "" : modelData.id);
            }
            Keys.onSpacePressed: choose()
            Accessible.onPressAction: choose()
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: hit.choose() }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (hit.index === 1 ? 32 : 26) * mouse.unit
                width: 12 * mouse.unit
                height: width
                radius: width / 2
                color: mouse.ctl.pixels[hit.index] || mouse.theme.surface2
                border.width: (hit.activeFocus || over.hovered || mouse.ctl.zoneId === hit.modelData.id ? 2 : 1) * mouse.unit
                border.color: hit.activeFocus || over.hovered || mouse.ctl.zoneId === hit.modelData.id ?
                    mouse.theme.text : mouse.theme.base
            }
        }
    }
}
