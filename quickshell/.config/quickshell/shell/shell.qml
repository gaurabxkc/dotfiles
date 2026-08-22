import Quickshell
import "root:/Config"
import "root:/Ipc"
import "root:/Bar"
import "root:/Osd"
import "root:/Panel"
import "root:/Notifications"
import "root:/Launcher"
import "root:/Menus"

ShellRoot {
    Ipc {}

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

    // One OSD per monitor, so feedback appears on the screen being used.
    Variants {
        model: Quickshell.screens

        Osd {}
    }

    Variants {
        model: Quickshell.screens

        PopupStack {}
    }

    Variants {
        model: Quickshell.screens

        ControlCenter {}
    }

    Variants {
        model: Quickshell.screens

        LauncherWindow {}
    }

    Variants {
        model: Quickshell.screens

        CarouselPicker {}
    }
}
