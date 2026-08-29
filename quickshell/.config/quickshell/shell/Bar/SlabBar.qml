import QtQuick
import Quickshell
import "root:/Config"
import "slabs" as Rest
import "slabs/reveal" as Reveal

// The slabs arrangement: four detached surfaces on a transparent canvas.
//
// Nothing here is full width. The three anchored slabs sit clear of the screen
// edges by EDGE_MARGIN and the media slab appears beside the left one only when
// something is playing, so the bar's own outline changes through the day. That
// is the point of the profile, and it is also why this file owns `region`:
// everything the slabs do not cover has to stay click-through, or the desktop
// gains a large invisible pane across the top of every screen.
Item {
    id: root

    // Top edge or bottom edge -- see the note where Bar.qml sets it. Everything
    // below anchors against `edge`, so the whole arrangement mirrors rather than
    // being written twice.
    property bool growDown: true

    // The window's input mask. Bar.qml applies it; it is built here because
    // this is the only file that knows where the slabs ended up.
    //
    // Listed one slab at a time rather than as a bounding box: a box would
    // swallow the gaps between them, which is most of the width of the screen
    // and all of the point of a floating bar.
    readonly property Region region: Region {
        Region {
            item: leftSlab
        }

        Region {
            item: mediaSlab
        }

        Region {
            item: centerSlab
        }

        Region {
            item: rightSlab
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Sizing.edgeMargin
        anchors.top: root.growDown ? parent.top : undefined
        anchors.bottom: root.growDown ? undefined : parent.bottom
        anchors.topMargin: Sizing.edgeMargin
        anchors.bottomMargin: Sizing.edgeMargin
        spacing: Sizing.spacing

        Slab {
            id: leftSlab
            growDown: root.growDown
            names: Sizing.slabsLeft
            restProvider: root.restFor
            revealProvider: root.revealFor
        }

        // Its own slab rather than a section of the left one, so it can slide
        // in and out without the workspace ruler moving every time a track
        // starts. Slab hides itself when nothing inside it is visible, and
        // MediaRest is invisible when no player has anything to say.
        Slab {
            id: mediaSlab
            growDown: root.growDown
            names: Sizing.slabsMedia
            restProvider: root.restFor
            revealProvider: root.revealFor
        }
    }

    Slab {
        id: centerSlab

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: root.growDown ? parent.top : undefined
        anchors.bottom: root.growDown ? undefined : parent.bottom
        anchors.topMargin: Sizing.edgeMargin
        anchors.bottomMargin: Sizing.edgeMargin
        growDown: root.growDown
        names: Sizing.slabsCenter
        restProvider: root.restFor
        revealProvider: root.revealFor
    }

    Slab {
        id: rightSlab

        anchors.right: parent.right
        anchors.rightMargin: Sizing.edgeMargin
        anchors.top: root.growDown ? parent.top : undefined
        anchors.bottom: root.growDown ? undefined : parent.bottom
        anchors.topMargin: Sizing.edgeMargin
        anchors.bottomMargin: Sizing.edgeMargin
        growDown: root.growDown
        names: Sizing.slabsRight
        restProvider: root.restFor
        revealProvider: root.revealFor
    }

    // --- the vocabulary ------------------------------------------------------
    //
    // Same shape as Bar/BarLayout.qml's componentFor, including its rule about
    // unknown names: a typo renders as a visible placeholder carrying the name,
    // because waybar dropped unknown modules silently and that is how a typo in
    // a profile costs an afternoon.

    function restFor(name) {
        switch (name) {
        case "launcher":
            return cLauncher;
        case "workspaces":
            return cRuler;
        case "clock":
            return cClock;
        case "tray":
            return cTray;
        case "status":
            return cStatus;
        case "media":
            return cMedia;
        default:
            return cPending;
        }
    }

    // A section without a panel simply has none, and if every section in a slab
    // is like that the slab never opens -- Slab measures this rather than being
    // told about it.
    function revealFor(name) {
        switch (name) {
        case "workspaces":
            return cWindows;
        case "clock":
            return cCalendar;
        case "status":
            return cSystemDetail;
        case "media":
            return cMediaControls;
        default:
            return null;
        }
    }

    Component {
        id: cLauncher
        Rest.LauncherRest {}
    }

    Component {
        id: cRuler
        Rest.Ruler {}
    }

    Component {
        id: cClock
        Rest.ClockRest {}
    }

    Component {
        id: cTray
        Rest.TrayRest {}
    }

    Component {
        id: cStatus
        Rest.StatusRest {}
    }

    Component {
        id: cMedia
        Rest.MediaRest {}
    }

    Component {
        id: cWindows
        Reveal.Windows {}
    }

    Component {
        id: cCalendar
        Reveal.Calendar {}
    }

    Component {
        id: cSystemDetail
        Reveal.SystemDetail {}
    }

    Component {
        id: cMediaControls
        Reveal.MediaControls {}
    }

    // Not mapped. Shows the name, so the gap is legible on the bar instead of
    // being a hole you have to count sections to notice.
    Component {
        id: cPending

        Text {
            property string label: ""

            text: label
            color: Theme.outlineVariant
            font.family: Fonts.ui
            font.pointSize: Fonts.sizeSmall
        }
    }
}
