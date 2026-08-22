import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// The lock screen. A SEPARATE CONFIG AND A SEPARATE PROCESS from the bar, and
// that is not a stylistic choice.
//
// Upstream: if the WlSessionLock is destroyed, or quickshell exits, without
// setting `locked` back to false, a conformant compositor leaves the screen
// locked and painted a solid colour. Quickshell hot-reloads on file save. So if
// the lock lived in the shell config, editing any bar module while the screen
// was locked would destroy the lock object and hard-lock the machine. Running
// it as its own config removes that entirely.
//
// Lifecycle: the process starts locked and exits when it unlocks. hypridle's
// lock path launches it exactly as it launched hyprlock.
ShellRoot {
    id: root

    property bool authEnabled: true

    WlSessionLock {
        id: session

        locked: true

        WlSessionLockSurface {
            LockSurface {
                anchors.fill: parent
                authEnabled: root.authEnabled
                onUnlocked: session.locked = false
            }
        }
    }

    // THE PARACHUTE.
    //
    // Built and verified before a single line of PAM code, and reachable from a
    // TTY while the screen is locked:
    //
    //   qs -c lock ipc call lock unlock
    //
    // Verify from a spare TTY BEFORE trusting this locker, with
    // XDG_RUNTIME_DIR and WAYLAND_DISPLAY exported. `pkill -f 'qs -c lock'` is
    // the blunt fallback behind it.
    IpcHandler {
        target: "lock"

        function unlock(): string {
            session.locked = false;
            return "unlocked";
        }

        function status(): string {
            return `locked=${session.locked} secure=${session.secure} auth=${root.authEnabled}`;
        }
    }

    // Quitting only once the compositor has confirmed the surface is gone.
    // Exiting while still locked is the failure mode this whole file is
    // arranged to avoid.
    Connections {
        target: session

        function onLockedChanged() {
            if (!session.locked)
                quitTimer.start();
        }
    }

    Timer {
        id: quitTimer
        interval: 250
        onTriggered: Qt.quit()
    }
}
