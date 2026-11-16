// Icon glyphs, generated from the waybar module configs by codepoint.
//
// Written as \u{...} escapes on purpose. Most of these live in the Nerd Font
// private use areas, and 22 of them sit in the BMP PUA (U+E000..U+F8FF) where
// they do not survive being copied through tooling -- they arrive as empty
// strings and the module silently renders nothing. Escapes are immune, and
// `rg -o 'u\{[0-9A-F]+\}' Icons.js` audits the file without a font.

.pragma library

var disk = "\u{F164B}";
var memory = "\u{F035B}";
var cpu = "\u{F0EE0}";
var tempCritical = "\u{F15D7}";
var temp = ["\u{F2CB}", "\u{F2C9}", "\u{F2C7}"];
var clock = "\u{F00F1}";
var power = "\u{F0425}";

// The power menu's five, from powermenu.sh. Distinct glyphs matter more here
// than anywhere: it is a five-item list where the icon is the only thing that
// differs between two entries you must never confuse.
var powerLock = "\u{F033E}";
var powerLogout = "\u{F0343}";
var powerSuspend = "\u{F0904}";
var powerReboot = "\u{F0709}";
var powerOff = "\u{F0425}";

// Battery: 11 steps, 0..100 in tens.
var battery = ["\u{F008E}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}", "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"];
var batteryCharging = "\u{F140C}";
var batteryPlugged = "\u{F1E6}";

var volume = ["\u{F026}", "\u{F027}", "\u{F028}"];
var volumeMuted = "\u{EEE8}";
var headphones = "\u{F02CB}";
var mic = "\u{F130}";
var micMuted = "\u{F131}";

var brightness = ["\u{F00DE}", "\u{F00DF}", "\u{F00E0}"];

var wifi = ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"];
var ethernet = "\u{EF09}";
var netLinked = "\u{F1616}";
var netDisconnected = "\u{F0923}";
var netDisabled = "\u{F092E}";
var bluetooth = "\u{F00AF}";
var bluetoothConnected = "\u{F00B1}";
var bluetoothDisabled = "\u{F00B2}";

var notifSome = "\u{F116B}";
var notifNone = "\u{F03D6}";
var notifDnd = "\u{F0A93}";
var notifDndSome = "\u{F00A0}";

// The launcher drawer's eight app buttons, in bar order.
var apps = [
    { icon: "\u{F303}", exec: "" },
    { icon: "\u{F018D}", exec: "ghostty" },
    { icon: "\u{F0A1E}", exec: "ghostty -e nvim" },
    { icon: "\u{F0E55}", exec: "obsidian" },
    { icon: "\u{F03C6}", exec: "brave --app=https://www.office.com" },
    { icon: "\u{F07B}", exec: "$HOME/.local/bin/strata" },
    { icon: "\u{F1BC}", exec: "spotify-launcher" },
    { icon: "\u{E658}", exec: "brave" },
];

// Workspace window icons, keyed on window class.
var windowDefault = "\u{F02A0}";
var windows = {
    "ghostty": "\u{F018D}",
    "nvim": "\u{F0A1E}",
    "mousepad": "\u{F14E7}",
    "discord": "\u{F1FF}",
    "spotify": "\u{F1BC}",
    "org.kde.kdeconnect.app": "\u{F0989}",
    "org.qbittorrent.qBittorrent": "\u{F063F}",
    "xdg-desktop-portal-gtk": "\u{EF81}",
    "nemo": "\u{F07B}",
    "io.github.lgse.Strata": "\u{F07B}",
    "imv": "\u{F0104}",
    "swappy": "\u{F0104}",
    "org.gnome.FileRoller": "\u{F410}",
    "vlc": "\u{F057C}",
    "mpv": "\u{F057C}",
    "blueman-manager": "\u{F293}",
    "pavucontrol": "\u{F1542}",
    "nm-connection-editor": "\u{F043B}",
    "nwg-look": "\u{F0493}",
    "qt5ct": "\u{F0493}",
    "qt6ct": "\u{F0493}",
    "designer": "\u{F0493}",
    "linguist": "\u{F0493}",
    "assistant": "\u{F0493}",
    "pixeltool": "\u{F0493}",
    "qdbusviewer": "\u{F0493}",
};

var wsActive = "\u{F0BAF}";
var wsSpecial = "\u{F1042}";
var wsDefault = "\u{F02A0}";
var wsUrgent = "\u{F09F5}";
var wsEmpty = "\u{F444}";

// --- the slabs profile -------------------------------------------------------
//
// Added for Bar/slabs/. Every codepoint below was checked against the cmap of
// the installed SymbolsNerdFont-Regular.ttf rather than guessed, because a
// missing Material Design glyph renders as a blank box that looks exactly like
// a module that failed to bind.

var distro = "\u{F303}";        // the same mark the launcher drawer's first app button carries

var mediaPlay = "\u{F040A}";
var mediaPause = "\u{F03E4}";
var mediaNext = "\u{F04AD}";
var mediaPrev = "\u{F04AE}";

var netDown = "\u{F0045}";
var netUp = "\u{F005D}";

var calendar = "\u{F00ED}";
var thermometer = "\u{F050F}";

// Window class -> glyph, tolerantly.
//
// `windows` above is keyed on short names, but Hyprland reports a reversed-DNS
// class for anything that ships a proper desktop file -- ghostty arrives as
// "com.mitchellh.ghostty", not "ghostty", and falls straight through to the
// default glyph. Trying the last dot-segment recovers those without having to
// list both spellings for every application.
function windowIcon(cls) {
    if (!cls)
        return windowDefault;
    if (windows[cls])
        return windows[cls];
    const lower = String(cls).toLowerCase();
    if (windows[lower])
        return windows[lower];
    const tail = lower.split(".").pop();
    return windows[tail] || windowDefault;
}
