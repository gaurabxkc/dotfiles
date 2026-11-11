import Quickshell
import Quickshell.Io
import "root:/Config"
import "root:/Services"

// What the outside world can ask of the bar.
//
//   qs -c shell ipc call bar signal <n>     a script's "I changed something"
//   qs -c shell ipc call theme reload       theme-set, after it rewrites state
Scope {
    IpcHandler {
        target: "bar"

        function signal(n: int): void {
            BarSignals.fired(n);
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
