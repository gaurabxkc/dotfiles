//@ pragma Env QSG_RHI_BACKEND=vulkan
//@ pragma Env QSG_DISTANCEFIELD_ANTIALIASING=gray
//@ pragma IconTheme Adwaita
import QtQuick
import Quickshell
import Quickshell.Wayland
import "root:/Config"
import "root:/Services"
import "root:/Bar"
import "root:/Notifications"
import "root:/Panel"
import "root:/Picker"
import "root:/Osd"
import "root:/Wallpaper"
import "root:/Gallery"
import "root:/Polkit"
import "root:/Touch"

// Two settings the bar depends on, both found by comparing captures:
//
//   greyscale text   Qt's default is subpixel antialiasing, which puts colour
//                    fringes on every glyph; GTK drew waybar in greyscale.
//   IconTheme        tray icons must come from the theme GTK uses (Adwaita,
//                    gtk-3.0/settings.ini). Left alone, Qt takes qt6ct's
//                    Papirus-Dark and every tray icon changes.
//
// The shell, as far as the migration has got.
//
// Stage 4: the bar, its tooltips, the notification daemon, the toasts and the
// control centre. The launcher and menus are still rofi's; the August code
// for them (Launcher/, Menus/, Ipc/) stays on disk unloaded until stage 5.
ShellRoot {
    BarIpc {
        wallpapers: walls
    }

    Shortcuts {}

    // The wallpaper, on the background layer (replacing awww-daemon).
    Variants {
        id: walls
        model: Quickshell.screens

        WallpaperWindow {}
    }

    // One bar per monitor. Bar.qml declares modelData as required and binds it
    // to `screen` itself, so Variants has nothing left to wire up here.
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Variants {
        model: Quickshell.screens

        TooltipWindow {}
    }

    // Stage 4: notifications and the control centre, on the focused screen.
    Toasts {
        modelData: Quickshell.screens[0]
    }

    Centre {
        modelData: Quickshell.screens[0]
    }

    // The admin-password dialog: the session's polkit agent. Registers only
    // while hyprpolkitagent is not running (one agent per session).
    PolkitDialog {}

    // The theme and wallpaper carousels.
    // Built when opened and released a moment after closing, like the
    // launcher below: a full-screen window's buffers are ~25 MB to keep
    // around for something used a few times a day.
    LazyLoader {
        active: Gallery.open || galleryHold.running
        GalleryWindow {
            modelData: Quickshell.screens[0]
        }
    }
    Timer {
        id: galleryHold
        interval: 600
    }
    Connections {
        target: Gallery
        function onOpenChanged() {
            if (!Gallery.open)
                galleryHold.restart();
        }
    }

    // Tablet mode: edge swipes, and the keyboard's dismiss handle.
    EdgeSwipes {
        modelData: Quickshell.screens[0]
    }
    // The overview: workspaces and live windows (bottom-edge swipe).
    LazyLoader {
        active: Overview.open || overviewHold.running
        OverviewWindow {
            modelData: Quickshell.screens[0]
        }
    }
    Timer {
        id: overviewHold
        interval: 600
    }
    Connections {
        target: Overview
        function onOpenChanged() {
            if (!Overview.open)
                overviewHold.restart();
        }
    }
    LazyLoader {
        active: Osk.shown
        OskHandle {
            modelData: Quickshell.screens[0]
        }
    }

    // The volume / brightness / mic / power-profile pop-up.
    OsdWindow {
        modelData: Quickshell.screens[0]
    }

    // Stage 5: the launcher and every menu.
    LazyLoader {
        active: Picker.open || pickerHold.running
        PickerWindow {
            modelData: Quickshell.screens[0]
        }
    }
    // Kept for the closing animation, and a little longer so a menu chain
    // (desk-menu into a submenu) reuses the window instead of rebuilding it.
    Timer {
        id: pickerHold
        interval: 1500
    }
    Connections {
        target: Picker
        function onOpenChanged() {
            if (!Picker.open)
                pickerHold.restart();
        }
    }

    // Preview only: a flat strip under the live waybar, matching the one the
    // preview bar paints under itself, so both capture over the same colour.
    Variants {
        model: Shell.preview ? Quickshell.screens : []

        PanelWindow {
            required property var modelData
            screen: modelData

            WlrLayershell.namespace: "quickshell:compare-backdrop"
            WlrLayershell.layer: WlrLayer.Bottom
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: Sizing.height
            exclusionMode: ExclusionMode.Ignore
            color: "#000000"
        }
    }
}
