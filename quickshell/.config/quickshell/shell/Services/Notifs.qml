pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "root:/Config"

// The notification server, plus history and do-not-disturb.
//
// org.freedesktop.Notifications has exactly one owner on the bus, so this and
// swaync CANNOT both run. The loader follows Shell.primary, which is the same
// condition under which autostart does not start swaync -- so exactly one
// notification daemon exists in either configuration, and flipping the switch
// never leaves the session with none.
//
// While not primary it stays off, and `ipc call notifs enable` turns it on by
// hand for testing against a stopped swaync.
Singleton {
    id: root

    property bool dnd: false
    property var history: []
    readonly property int count: history.length
    readonly property bool active: loader.active

    // Toasts currently on screen.
    property var popups: []

    readonly property int popupTimeout: 5000

    LazyLoader {
        id: loader
        active: Shell.primary || forced

        // Set by `ipc call notifs enable`, for testing while not primary.
        property bool forced: false

        NotificationServer {
            id: server

            // Without this, every hot reload drops in-flight notifications --
            // which during development is most of them.
            keepOnReload: true

            actionsSupported: true
            bodySupported: true
            bodyMarkupSupported: true
            imageSupported: true

            onNotification: notification => {
                // Retain it, or it is destroyed the moment the sender is done
                // and the toast animates out around nothing.
                notification.tracked = true;

                root.history = [notification].concat(root.history).slice(0, 100);

                if (!root.dnd || notification.urgency === NotificationUrgency.Critical)
                    root.popups = [notification].concat(root.popups);
            }
        }
    }

    function dismissPopup(n) {
        root.popups = root.popups.filter(p => p !== n);
    }

    function dismiss(n) {
        dismissPopup(n);
        root.history = root.history.filter(p => p !== n);
        if (n.tracked)
            n.dismiss();
    }

    function clearAll() {
        for (const n of root.history) {
            if (n.tracked)
                n.dismiss();
        }
        root.history = [];
        root.popups = [];
    }

    // NOTE: turning this off does NOT hand org.freedesktop.Notifications back.
    // The name stays owned by the quickshell process until it exits, so swaync
    // cannot be restarted while this instance lives. Rolling back to swaync
    // means killing quickshell, not calling disable() -- verified the hard way.
    function setActive(on) {
        loader.forced = on;
    }
}
