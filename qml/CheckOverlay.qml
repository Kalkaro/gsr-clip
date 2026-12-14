import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    property var targetScreen: null
    property string layerNamespace: "gsr-clip"
    property string animationName: "draw"
    property string previewLabel: ""
    property color bgColor: "#161821"
    property color borderColor: "#cdd6f4"
    property color checkColor: "#a6e3a1"
    property real bgOpacity: 0.88
    property real borderOpacity: 0.35
    property real borderWidth: 1.5
    property int cornerRadius: 18
    property int badgeSize: 56
    property int marginRight: 24
    property int marginBottom: 24

    signal finished()

    readonly property int pad: 34
    readonly property int labelHeight: previewLabel.length > 0 ? 28 : 0

    screen: targetScreen
    color: "transparent"
    visible: true

    WlrLayershell.namespace: layerNamespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    anchors {
        bottom: true
        right: true
    }

    margins.right: Math.max(0, marginRight - pad)
    margins.bottom: Math.max(0, marginBottom - pad)

    implicitWidth: badgeSize + pad * 2
    implicitHeight: badgeSize + pad * 2 + labelHeight

    mask: Region {}

    property real badgeScale: 1.0
    property real badgeOpacity: 0.0
    property real badgeRotation: 0.0
    property real offsetX: 0.0
    property real offsetY: 0.0
    property real checkProgress: 0.0
    property real ringProgress: 0.0
    property real ripple1: 0.0
    property real ripple2: 0.0
    property real sheenProgress: -0.5

    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, a)));
    }

    function colorStr(c, a) {
        const r = Math.round(c.r * 255);
        const g = Math.round(c.g * 255);
        const b = Math.round(c.b * 255);
        const alpha = Math.max(0, Math.min(1, a));
        return "rgba(" + r + "," + g + "," + b + "," + alpha.toFixed(3) + ")";
    }

    onCheckProgressChanged: canvas.requestPaint()
    onRingProgressChanged: canvas.requestPaint()
    onRipple1Changed: canvas.requestPaint()
    onRipple2Changed: canvas.requestPaint()
    onSheenProgressChanged: canvas.requestPaint()

    Item {
        id: stage
        x: 0
        y: 0
        width: win.badgeSize + win.pad * 2
        height: win.badgeSize + win.pad * 2

        Canvas {
            id: canvas
            anchors.fill: parent
            antialiasing: true
            opacity: win.badgeOpacity
            scale: win.badgeScale
            rotation: win.badgeRotation
            transform: Translate {
                x: win.offsetX
                y: win.offsetY
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.clearRect(0, 0, width, height);

                const s = win.badgeSize;
                const ox = win.pad;
                const oy = win.pad;
                const isCircle = (win.animationName === "ring");
                const rad = isCircle ? (s / 2) : Math.min(win.cornerRadius, s / 2);

                function roundRectPath(x, y, w, h, r) {
                    const rr = Math.min(r, w / 2, h / 2);
                    ctx.beginPath();
                    ctx.moveTo(x + rr, y);
                    ctx.arcTo(x + w, y, x + w, y + h, rr);
                    ctx.arcTo(x + w, y + h, x, y + h, rr);
                    ctx.arcTo(x, y + h, x, y, rr);
                    ctx.arcTo(x, y, x + w, y, rr);
                    ctx.closePath();
                }

                if (win.animationName === "ripple") {
                    const waves = [win.ripple1, win.ripple2];
                    for (let i = 0; i < waves.length; i++) {
                        const rp = waves[i];
                        if (rp > 0.001 && rp < 0.999) {
                            const grow = rp * 26;
                            const alpha = (1.0 - rp) * (1.0 - rp) * 0.65;
                            roundRectPath(ox - grow, oy - grow, s + grow * 2, s + grow * 2, rad + grow * 0.55);
                            ctx.strokeStyle = win.colorStr(win.checkColor, alpha);
                            ctx.lineWidth = Math.max(1.0, 2.2 * (1.0 - rp * 0.6));
                            ctx.stroke();
                        }
                    }
                }

                roundRectPath(ox, oy, s, s, rad);
                ctx.fillStyle = win.colorStr(win.bgColor, win.bgOpacity);
                ctx.fill();

                if (win.animationName === "slide" && win.sheenProgress > -0.45 && win.sheenProgress < 1.45) {
                    ctx.save();
                    roundRectPath(ox, oy, s, s, rad);
                    ctx.clip();
                    const gx = ox + win.sheenProgress * s;
                    const grad = ctx.createLinearGradient(gx - s * 0.35, oy, gx + s * 0.35, oy + s);
                    grad.addColorStop(0.0, "rgba(255,255,255,0)");
                    grad.addColorStop(0.5, win.colorStr(win.checkColor, 0.22));
                    grad.addColorStop(1.0, "rgba(255,255,255,0)");
                    ctx.fillStyle = grad;
                    ctx.fillRect(ox, oy, s, s);
                    ctx.restore();
                }

                if (win.borderWidth > 0 && win.borderOpacity > 0) {
                    const inset = win.borderWidth / 2;
                    roundRectPath(ox + inset, oy + inset, s - win.borderWidth, s - win.borderWidth, Math.max(0, rad - inset));
                    ctx.strokeStyle = win.colorStr(win.borderColor, win.borderOpacity);
                    ctx.lineWidth = win.borderWidth;
                    ctx.stroke();
                }

                if (win.animationName === "ring" && win.ringProgress > 0.001) {
                    const ringW = Math.max(2.2, win.borderWidth + 1.0);
                    const cx = ox + s / 2;
                    const cy = oy + s / 2;
                    const r = s / 2 - ringW / 2;
                    const startAngle = -Math.PI / 2;
                    const endAngle = startAngle + Math.PI * 2 * Math.min(1.0, win.ringProgress);
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, startAngle, endAngle, false);
                    ctx.strokeStyle = win.colorStr(win.checkColor, 0.95);
                    ctx.lineWidth = ringW;
                    ctx.lineCap = "round";
                    ctx.stroke();
                }

                if (win.checkProgress > 0.001) {
                    const ax = ox + s * 0.28;
                    const ay = oy + s * 0.52;
                    const bx = ox + s * 0.43;
                    const by = oy + s * 0.67;
                    const cx = ox + s * 0.73;
                    const cy = oy + s * 0.35;

                    const l1 = Math.hypot(bx - ax, by - ay);
                    const l2 = Math.hypot(cx - bx, cy - by);
                    const total = l1 + l2;
                    const dist = total * Math.min(1.0, win.checkProgress);

                    ctx.beginPath();
                    ctx.moveTo(ax, ay);
                    if (dist <= l1) {
                        const t = dist / l1;
                        ctx.lineTo(ax + (bx - ax) * t, ay + (by - ay) * t);
                    } else {
                        ctx.lineTo(bx, by);
                        const t = (dist - l1) / l2;
                        ctx.lineTo(bx + (cx - bx) * t, by + (cy - by) * t);
                    }
                    ctx.strokeStyle = win.colorStr(win.checkColor, 1.0);
                    ctx.lineWidth = Math.max(2.6, s * 0.085);
                    ctx.lineCap = "round";
                    ctx.lineJoin = "round";
                    ctx.stroke();
                }
            }
        }
    }

    Rectangle {
        visible: win.previewLabel.length > 0
        anchors.horizontalCenter: stage.horizontalCenter
        anchors.top: stage.bottom
        anchors.topMargin: -win.pad + 8
        width: labelText.implicitWidth + 18
        height: 22
        radius: 11
        color: win.withAlpha(win.bgColor, Math.min(1, win.bgOpacity + 0.05))
        border.width: 1
        border.color: win.withAlpha(win.borderColor, Math.max(0.25, win.borderOpacity))
        opacity: win.badgeOpacity

        Text {
            id: labelText
            anchors.centerIn: parent
            text: win.previewLabel
            color: win.checkColor
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    SequentialAnimation {
        id: animDraw
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; from: 0.0; to: 1.0; duration: 190; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "badgeScale"; from: 0.72; to: 1.0; duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
        }
        NumberAnimation { target: win; property: "checkProgress"; from: 0.0; to: 1.0; duration: 290; easing.type: Easing.OutCubic }
        PauseAnimation { duration: 540 }
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; to: 0.0; duration: 240; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeScale"; to: 0.88; duration: 240; easing.type: Easing.InCubic }
        }
        ScriptAction { script: win.finished() }
    }

    SequentialAnimation {
        id: animRing
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; from: 0.0; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "badgeScale"; from: 0.82; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "ringProgress"; from: 0.0; to: 1.0; duration: 360; easing.type: Easing.OutQuart }
            SequentialAnimation {
                PauseAnimation { duration: 190 }
                ParallelAnimation {
                    NumberAnimation { target: win; property: "checkProgress"; from: 0.0; to: 1.0; duration: 230; easing.type: Easing.OutCubic }
                    SequentialAnimation {
                        NumberAnimation { target: win; property: "badgeScale"; to: 1.08; duration: 110; easing.type: Easing.OutCubic }
                        NumberAnimation { target: win; property: "badgeScale"; to: 1.0; duration: 150; easing.type: Easing.OutBack }
                    }
                }
            }
        }
        PauseAnimation { duration: 500 }
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; to: 0.0; duration: 240; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeScale"; to: 0.84; duration: 240; easing.type: Easing.InCubic }
        }
        ScriptAction { script: win.finished() }
    }

    SequentialAnimation {
        id: animSpring
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; from: 0.0; to: 1.0; duration: 140; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "offsetY"; from: 26.0; to: 0.0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.0 }
            NumberAnimation { target: win; property: "badgeScale"; from: 0.45; to: 1.0; duration: 480; easing.type: Easing.OutElastic; easing.amplitude: 0.9; easing.period: 0.42 }
            NumberAnimation { target: win; property: "badgeRotation"; from: -14.0; to: 0.0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
            SequentialAnimation {
                PauseAnimation { duration: 120 }
                NumberAnimation { target: win; property: "checkProgress"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
            }
        }
        PauseAnimation { duration: 480 }
        ParallelAnimation {
            NumberAnimation { target: win; property: "offsetY"; to: 18.0; duration: 220; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeOpacity"; to: 0.0; duration: 220; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeScale"; to: 0.86; duration: 220; easing.type: Easing.InCubic }
        }
        ScriptAction { script: win.finished() }
    }

    SequentialAnimation {
        id: animRipple
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "badgeScale"; from: 0.82; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
        }
        ParallelAnimation {
            NumberAnimation { target: win; property: "checkProgress"; from: 0.0; to: 1.0; duration: 250; easing.type: Easing.OutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 120 }
                NumberAnimation { target: win; property: "ripple1"; from: 0.0; to: 1.0; duration: 560; easing.type: Easing.OutQuart }
            }
            SequentialAnimation {
                PauseAnimation { duration: 240 }
                NumberAnimation { target: win; property: "ripple2"; from: 0.0; to: 1.0; duration: 560; easing.type: Easing.OutQuart }
            }
        }
        PauseAnimation { duration: 220 }
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; to: 0.0; duration: 240; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeScale"; to: 0.92; duration: 240; easing.type: Easing.InCubic }
        }
        ScriptAction { script: win.finished() }
    }

    SequentialAnimation {
        id: animSlide
        ParallelAnimation {
            NumberAnimation { target: win; property: "badgeOpacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: win; property: "offsetX"; from: 54.0; to: 0.0; duration: 280; easing.type: Easing.OutExpo }
            SequentialAnimation {
                PauseAnimation { duration: 90 }
                NumberAnimation { target: win; property: "checkProgress"; from: 0.0; to: 1.0; duration: 240; easing.type: Easing.OutCubic }
            }
        }
        NumberAnimation { target: win; property: "sheenProgress"; from: -0.45; to: 1.45; duration: 320; easing.type: Easing.InOutQuad }
        PauseAnimation { duration: 380 }
        ParallelAnimation {
            NumberAnimation { target: win; property: "offsetX"; to: 46.0; duration: 230; easing.type: Easing.InCubic }
            NumberAnimation { target: win; property: "badgeOpacity"; to: 0.0; duration: 210; easing.type: Easing.InCubic }
        }
        ScriptAction { script: win.finished() }
    }

    Component.onCompleted: {
        canvas.requestPaint();
        if (animationName === "ring")
            animRing.start();
        else if (animationName === "spring")
            animSpring.start();
        else if (animationName === "ripple")
            animRipple.start();
        else if (animationName === "slide")
            animSlide.start();
        else
            animDraw.start();
    }
}
