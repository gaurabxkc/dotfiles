import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "root:/Services"

// The shell's external control surface: `qs -c shell ipc call <target> <fn>`.
//
// theme.reload() is the one that matters today. theme-set's reload_all() calls
// it after every switch, and it is not redundant with FileView.watchChanges --
// see the note in Theme.qml about atomic_write replacing the inode.
Scope {
    // A read-only window into the service singletons. QML's failure mode is a
    // blank rectangle rather than a stack trace, so being able to ask the shell
    // what it currently believes is the difference between "the module works"
    // and "the module drew something".
    IpcHandler {
        target: "debug"

        function stats(): string {
            const b = UPower.displayDevice;
            return [`cpu      ${(SysStat.cpu * 100).toFixed(1)}%`,
                `memory   ${(SysStat.memory * 100).toFixed(1)}%  (${SysStat.memoryText})`,
                `disk     ${(SysStat.disk * 100).toFixed(1)}%  (${SysStat.diskText})`,
                `temp     ${SysStat.temperature}C  critical=${SysStat.temperatureCritical}`,
                `battery  ${b ? (b.percentage * 100).toFixed(0) + "%" : "no device"}` +
                    `  state=${b ? b.state : "-"}  laptop=${b ? b.isLaptopBattery : "-"}`].join("\n");
        }
    }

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
