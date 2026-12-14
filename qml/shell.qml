//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/tmp"
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (homeDir + "/.config")
    readonly property string configPath: configHome + "/gsr-clip/config.json"
    readonly property string palettePath: configHome + "/stylix/palette.json"

    property var cfg: ({})
    property var palette: ({})
    property bool cfgReady: false
    property bool paletteReady: false
    readonly property bool ready: cfgReady && paletteReady

    function readJson(text) {
        try {
            const parsed = JSON.parse(text);
            return (parsed && typeof parsed === "object") ? parsed : ({});
        } catch (e) {
            return ({});
        }
    }

    function hex(value) {
        if (typeof value !== "string")
            return "";
        const s = value.trim();
        if (/^#?[0-9a-fA-F]{6}$/.test(s))
            return "#" + s.replace(/^#/, "");
        if (/^#?[0-9a-fA-F]{8}$/.test(s))
            return "#" + s.replace(/^#/, "");
        return "";
    }

    function num(value, fallback, min, max) {
        return (typeof value === "number" && isFinite(value))
            ? Math.max(min, Math.min(max, value))
            : fallback;
    }

    function pickColor(override, baseKey, fallback) {
        const direct = hex(override);
        if (direct)
            return Qt.color(direct);
        const cfgColors = (cfg && cfg.colors && typeof cfg.colors === "object") ? cfg.colors : ({});
        const fromCfg = hex(cfgColors[baseKey]);
        if (fromCfg)
            return Qt.color(fromCfg);
        const fromPalette = hex(palette[baseKey]);
        if (fromPalette)
            return Qt.color(fromPalette);
        return Qt.color(fallback);
    }

    readonly property string envAnim: Quickshell.env("GSR_CLIP_ANIMATION") || ""
    readonly property string envLabel: Quickshell.env("GSR_CLIP_LABEL") || ""
    readonly property string envMonitor: Quickshell.env("GSR_CLIP_OVERLAY_MONITOR") || ""

    readonly property string animationName: {
        const valid = ["draw", "ring", "spring", "ripple", "slide"];
        if (valid.includes(envAnim))
            return envAnim;
        if (valid.includes(cfg.animation))
            return cfg.animation;
        return "draw";
    }

    readonly property color bgColor: pickColor(cfg.backgroundColor, "base00", "#161821")
    readonly property color borderColor: pickColor(cfg.borderColor, "base05", "#cdd6f4")
    readonly property color checkColor: pickColor(cfg.checkmarkColor, "base05", "#a6e3a1")
    readonly property real bgOpacity: num(cfg.opacity, 0.88, 0, 1)
    readonly property real borderOpacity: num(cfg.borderOpacity, 0.35, 0, 1)
    readonly property real borderWidth: num(cfg.borderWidth, 1.5, 0, 6)
    readonly property int cornerRadius: Math.round(num(cfg.cornerRadius, 18, 0, 40))
    readonly property int badgeSize: Math.round(num(cfg.size, 56, 36, 128))
    readonly property int marginRight: Math.round(num(cfg.marginRight, 24, 0, 200))
    readonly property int marginBottom: Math.round(num(cfg.marginBottom, 24, 0, 200))
    readonly property string layerNamespace: (typeof cfg.namespace === "string" && cfg.namespace.length > 0)
        ? cfg.namespace
        : "gsr-clip"
    readonly property string targetMonitorName: envMonitor.length > 0
        ? envMonitor
        : ((typeof cfg.monitor === "string") ? cfg.monitor : "")

    readonly property var targetScreen: {
        const screens = Quickshell.screens || [];
        if (screens.length === 0)
            return null;
        if (targetMonitorName.length > 0) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === targetMonitorName)
                    return screens[i];
            }
        }
        if (Hyprland.focusedMonitor) {
            const fname = Hyprland.focusedMonitor.name;
            for (let i = 0; i < screens.length; i++) {
                if (screens[i].name === fname)
                    return screens[i];
            }
        }
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].width >= screens[i].height)
                return screens[i];
        }
        return screens[0];
    }

    FileView {
        id: configFile
        path: root.configPath
        onLoaded: {
            root.cfg = root.readJson(text());
            root.cfgReady = true;
        }
        onLoadFailed: {
            root.cfg = ({});
            root.cfgReady = true;
        }
    }

    FileView {
        id: paletteFile
        path: root.palettePath
        onLoaded: {
            root.palette = root.readJson(text());
            root.paletteReady = true;
        }
        onLoadFailed: {
            root.palette = ({});
            root.paletteReady = true;
        }
    }

    Timer {
        interval: 2600
        running: true
        repeat: false
        onTriggered: Qt.quit()
    }

    Loader {
        active: root.ready && root.targetScreen !== null
        sourceComponent: Component {
            CheckOverlay {
                targetScreen: root.targetScreen
                layerNamespace: root.layerNamespace
                animationName: root.animationName
                previewLabel: root.envLabel
                bgColor: root.bgColor
                borderColor: root.borderColor
                checkColor: root.checkColor
                bgOpacity: root.bgOpacity
                borderOpacity: root.borderOpacity
                borderWidth: root.borderWidth
                cornerRadius: root.cornerRadius
                badgeSize: root.badgeSize
                marginRight: root.marginRight
                marginBottom: root.marginBottom
                onFinished: Qt.quit()
            }
        }
    }
}
