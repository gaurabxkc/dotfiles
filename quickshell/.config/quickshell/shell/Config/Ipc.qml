import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import "root:/Services"
import "root:/lib/Icons.js" as Icons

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

        function workspaces(): string {
            return Hyprland.workspaces.values.map(w => {
                const wins = w.toplevels.values.map(t => (t.lastIpcObject || {}).class || "?");
                return `${w.id}:${w.name} focused=${w.focused} fullscreen=${w.hasFullscreen} [${wins.join(" ")}]`;
            }).join("\n") || "(none tracked)";
        }

        function modules(): string {
            const wifiDevs = Networking.devices.values.filter(x => x.networks !== undefined);
            const net = wifiDevs.length ? wifiDevs[0].networks.values.filter(n => n.connected)[0] : null;
            const ad = Bluetooth.defaultAdapter;
            return [`volume   ${(Audio.volume * 100).toFixed(0)}%  muted=${Audio.muted}  sink=${Audio.sinkName}`,
                `mic      muted=${Audio.sourceMuted}`,
                `streams  ${Audio.streams.length}`,
                `bright   ${(Brightness.value * 100).toFixed(0)}%  (${Brightness.raw}/${Brightness.maximum})`,
                `wifi     enabled=${Networking.wifiEnabled}  ssid=${net ? net.name : "-"}  signal=${net ? (net.signalStrength * 100).toFixed(0) + "%" : "-"}`,
                `bt       adapter=${ad ? ad.enabled : "none"}  connected=${Bluetooth.devices.values.filter(d => d.connected).length}/${Bluetooth.devices.values.length}`,
                `tray     ${SystemTray.items.values.length} items: ${SystemTray.items.values.map(i => i.id).join(" ")}`,
                `mpris    ${Mpris.players.values.length} players`].join("\n");
        }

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
        target: "osd"

        function volume(): void {
            Osd.show(Icons.volume[2], Audio.volume, Theme.primary);
        }

        function state(): string {
            return `shown=${Osd.shown} ready=${Osd.ready} icon=${Osd.icon.codePointAt(0).toString(16)} value=${Osd.value.toFixed(2)}`;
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
