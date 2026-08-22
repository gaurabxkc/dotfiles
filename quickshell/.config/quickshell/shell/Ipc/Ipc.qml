import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import "root:/Config"
import "root:/Services"
import "root:/lib/Icons.js" as Icons

// The shell's external control surface: `qs -c shell ipc call <target> <fn>`.
//
// theme.reload() is the one that matters today. theme-set's reload_all() calls
// it after every switch, and it is not redundant with FileView.watchChanges --
// see the note in Theme.qml about atomic_write replacing the inode.
Scope {
    // Forces Keybinds to instantiate at startup. A Quickshell singleton does
    // not exist until something BINDS to it, and every consumer of this one
    // asks imperatively -- so without this the map is empty on first use.
    readonly property var keybindMap: Keybinds.byCommand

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

        function tip(x: real, body: string): string {
            Tooltip.preview(x, body);
            return "shown";
        }

        function tipoff(): string {
            Tooltip.owner = null;
            Tooltip.text = "";
            return "hidden";
        }

        function binds(): string {
            const out = [];
            for (const k in Keybinds.byCommand) {
                if (k.indexOf("ipc") === -1)
                    out.push(`${Keybinds.byCommand[k].padEnd(22)} ${k}`);
            }
            out.sort();
            return out.join("\n");
        }

        function apphints(): string {
            const out = [];
            for (const i of Launcher.items)
                if (i.hint)
                    out.push(`${i.hint.padEnd(14)} ${i.label}`);
            return out.length ? out.join("\n") : "(no items carry a hint)";
        }

        function tooltip(): string {
            return `shown=${Tooltip.shown} owner=${Tooltip.owner} x=${Tooltip.anchorX} text=${JSON.stringify(Tooltip.text)}`;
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
        target: "launcher"

        function drun(): void {
            Launcher.drun();
        }

        function run(): void {
            Launcher.run();
        }

        function clip(): void {
            Launcher.clip();
        }

        function close(): void {
            Launcher.close();
        }

        function count(): string {
            return `apps=${Launcher.applications.length} items=${Launcher.items.length} open=${Launcher.open} mode=${Launcher.mode}`;
        }
    }

    // Every rofi menu the setup had, by name.
    IpcHandler {
        target: "menu"

        function open(name: string): string {
            switch (name) {
            case "power":
                Launcher.power();
                break;
            case "theme":
                Preview.themes();
                break;
            case "bar":
                Launcher.bars();
                break;
            case "launcher":
                Launcher.launchers();
                break;
            case "panel":
                Launcher.panels();
                break;
            case "prompt":
                Launcher.prompts();
                break;
            case "font":
                Launcher.fonts();
                break;
            case "wallpaper":
                Preview.wallpapers();
                break;
            case "desk":
                Launcher.desk();
                break;
            case "wifi":
                Launcher.wifi();
                break;
            case "bluetooth":
                Launcher.bluetooth();
                break;
            case "audio":
                Launcher.audio();
                break;
            case "displays":
                Launcher.displays();
                break;
            default:
                return "unknown menu: " + name;
            }
            return "opened " + name;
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

        function dnd(): bool {
            Notifs.dnd = !Notifs.dnd;
            return Notifs.dnd;
        }
    }

    // The notification server is off until this is called, so the panel can be
    // built and reviewed while swaync is still the live daemon. Turning it on
    // requires swaync to be stopped first -- the bus name has one owner.
    IpcHandler {
        target: "notifs"

        function enable(): string {
            Notifs.setActive(true);
            return "notification server active";
        }

        function disable(): string {
            Notifs.setActive(false);
            return "notification server stopped";
        }

        function status(): string {
            return `active=${Notifs.active} dnd=${Notifs.dnd} history=${Notifs.count} popups=${Notifs.popups.length}`;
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
