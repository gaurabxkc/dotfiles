import Quickshell
import Quickshell.Io

// The shell's external control surface: `qs -c shell ipc call <target> <fn>`.
//
// theme.reload() is the one that matters today. theme-set's reload_all() calls
// it after every switch, and it is not redundant with FileView.watchChanges --
// see the note in Theme.qml about atomic_write replacing the inode.
Scope {
    IpcHandler {
        target: "theme"

        function reload(): void {
            Theme.reload();
        }

        function current(): string {
            return Theme.state.THEME + " / " + Theme.state.BAR + " / " + Theme.state.FONT;
        }
    }
}
