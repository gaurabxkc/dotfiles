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
    id: ipcRoot

    // The wallpaper windows, one per screen, handed in by shell.qml.
    property var wallpapers: null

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
        // "wifi" or "bluetooth": open the panel on that page.
        function page(name: string): void {
            Panel.show(name);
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

    // SUPER+W and SUPER+SHIFT+W.
    IpcHandler {
        target: "gallery"

        function themes(): void {
            Gallery.show("theme");
        }
        function wallpapers(): void {
            Gallery.show("wall");
        }
        function prompts(): void {
            Gallery.show("prompt");
        }
        function panels(): void {
            Gallery.show("panel");
        }
        function close(): void {
            Gallery.open = false;
        }
    }

    // theme-set and wall-set.
    IpcHandler {
        target: "wallpaper"

        function set(path: string): void {
            for (let i = 0; i < wallpapers.instances.length; i++)
                wallpapers.instances[i].override = path;
        }
    }

    // osd.sh, after it changes something.
    IpcHandler {
        target: "osd"

        // Not "show": `qs ipc call <target> show ...` is read as qs's own
        // "show" command and the call never arrives.
        function pop(kind: string, glyph: string, value: int, label: string): void {
            Osd.show(kind, glyph, value, label);
        }
    }

    // qs-dmenu and the launcher keybinds.
    IpcHandler {
        target: "picker"

        function dmenu(file: string, fifo: string, flags: string): void {
            Picker.dmenu(file, fifo, flags);
        }
        function drun(): void {
            Picker.show("drun");
        }
        function run(): void {
            Picker.show("run");
        }
        function close(): void {
            Picker.cancel();
        }
        // The FIFO the open menu will answer on, so qs-dmenu can tell when
        // its menu is gone (a shell reload drops it) and stop waiting.
        function pending(): string {
            return Picker.reply;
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
