pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/Fmt.js" as Fmt

// CPU, memory, disk and package temperature.
//
// Everything here is a file read on a timer, at the intervals the waybar
// modules used (cpu/temp 10s, memory 15s, disk hourly) -- there is no cheaper
// source for these and no event to subscribe to. Disk is the one exception: it
// needs statvfs, so it shells out to df, but only once an hour.
Singleton {
    id: root

    property real cpu: 0            // 0..1
    property real memory: 0         // 0..1
    property string memoryText: "--"
    property real disk: 0           // 0..1
    property string diskText: "--"
    property int temperature: 0     // degrees C

    // UPower reports healthSupported = false on this battery, so the two
    // figures waybar's tooltip showed -- condition and cycle count -- have to
    // come from sysfs directly.
    property int batteryCycles: 0
    property real batteryHealth: 0

    readonly property int cpuPercent: Math.floor(cpu * 100)
    property real batteryWatts: 0
    property int batteryCapacity: -1
    property string batteryStatus: ""

    // Read on demand: the battery module calls this on every UPower change and
    // once a minute, which is the cadence waybar's battery module had.
    function readBattery() {
        batteryNow.running = true;
    }

    // waybar does not read `capacity`, which the kernel truncates: it ROUNDS
    // energy_now / energy_full (charge_* on batteries that report charge).
    // The two disagree by one point about half the time, so the same sum is
    // done here.
    Process {
        id: batteryNow
        running: true
        command: ["sh", "-c", "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$b\" ] || exit 0; r() { cat \"$b/$1\" 2>/dev/null || echo 0; }; if [ -e \"$b/energy_now\" ]; then n=$(r energy_now); f=$(r energy_full); else n=$(r charge_now); f=$(r charge_full); fi; echo \"$n $f $(r power_now) $(r status | tr ' ' '_')\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/\s+/);
                if (f.length === 4) {
                    const now = parseFloat(f[0]), full = parseFloat(f[1]);
                    if (full > 0)
                        root.batteryCapacity = Math.round(100 * now / full);
                    root.batteryWatts = parseFloat(f[2]) / 1e6;
                    root.batteryStatus = f[3].replace(/_/g, " ");
                }
            }
        }
    }

    readonly property bool cpuWarning: cpu >= 0.75
    readonly property bool cpuCritical: cpu >= 0.90
    readonly property bool memoryWarning: memory >= 0.75
    readonly property bool memoryCritical: memory >= 0.85
    readonly property bool diskWarning: disk >= 0.80
    readonly property bool diskCritical: disk >= 0.90
    readonly property bool temperatureCritical: temperature >= 80

    // /proc/stat is cumulative since boot, so usage is only meaningful as a
    // delta between two reads. The first tick establishes the baseline and
    // reports nothing.
    property var lastCpu: null

    // blockLoading, or reload() returns before the file is read and the very
    // next text() is empty -- which is silent: the parse simply finds no match
    // and the reading stays at its initial 0. These are all small procfs reads.
    FileView {
        id: statFile
        path: "/proc/stat"
        blockLoading: true
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        blockLoading: true
    }

    // The hwmon index renumbers across kernel boots, which is why the waybar
    // config addressed this by platform path rather than by index. The glob has
    // to be resolved at runtime for the same reason.
    Process {
        id: findTemp
        running: true
        command: ["sh", "-c", "echo /sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p && p.indexOf("*") === -1)
                    tempFile.path = p;
            }
        }
    }

    FileView {
        id: tempFile
        blockLoading: true
    }

    Process {
        id: batteryInfo
        running: true
        command: ["sh", "-c", "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$b\" ] && echo \"$(cat $b/cycle_count 2>/dev/null || echo 0) $(cat $b/energy_full 2>/dev/null || echo 0) $(cat $b/energy_full_design 2>/dev/null || echo 0)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/\s+/).map(Number);
                if (f.length === 3) {
                    root.batteryCycles = f[0];
                    if (f[2] > 0)
                        root.batteryHealth = f[1] / f[2];
                }
            }
        }
    }

    Process {
        id: dfProc
        command: ["df", "-B1", "--output=used,pcent", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                // df's own percentage, not used/size: the two differ by the
                // root-reserved blocks (5% by default), and df's is the number
                // every other tool on the system reports.
                const line = text.trim().split("\n").pop().trim().split(/\s+/);
                const used = parseFloat(line[0]), pct = parseFloat(line[1]);
                if (!isNaN(used) && !isNaN(pct)) {
                    root.disk = pct / 100;
                    root.diskText = Fmt.powBinary(used);
                }
            }
        }
    }

    function readCpu() {
        statFile.reload();
        const line = statFile.text().split("\n")[0];
        if (!line.startsWith("cpu "))
            return;
        const f = line.trim().split(/\s+/).slice(1).map(Number);
        const idle = f[3] + f[4];
        const total = f.reduce((a, b) => a + b, 0);
        if (lastCpu) {
            const dt = total - lastCpu.total;
            if (dt > 0)
                root.cpu = Math.max(0, Math.min(1, 1 - (idle - lastCpu.idle) / dt));
        }
        lastCpu = { idle: idle, total: total };
    }

    function readMemory() {
        memFile.reload();
        const t = memFile.text();
        const total = parseFloat((t.match(/MemTotal:\s+(\d+)/) || [])[1]);
        const avail = parseFloat((t.match(/MemAvailable:\s+(\d+)/) || [])[1]);
        if (total > 0) {
            root.memory = (total - avail) / total;
            // waybar: 0.01 * round(kB / 10485.76), printed by fmt's "{}", which
            // drops trailing zeros -- 5.2, not 5.20.
            root.memoryText = String(Math.round((total - avail) / 10485.76) / 100);
        }
    }

    function readTemperature() {
        if (!tempFile.path)
            return;
        tempFile.reload();
        const v = parseInt(tempFile.text(), 10);
        if (!isNaN(v))
            root.temperature = Math.round(v / 1000);
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.readCpu();
            root.readTemperature();
        }
    }

    // CPU use is a difference between two readings, so the first one alone
    // says 0%. A second, a moment later, gives a real figure straight away
    // instead of a wrong one for the first ten seconds.
    Timer {
        interval: 1000
        running: true
        onTriggered: root.readCpu()
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.readMemory()
    }

    Timer {
        interval: 3600000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            dfProc.running = true;
            batteryInfo.running = true;
        }
    }
}
