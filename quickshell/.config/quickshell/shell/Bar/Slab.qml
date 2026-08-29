import QtQuick
import "root:/Config"
import "root:/Widgets"

// One floating slab: a rest row, and a detail panel it grows into.
//
// This replaces Capsule for the slabs profile, and the difference is not
// cosmetic. A Capsule is one module; a Slab is a SURFACE that several sections
// share, separated by hairlines rather than by gaps. So the padding belongs to
// the slab and the sections inside get none -- the same split Widgets/StatItem
// documents for group capsules, one level up.
//
// A section is a name from the profile. It contributes a rest-row item and,
// optionally, a reveal panel; both come from the providers the bar passes in.
// That is what keeps the reveal profile-driven: move `status` to another slab
// in bars/slabs.sh and its detail panel moves with it, because the panel is
// attached to the section rather than to the slab's position on screen.
//
// Hover opens it and nothing else does. There is deliberately no pin-on-tap:
// the sections own their clicks -- the tray activates an item, the clock flips
// to the date, the status cluster opens the control centre -- and a slab-wide
// TapHandler would fire alongside every one of them. Widgets/Drawer.qml has a
// `pinOnTap` switch for the same reason and all three of its users turn it off.
//
// --- the `present` protocol ---------------------------------------------------
//
// A section that is only sometimes on the bar -- the tray with nothing in it,
// media with nothing playing -- declares `property bool present`. This slab
// reads THAT, never the section's `visible`, and the distinction is load
// bearing: Qt propagates visibility down, so an item inside a hidden slab
// reports visible == false regardless of what it wanted. Deriving the slab's
// own visibility from its children's `visible` therefore latches -- the slab
// hides once at startup and can never see a reason to come back. `present` is a
// plain bool nothing inherits, so it stays true underneath a hidden slab and
// the slab can tell the difference between "empty" and "not drawn".
//
// A section with no `present` property is always present.
Rectangle {
    id: root

    property var names: []

    // Which side the rest row sits on, and therefore which way the panel opens.
    // The bar hangs off the bottom edge whenever this shell is not the primary
    // one, and a panel that still grew downward would open off the screen.
    property bool growDown: true

    // function(name) -> Component. Passed in rather than switched on here, so
    // Slab stays the geometry and SlabBar stays the vocabulary.
    property var restProvider: null
    property var revealProvider: null

    // Bumped whenever a section loads or changes its mind about being present.
    // Read only to force the bindings below to re-evaluate; the value is noise.
    property int tick: 0

    readonly property bool populated: anyPresent(restRep, tick)
    readonly property bool hasReveal: anyPresent(revealRep, tick)
    readonly property bool open: hovering && hasReveal

    // A slab with nothing in it is not an empty slab, it is no slab. Zero-sized
    // as well as hidden, because the window's input mask is built from these
    // rectangles and a hidden-but-sized slab leaves a patch of desktop that
    // swallows clicks for no visible reason.
    visible: populated

    // Hover with a close delay, for the reason Widgets/Drawer.qml documents:
    // without it, a moment outside the surface -- crossing the seam, or the
    // pointer leaving during the grow animation -- snaps it shut under the
    // pointer. The rest row and the reveal share one HoverHandler because they
    // share one Rectangle, so only the leaving edge needs this.
    property bool hovering: false

    HoverHandler {
        id: hover
        onHoveredChanged: {
            if (hovered) {
                closeTimer.stop();
                root.hovering = true;
            } else {
                closeTimer.restart();
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 180
        onTriggered: root.hovering = false
    }

    radius: Sizing.slabRadius
    color: root.hovering ? Theme.surfaceContainerHigh : Theme.surfaceContainer

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    // The slab grows both ways: down into the reveal, and wide enough to hold
    // it. Anchoring does the rest -- the left slab grows rightward, the right
    // slab leftward, the centre one symmetrically about its own centre.
    implicitWidth: !populated ? 0 : Math.max(restRow.implicitWidth, root.open ? revealItems.implicitWidth : 0) + Sizing.slabPaddingH * 2
    implicitHeight: !populated ? 0 : Sizing.height + revealBox.height

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutCubic
        }
    }

    // --- section bookkeeping -------------------------------------------------

    function presentAt(rep, i) {
        if (root.names[i] === "|")
            return false;
        const cell = rep.itemAt(i);
        if (!cell || !cell.item)
            return false;
        const p = cell.item.present;
        return p === undefined ? true : p;
    }

    // `tick` is never read in the body. It is a parameter so that the BINDING
    // reads it, which is the only way a call into a function registers a
    // dependency on it -- a read inside the body is invisible to the engine.
    function anyPresent(rep, tick) {
        for (let k = 0; k < root.names.length; k++)
            if (presentAt(rep, k))
                return true;
        return false;
    }

    // A rule earns its place only between two things that are both on screen.
    // A leading or trailing one is a hairline against the slab's own edge.
    function dividerNeeded(i, tick) {
        let before = false;
        for (let k = 0; k < i; k++)
            if (presentAt(restRep, k))
                before = true;
        let after = false;
        for (let k = i + 1; k < root.names.length; k++)
            if (presentAt(restRep, k))
                after = true;
        return before && after;
    }

    // --- rest row ------------------------------------------------------------

    Row {
        id: restRow

        anchors.left: parent.left
        anchors.leftMargin: Sizing.slabPaddingH
        anchors.top: root.growDown ? parent.top : undefined
        anchors.bottom: root.growDown ? undefined : parent.bottom
        height: Sizing.height
        spacing: 10

        Repeater {
            id: restRep
            model: root.names

            Loader {
                id: cell

                required property int index
                required property var modelData
                readonly property bool isDivider: modelData === "|"

                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                height: isDivider ? Sizing.height : implicitHeight
                sourceComponent: isDivider ? cDivider : (root.restProvider ? root.restProvider(modelData) : null)

                // A Row skips invisible children, but a Loader is visible even
                // when the thing it loaded is not -- and it still reports that
                // thing's implicitWidth. Without this a hidden section leaves a
                // hole the width of the section that is not there.
                visible: isDivider ? root.dividerNeeded(index, root.tick) : root.presentAt(restRep, index)

                // Only the placeholder wants to know which name it stood in for,
                // exactly as in Bar/BarLayout.qml.
                onLoaded: {
                    if (item && item.label !== undefined)
                        item.label = modelData;
                    root.tick++;
                }

                Connections {
                    target: cell.item
                    ignoreUnknownSignals: true
                    function onPresentChanged() {
                        root.tick++;
                    }
                }
            }
        }
    }

    Component {
        id: cDivider
        Divider {}
    }

    // --- reveal --------------------------------------------------------------

    Item {
        id: revealBox

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: root.growDown ? restRow.bottom : undefined
        anchors.bottom: root.growDown ? undefined : restRow.top
        clip: true

        // The rule and the padding are chrome, so they are measured separately
        // from the content -- otherwise a slab whose sections have no reveal at
        // all still reports a non-zero height and claims it can open onto a 1px
        // line and some whitespace.
        readonly property int gap: 10
        readonly property int tailPad: 12
        readonly property int chrome: 1 + gap + tailPad

        // 0 -> full, capped at what the profile said the window is tall enough
        // for. A reveal past REVEAL_MAX would be drawn outside the bar window
        // and clipped by the compositor instead, with nothing to say why.
        height: root.open ? Math.min(revealItems.implicitHeight + chrome, Sizing.revealMax) : 0

        Behavior on height {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        // The rule between the rest row and the panel. Horizontal, unlike the
        // section dividers, so the two read as the same rule turned ninety
        // degrees rather than as two different treatments. It stays against the
        // rest row whichever way the slab opens, which is why it is anchored
        // here rather than being the first child of a Column.
        Rectangle {
            id: rule

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Sizing.slabPaddingH
            anchors.rightMargin: Sizing.slabPaddingH
            anchors.top: root.growDown ? parent.top : undefined
            anchors.bottom: root.growDown ? undefined : parent.bottom
            height: 1
            color: Theme.outlineVariant
        }

        Column {
            id: revealItems

            anchors.left: parent.left
            anchors.leftMargin: Sizing.slabPaddingH
            anchors.top: root.growDown ? rule.bottom : undefined
            anchors.bottom: root.growDown ? undefined : rule.top
            anchors.topMargin: revealBox.gap
            anchors.bottomMargin: revealBox.gap
            spacing: 10

            Repeater {
                id: revealRep
                model: root.names

                Loader {
                    id: revealCell

                    required property int index
                    required property var modelData

                    sourceComponent: modelData === "|" || !root.revealProvider ? null : root.revealProvider(modelData)

                    // As in the rest row: a Column skips invisible children, but
                    // a Loader is visible even when its content is not.
                    visible: root.presentAt(revealRep, index)

                    onLoaded: root.tick++

                    Connections {
                        target: revealCell.item
                        ignoreUnknownSignals: true
                        function onPresentChanged() {
                            root.tick++;
                        }
                    }
                }
            }
        }
    }
}
