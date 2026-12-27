import QtQuick

// A three-channel light ring. Keep the centre and arc gaps legible at bar size.
Canvas {
    id: ring

    required property var theme
    required property real size
    property string tintRole: ""
    readonly property color first: theme ? theme[tintRole || "red"] : "transparent"
    readonly property color second: theme ? theme[tintRole || "green"] : "transparent"
    readonly property color third: theme ? theme[tintRole || "blue"] : "transparent"
    readonly property color centre: tintRole || !theme ? first : theme.text

    implicitWidth: size
    implicitHeight: size
    onFirstChanged: requestPaint()
    onSecondChanged: requestPaint()
    onThirdChanged: requestPaint()
    onCentreChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        const unit = Math.min(width, height) / 20;
        const cx = width / 2;
        const cy = height / 2;
        const colours = [first, second, third];
        ctx.lineCap = "round";
        ctx.lineWidth = 3 * unit;
        for (let i = 0; i < 3; ++i) {
            const angle = (i * 120 - 90) * Math.PI / 180;
            ctx.beginPath();
            ctx.arc(cx, cy, 8 * unit, angle - Math.PI / 4, angle + Math.PI / 4);
            ctx.strokeStyle = colours[i];
            ctx.stroke();
        }
        ctx.beginPath();
        ctx.arc(cx, cy, 3 * unit, 0, 2 * Math.PI);
        ctx.fillStyle = centre;
        ctx.fill();
    }
}
