pragma Singleton

import Quickshell

// Is this shell the one the session actually boots?
//
// Yes, by definition, now. This used to read a one-word
// ~/.config/hypr/shell.conf shared with autostart.lua and binds.lua, so that
// quickshell could run PASSIVELY -- bottom edge, no exclusive zone, notification
// bus left alone -- side by side with waybar while the port was checked against
// the real thing. That comparison is over: waybar is the shell, quickshell is
// dormant code (docs/19), and nothing starts this automatically any more.
//
// So if this IS running, someone started it deliberately, and it should behave
// as the shell rather than as a passenger. The one thing to know before doing
// that: it wants org.freedesktop.Notifications, and swaync answers to that name
// on D-Bus activation, so whichever asks first wins and the loser cannot
// recover without being killed. Stop swaync before starting this.
Singleton {
    id: root

    property bool primary: true
}
