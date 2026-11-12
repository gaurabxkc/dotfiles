//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"

// Design-kit previews: the same pieces of the shell drawn in three
// directions, over the real wallpaper and in the live palette.
//
//   qs -c kit        click anywhere or press Escape to close
ShellRoot {
    PanelWindow {
        id: win

        WlrLayershell.namespace: "quickshell:kit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "black"

        Image {
            anchors.fill: parent
            source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
            fillMode: Image.PreserveAspectCrop
        }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()
        }

        TapHandler {
            onTapped: Qt.quit()
        }

        Specimen {
            anchors.centerIn: parent
            scale: 1.25
            kit: Kit {
                name: "Chosen: C with B's corners"
                blurb: "Segoe UI · corners 6/10/14 · near-solid, outlined, shadowed · accent-bar selection"
                font: "Segoe UI Variable Static Text"; weight: 400
                small: 12; body: 13.5; title: 16
                rSmall: 6; rMedium: 10; rLarge: 14
                surfaceAlpha: 0.94; outline: true; shadow: true
                select: "bar"; gap: 10
            }
        }
    }
}
