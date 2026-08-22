import Quickshell
import "root:/Config"
import "root:/Bar"

ShellRoot {
    Ipc {}

    // One bar per monitor. Bar.qml declares modelData as required and binds it
    // to `screen` itself, so Variants has nothing left to wire up here.
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
