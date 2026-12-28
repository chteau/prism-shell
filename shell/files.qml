//@ pragma AppId prism-files
import QtQuick
import Quickshell

// Prism's file manager, started by `prism files [folder]`.
ShellRoot {
    Binding { target: Quickshell; property: "watchFiles"; value: !!Quickshell.env("PRISM_DEV") }
    FilesWindow {}
}
