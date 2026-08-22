import QtQuick
import "root:/Services"
import "root:/Widgets"

// A view onto Services/Launcher. One per monitor; the controller owns the
// state, so every screen agrees about what is open.
Picker {
    items: Launcher.items
    placeholder: Launcher.placeholder
    title: Launcher.placeholder
    open: Launcher.open

    onAccepted: Launcher.close()
    onDismissed: Launcher.pop()
    onSubmitted: text => Launcher.runLiteral(text)
}
