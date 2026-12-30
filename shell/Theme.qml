pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property color text: "#e4e6f4"
    readonly property color dim: "#9a9fb8"
    readonly property color faint: "#1affffff"
    readonly property color blue: look.accents?.[1] ?? "#89b4fa"
    readonly property color mauve: look.accents?.[0] ?? "#cba6f7"
    readonly property color pink: look.accents?.[2] ?? "#f5c2e7"
    readonly property string icons: iconFont.name
    FontLoader { id: iconFont; source: Quickshell.shellPath("fonts/icons.ttf") }

    property bool ripple: true
    property bool living: true
    property bool mono: false // app icons without their colours
    readonly property string art: "file://" + Quickshell.shellPath("../session/icons/Prism" + (mono ? "-Mono" : "") + "/256x256/")
    FileView {
        path: Quickshell.env("HOME") + "/.config/prism/effects.json"
        watchChanges: true; blockLoading: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { const on = JSON.parse(text()); root.ripple = on.ripple ?? true; root.living = on.living ?? true; root.mono = on.mono ?? false } catch (e) {} }
    }

    // Written by the `wallpaper` helper; without it, what `prism start` found.
    property var look: ({})
    readonly property string sharp: look.sharp ?? Quickshell.env("PRISM_WALLPAPER_SHARP") ?? ""
    readonly property string sharpUrl: "file://" + sharp.split("/").map(encodeURIComponent).join("/")
    readonly property string blurredUrl: "file://" + Quickshell.env("PRISM_WALLPAPER") + "?" + (look.stamp ?? 0)
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/prism/look.json"
        watchChanges: true; blockLoading: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.look = JSON.parse(text()) } catch (e) {} }
    }
}
