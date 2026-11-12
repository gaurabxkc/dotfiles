import Quickshell
import Quickshell.Io
import "root:/Config"
import "root:/Services"

// What the outside world can ask of the bar.
//
//   qs -c shell ipc call bar signal <n>     a script's "I changed something"
//   qs -c shell ipc call theme reload       theme-set, after it rewrites state
//   qs -c shell ipc call panel toggle       SUPER+A, the bell
//   qs -c shell ipc call notifs dnd         toggle Do Not Disturb; prints it
Scope {
    IpcHandler {
        target: "bar"

        function signal(n: int): void {
            BarSignals.fired(n);
        }
    }

    IpcHandler {
        target: "panel"

        function toggle(): void {
            Panel.toggle();
        }
        function open(): void {
            Panel.open = true;
        }
        function close(): void {
            Panel.open = false;
        }
    }

    IpcHandler {
        target: "notifs"

        function dnd(): bool {
            Notifs.dnd = !Notifs.dnd;
            return Notifs.dnd;
        }
        function dndOn(): void {
            Notifs.dnd = true;
        }
        function dndOff(): void {
            Notifs.dnd = false;
        }
        function count(): int {
            return Notifs.count;
        }
        function clear(): void {
            Notifs.clearAll();
        }
    }

    IpcHandler {
        target: "theme"

        function reload(): void {
            Theme.reload();
        }

        function current(): string {
            return Theme.name;
        }
    }
}
