import QtQuick
import "root:/Config"

// A keyboard drawn inside the lock screen.
//
// wvkbd cannot help here: a session lock hides every other surface, the
// on-screen keyboard included. So in tablet mode, where the hinge has turned
// the real keyboard off, this is the only way to type the password.
//
// Letters, a symbols page, one-shot shift (tap twice for caps lock). It types
// into `target`, a TextInput, and Enter fires its accepted().
Rectangle {
    id: root

    property Item target
    property bool shift: false
    property bool caps: false
    property bool symbols: false

    readonly property var letters: [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["SHIFT", "z", "x", "c", "v", "b", "n", "m", "BKSP"],
        ["SYM", "SPACE", "ENTER"]
    ]
    readonly property var syms: [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["@", "#", "$", "_", "&", "-", "+", "(", ")", "/"],
        ["SHIFT", "*", "\"", "'", ":", ";", "!", "?", "BKSP"],
        ["ABC", "SPACE", "ENTER"]
    ]
    readonly property var more: [
        ["~", "`", "|", "^", "=", "{", "}", "[", "]", "%"],
        ["<", ">", "\\", ",", ".", "€", "£", "¥", "°", "§"],
        ["SHIFT", "*", "\"", "'", ":", ";", "!", "?", "BKSP"],
        ["ABC", "SPACE", "ENTER"]
    ]
    readonly property var rows: symbols ? (shift ? more : syms) : letters

    readonly property real keyH: 54
    readonly property real gap: 7
    readonly property real unit: (width - 24 - gap * 9) / 10

    implicitHeight: rows.length * (keyH + gap) + 24 - gap
    radius: 18
    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.92)
    border.width: 1
    border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.35)

    function press(k) {
        if (!target)
            return;
        if (k === "SHIFT") {
            if (symbols) {
                shift = !shift;
            } else if (shift && !caps) {
                caps = true;
            } else {
                shift = !shift;
                caps = false;
            }
            return;
        }
        if (k === "SYM" || k === "ABC") {
            symbols = k === "SYM";
            shift = false;
            caps = false;
            return;
        }
        if (k === "BKSP") {
            const n = target.text.length;
            if (n > 0)
                target.remove(n - 1, n);
            return;
        }
        if (k === "ENTER") {
            target.accepted();
            return;
        }
        let ch = k === "SPACE" ? " " : k;
        if (!symbols && (shift || caps))
            ch = ch.toUpperCase();
        target.insert(target.text.length, ch);
        if (shift && !caps && !symbols)
            shift = false;
    }

    function label(k) {
        switch (k) {
        case "SHIFT":
            return symbols ? (shift ? "123" : "=\\<") : "\u{F0636}";
        case "BKSP":
            return "\u{F006E}";
        case "ENTER":
            return "\u{F0311}";
        case "SPACE":
            return "";
        case "SYM":
            return "?123";
        case "ABC":
            return "ABC";
        }
        return !symbols && (shift || caps) ? k.toUpperCase() : k;
    }

    function widthOf(k, row) {
        if (k === "SPACE")
            return unit * 6 + gap * 5;
        if (k === "ENTER" || k === "SYM" || k === "ABC")
            return unit * 2 + gap;
        if (k === "SHIFT" || k === "BKSP")
            return unit * 1.5 + gap / 2;
        return unit;
    }

    Column {
        x: 12
        y: 12
        spacing: root.gap

        Repeater {
            model: root.rows

            Row {
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.gap

                Repeater {
                    model: modelData

                    Rectangle {
                        id: key

                        required property string modelData
                        readonly property bool special: modelData.length > 1
                        readonly property bool lit: modelData === "SHIFT" && (root.shift || root.caps) || modelData === "ENTER"

                        width: root.widthOf(modelData)
                        height: root.keyH
                        radius: 10
                        color: tap.pressed ? Theme.primary : lit ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25) : special ? Theme.surfaceContainerHigh : Theme.surfaceContainer

                        Text {
                            anchors.centerIn: parent
                            text: root.label(key.modelData)
                            font.family: key.modelData === "BKSP" || key.modelData === "ENTER" || (key.modelData === "SHIFT" && !root.symbols) ? Fonts.symbols : Fonts.ui
                            font.pixelSize: key.special ? 18 : 22
                            color: tap.pressed ? Theme.onPrimary : key.lit ? Theme.primary : Theme.onSurface
                        }

                        // Caps lock: a bar under the shift glyph.
                        Rectangle {
                            visible: key.modelData === "SHIFT" && root.caps
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 8
                            width: 16
                            height: 2
                            color: Theme.primary
                        }

                        TapHandler {
                            id: tap
                            onTapped: root.press(key.modelData)
                        }
                    }
                }
            }
        }
    }
}
