import QtQuick

Item {
    id: band
    required property var ctl
    required property var stops
    Repeater {
        model: Math.max(0, band.stops.length - 1)
        delegate: Rectangle {
            required property int index
            readonly property real step: band.width / Math.max(1,band.stops.length-1)
            x: Math.round(index*step)
            width: Math.round((index+1)*step)-x
            height: band.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: band.ctl.stopColour(band.stops[index] || "mauve") }
                GradientStop { position: 1; color: band.ctl.stopColour(band.stops[index+1] || "mauve") }
            }
        }
    }
}
