import QtQuick
import QtQuick.Effects
import "root:/Config"

// Every piece of the shell, drawn in one kit.
Item {
    id: root

    required property var kit
    readonly property var k: kit

    width: 500
    height: col.implicitHeight

    function a(c, al) {
        return Qt.rgba(c.r, c.g, c.b, al);
    }
    readonly property color s0: a(Theme.surface, k.surfaceAlpha)
    readonly property color s1: a(Theme.surfaceContainer, k.surfaceAlpha)
    readonly property color s2: a(Theme.surfaceContainerHigh, Math.min(1, k.surfaceAlpha + 0.05))
    readonly property color s3: Theme.surfaceContainerHighest
    readonly property color line: a(Theme.outline, 0.35)
    readonly property color dim: Theme.outlineVariant

    // A surface in this kit: colour, corner, optional outline and shadow.
    component Surf: Rectangle {
        property real r: root.k.rMedium
        radius: r
        border.width: root.k.outline ? 1 : 0
        border.color: root.line
        layer.enabled: root.k.shadow
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.45)
            shadowBlur: 0.6
            shadowVerticalOffset: 3
        }
    }

    // A row in a list, selected or not, in the kit's selection style.
    component Row_: Item {
        id: rw
        property string label
        property string glyph
        property string hint
        property bool sel: false
        property real h: 36
        width: parent ? parent.width : 0
        height: h
        Rectangle {
            anchors.fill: parent
            radius: root.k.rSmall
            visible: rw.sel
            color: root.k.select === "fill" ? Theme.primary : root.k.select === "tint" ? root.a(Theme.primary, 0.18) : root.s3
        }
        Rectangle {
            visible: rw.sel && root.k.select === "bar"
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: parent.height - 16
            radius: 1.5
            color: Theme.primary
        }
        readonly property color ink: !sel ? Theme.onSurface : root.k.select === "fill" ? Theme.onPrimary : root.k.select === "tint" ? Theme.primary : Theme.onSurface
        Text {
            id: g
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: rw.glyph
            font.family: "Symbols Nerd Font"
            font.pixelSize: root.k.body + 2
            color: rw.sel ? rw.ink : root.k.select === "fill" ? Theme.onSurface : Theme.primary
            renderType: Text.QtRendering
        }
        T {
            kit: root.k
            x: rw.glyph ? 42 : 14
            anchors.verticalCenter: parent.verticalCenter
            text: rw.label
            color: rw.ink
        }
        T {
            kit: root.k
            visible: rw.hint !== ""
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: rw.hint
            size: root.k.small
            w: 400
            color: rw.sel ? rw.ink : root.dim
        }
    }

    Column {
        id: col
        width: root.width
        spacing: 14

        // --- header ---------------------------------------------------------
        Column {
            spacing: 2
            T {
                kit: root.k
                text: root.k.name
                size: 20
                w: 600
            }
            T {
                kit: root.k
                text: root.k.blurb
                size: root.k.small
                w: 400
                color: root.dim
            }
        }

        // --- bar -------------------------------------------------------------
        Row {
            spacing: 4
            height: 30

            component Chip: Surf {
                default property alias content: inner.data
                height: 30
                width: inner.implicitWidth + 20
                r: root.k.rMedium * 0.72
                color: root.s1
                Row {
                    id: inner
                    anchors.centerIn: parent
                    spacing: 6
                }
            }

            Chip {
                Text { text: "\u{F303}"; font.family: "Symbols Nerd Font"; font.pixelSize: 13; color: Theme.primary; renderType: Text.QtRendering }
            }
            Chip {
                Repeater {
                    model: ["1", "\u{F018D}", "3", "4", "5"]
                    Rectangle {
                        required property string modelData
                        required property int index
                        width: index === 1 ? 34 : 22
                        height: 22
                        radius: root.k.rSmall * 0.8
                        anchors.verticalCenter: parent.verticalCenter
                        color: index === 1 ? (root.k.select === "fill" ? Theme.primary : root.k.select === "tint" ? root.a(Theme.primary, 0.22) : root.s3) : "transparent"
                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.family: parent.index === 1 ? "Symbols Nerd Font" : root.k.font
                            font.pixelSize: root.k.body - 1
                            color: parent.index === 1 ? (root.k.select === "fill" ? Theme.onPrimary : Theme.primary) : root.dim
                            renderType: Text.QtRendering
                        }
                    }
                }
            }
            Chip {
                Text { text: "\u{F00F1}"; font.family: "Symbols Nerd Font"; font.pixelSize: 12; color: Theme.onSurface; anchors.verticalCenter: parent.verticalCenter; renderType: Text.QtRendering }
                T { kit: root.k; text: "21.45"; anchors.verticalCenter: parent.verticalCenter }
            }
            Chip {
                Text { text: "\u{F0EE0}"; font.family: "Symbols Nerd Font"; font.pixelSize: 12; color: Theme.onSurface; anchors.verticalCenter: parent.verticalCenter; renderType: Text.QtRendering }
                T { kit: root.k; text: "12%"; anchors.verticalCenter: parent.verticalCenter }
            }
            Chip {
                Text { text: "\u{F0080}"; font.family: "Symbols Nerd Font"; font.pixelSize: 12; color: Theme.onSurface; anchors.verticalCenter: parent.verticalCenter; renderType: Text.QtRendering }
                T { kit: root.k; text: "64%"; anchors.verticalCenter: parent.verticalCenter }
            }
            Chip {
                Text { text: "\u{F116B}"; font.family: "Symbols Nerd Font"; font.pixelSize: 12; color: Theme.warning; renderType: Text.QtRendering }
            }
        }

        // --- launcher --------------------------------------------------------
        Surf {
            width: root.width
            height: launcher.implicitHeight + 16
            r: root.k.rLarge
            color: root.s0
            Column {
                id: launcher
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 4
                Surf {
                    width: parent.width
                    height: 40
                    r: root.k.rLarge - 8
                    color: root.s1
                    border.width: 0
                    layer.enabled: false
                    Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; font.family: "Symbols Nerd Font"; font.pixelSize: 15; color: root.dim; renderType: Text.QtRendering }
                    T { kit: root.k; x: 40; anchors.verticalCenter: parent.verticalCenter; text: "fire"; size: root.k.title; w: 400 }
                }
                Item { width: 1; height: 2 }
                Row_ { label: "Firefox Developer Edition"; glyph: "\u{F0239}"; sel: true; hint: "Web Browser" }
                Row_ { label: "Brave"; glyph: "\u{F0618}"; hint: "Web Browser" }
                Row_ { label: "Wi-Fi"; glyph: "\u{F05A9}"; hint: "SUPER + ALT + N" }
                Row_ { label: "Lock"; glyph: "\u{F033E}"; hint: "SUPER + ALT + L" }
            }
        }

        Row {
            spacing: 14

            // --- control centre excerpt --------------------------------------
            Surf {
                width: 290
                height: cc.implicitHeight + 24
                r: root.k.rLarge
                color: root.s0
                Column {
                    id: cc
                    x: 12
                    y: 12
                    width: parent.width - 24
                    spacing: root.k.gap

                    Item {
                        width: parent.width
                        height: 28
                        T { kit: root.k; anchors.verticalCenter: parent.verticalCenter; x: 4; text: "Notifications"; size: root.k.title; w: 600 }
                        Surf {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: clr.implicitWidth + 18
                            height: 26
                            r: root.k.rSmall
                            color: root.s2
                            layer.enabled: false
                            T { id: clr; kit: root.k; anchors.centerIn: parent; text: "Clear"; size: root.k.small }
                        }
                    }

                    Row {
                        spacing: root.k.gap
                        Repeater {
                            model: ["\u{F05A9}", "\u{F00AF}", "\u{F001D}", "\u{F06E8}"]
                            Surf {
                                required property string modelData
                                required property int index
                                width: (cc.width - 3 * root.k.gap) / 4
                                height: 44
                                r: root.k.rMedium
                                layer.enabled: false
                                color: index < 2 ? (root.k.select === "tint" ? root.a(Theme.primary, 0.22) : root.k.select === "bar" ? root.s3 : Theme.primary) : root.s1
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    font.family: "Symbols Nerd Font"
                                    font.pixelSize: 17
                                    color: parent.index < 2 ? (root.k.select === "fill" ? Theme.onPrimary : Theme.primary) : Theme.onSurface
                                    renderType: Text.QtRendering
                                }
                            }
                        }
                    }

                    Surf {
                        width: parent.width
                        height: 40
                        r: root.k.rMedium
                        color: root.s1
                        layer.enabled: false
                        Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: "\u{F057E}"; font.family: "Symbols Nerd Font"; font.pixelSize: 15; color: Theme.onSurface; renderType: Text.QtRendering }
                        Rectangle { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 52; height: 6; radius: 3; color: root.s3
                            Rectangle { width: parent.width * 0.68; height: 6; radius: 3; color: Theme.primary }
                            Rectangle { x: parent.width * 0.68 - 7; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: Theme.onSurface }
                        }
                    }

                    Surf {
                        width: parent.width
                        height: 64
                        r: root.k.rMedium
                        color: root.s1
                        layer.enabled: false
                        Column {
                            x: 12; y: 11; spacing: 3
                            Row {
                                spacing: 6
                                T { kit: root.k; text: "Locking soon"; w: 600 }
                                T { kit: root.k; text: "· 2 min"; size: root.k.small; w: 400; color: root.dim }
                            }
                            T { kit: root.k; text: "Screen locks in 1 minute"; size: root.k.small + 0.5; w: 400; color: Theme.onSurfaceVariant }
                        }
                    }
                }
            }

            Column {
                spacing: 14

                // --- toast ------------------------------------------------
                Surf {
                    width: 196
                    height: 70
                    r: root.k.rMedium
                    color: root.s0
                    Column {
                        x: 12; y: 10; spacing: 6
                        Row {
                            spacing: 8
                            Text { text: "\u{F057E}"; font.family: "Symbols Nerd Font"; font.pixelSize: 15; color: Theme.onSurface; renderType: Text.QtRendering }
                            T { kit: root.k; text: "Volume  70%"; w: 600 }
                        }
                        Rectangle { width: 172; height: 5; radius: 2.5; color: root.s3
                            Rectangle { width: parent.width * 0.7; height: 5; radius: 2.5; color: Theme.primary }
                        }
                    }
                }

                // --- tray menu / tooltip ---------------------------------
                Surf {
                    width: 196
                    height: tm.implicitHeight + 12
                    r: root.k.rMedium
                    color: root.s0
                    Column {
                        id: tm
                        x: 6; y: 6
                        width: parent.width - 12
                        Row_ { label: "Open Stremio"; h: 30; sel: true }
                        Row_ { label: "Disconnect"; h: 30 }
                        Rectangle { width: parent.width - 20; x: 10; height: 1; color: root.line }
                        Row_ { label: "Quit"; h: 30 }
                    }
                }

                Surf {
                    width: tip.implicitWidth + 20
                    height: 30
                    r: root.k.rSmall
                    color: root.s0
                    T { id: tip; kit: root.k; anchors.centerIn: parent; text: "Empty in 3 h 46 min"; size: root.k.small; w: 400 }
                }
            }
        }
    }
}
