// Glyphs and format strings for the cockpit bar.
//
// GENERATED from the waybar module configs and the scripts they ran, by
// codepoint, so nothing here was ever typed or pasted: most of these glyphs
// live in private use areas and do not survive either. Regenerate rather than
// edit -- see docs/19-quickshell.md.

.pragma library

var logo = "\u{F303}";
var wsIcons = [["ghostty", "\u{F018D}"], ["nvim", "\u{F0A1E}"], ["mousepad", "\u{F14E7}"], ["cmake-gui", ""], ["discord", ""], ["vesktop", ""], ["spotify", ""], ["brave-browser", "\u{F0498}"], ["firefox-developer-edition", "\u{F0239}"], ["com.anthropic.Claude", "\u{F0AE2}"], ["org.localsend.localsend_app", "\u{F0497}"], ["org.kde.kdeconnect.app", "\u{F0989}"], ["org.qbittorrent.qBittorrent", "\u{F063F}"], ["jd-Main", "\u{F01DA}"], ["xdg-desktop-portal-gtk", ""], ["nemo", "\u{F0256}"], ["io.github.lgse.Strata", "\u{F0256}"], ["imv", "\u{F0104}"], ["swappy", "\u{F0104}"], ["org.gnome.FileRoller", ""], ["org.pwmt.zathura", "\u{F0226}"], ["koodo-reader", "\u{F05DA}"], ["vlc", "\u{F057C}"], ["mpv", "\u{F057C}"], ["blueman-manager", ""], ["pavucontrol", "\u{F1542}"], ["nm-connection-editor", "\u{F043B}"], ["nwg-look", "\u{F0493}"], ["qt5ct", "\u{F0493}"], ["qt6ct", "\u{F0493}"], ["kvantummanager", "\u{F03D8}"], ["designer", "\u{F0493}"], ["linguist", "\u{F0493}"], ["assistant", "\u{F0493}"], ["pixeltool", "\u{F0493}"], ["qdbusviewer", "\u{F0493}"]];
var wsDefault = "\u{F02A0}";
var scratch = {"magic": "\u{F1477}", "music": "\u{F075A}", "scratchpad": "\u{F09A8}", "term": "\u{F018D}"};
var scratchDefault = "\u{F09A8}";
var clock = "\u{F00F1}";
var cpu = "\u{F0EE0}";
var memory = "\u{F035B}";
var disk = "\u{F164B}";
var temp = ["\u{F2CB}", "\u{F2C9}", "\u{F2C7}"];
var tempCritical = "\u{F15D7}";
var failed = "\u{F0026}";
var idleOn = "\u{F0176}";
var idleOff = "\u{F0177}";
var brightness = ["\u{F00DE}", "\u{F00DF}", "\u{F00E0}"];
var volume = ["\u{F026}", "\u{F027}", "\u{F028}"];
var volumeMuted = "\u{EEE8}";
var headphone = "\u{F02CB}";
var mic = "\u{F130}";
var micMuted = "\u{F131}";
var wifi = ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"];
var netEthernet = "\u{EF09}";
var netLinked = "\u{F1616}";
var netDisconnected = "\u{F0923}";
var netDisabled = "\u{F092E}";
var netTipWifi = "\u{F1119}  {essid} ({signalStrength}%)\n\n\u{F043B}  Freq: {frequency}GHz\n\u{F019}  {bandwidthDownBytes} \u{F093}  {bandwidthUpBytes}";
var netTipEthernet = "\u{F0200}  {ifname} (Connected)\n\u{F019}  {bandwidthDownBytes} \u{F093}  {bandwidthUpBytes}";
var netTipLinked = "\u{F1616} {ifname}: No IP Address";
var netTipDisconnected = "No Connection";
var netTipDisabled = "Wi-Fi is OFF";
var bt = "\u{F00AF}";
var btConnected = "\u{F00B1}";
var btDisabled = "\u{F00B2}";
var btTip = "{controller_alias} {status}";
var btTipConnected = "\u{F043B}  {num_connections} Connected:\n{device_enumerate}";
var btTipDevice = "{device_alias}";
var btTipDeviceBattery = "\u{F00B1}  {device_alias} (\u{F0820}  {device_battery_percentage}%)";
var battery = ["\u{F008E}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}", "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"];
var batteryCharging = "\u{F140C}";
var batteryPlugged = "\u{F1E6}";
var batteryTip = "{timeTo}\n\n\u{F0820}  Usage: {power:0.1f}W\n\u{F1905}  Condition: {health}%\n\u{F1378}  Total: {cycles} cycles";
var bell = {"notification": "\u{F116B}", "none": "\u{F009C}", "dnd-notification": "\u{F00A0}", "dnd-none": "\u{F009B}", "inhibited-notification": "\u{F009B}", "inhibited-none": "\u{F0A91}", "dnd-inhibited-notification": "\u{F009B}", "dnd-inhibited-none": "\u{F0A91}"};
var mprisTip = "{player} ({status})\n\n{title}\n{artist}\n{album}";
var mprisSep = "  \u{B7}  ";
