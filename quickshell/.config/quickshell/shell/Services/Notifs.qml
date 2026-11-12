pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The notification daemon: what swaync did, minus the window.
//
// Behaviour copied from swaync's config.json, which this replaces:
//
//   timeout 10s, low 5s, critical never        (timeout / -low / -critical)
//   an app's own expire_timeout wins when set   (notify-send -t)
//   Do Not Disturb hides toasts, keeps history, lets critical through
//   x-canonical-private-synchronous replaces    (osd.sh relies on this for
//     the toast with the same tag                its volume/brightness toasts)
//   grouping by app in the panel                (notification-grouping)
//   transient notifications never reach the history
//
// History lives in memory for the session, as it did in swaync.
Singleton {
    id: root

    property bool dnd: false
    // Newest first. Each entry is a plain object wrapping the live
    // Notification, so the UI can bind to the time it arrived as well.
    property var history: []
    property var popups: []

    readonly property int count: history.length
    readonly property bool panelOpen: Panel.open

    // swaync's bell states, by the same names the bar used: none,
    // notification, dnd-none, dnd-notification.
    readonly property string bellState: (dnd ? "dnd-" : "") + (count > 0 ? "notification" : "none")

    property int serial: 0

    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: false

        // Hints outside the spec are dropped unless asked for. osd.sh sends
        // both of these: the tag that makes a toast replace itself, and the
        // value its progress bar shows.
        extraHints: ["x-canonical-private-synchronous", "synchronous", "private-synchronous", "value"]

        onNotification: n => root.add(n)
    }

    function syncTag(n) {
        const h = n.hints || {};
        return h["x-canonical-private-synchronous"] || h["synchronous"] || h["private-synchronous"] || "";
    }

    function timeoutFor(n) {
        if (n.urgency === NotificationUrgency.Critical)
            return 0;
        // In milliseconds, as the sender gave it.
        if (n.expireTimeout > 0)
            return n.expireTimeout;
        return n.urgency === NotificationUrgency.Low ? 5000 : 10000;
    }

    // An entry is a QtObject rather than a plain object so that a toast
    // replaced through its synchronous tag can swap the notification under a
    // card that stays where it is -- osd.sh's volume toast updates in place
    // instead of re-animating on every key press.
    Component {
        id: entryComp

        QtObject {
            property var n
            property int id
            property string tag
            property date time
            property string app
            property bool critical
            property bool passing
            // Bumped on an in-place replacement, so the toast's timer restarts.
            property int generation: 0
        }
    }

    function add(n) {
        n.tracked = true;
        const tag = syncTag(n);

        if (tag) {
            const old = root.popups.find(p => p.tag === tag);
            if (old) {
                const prev = old.n;
                old.n = n;
                old.time = new Date();
                old.critical = n.urgency === NotificationUrgency.Critical;
                old.generation++;
                n.closed.connect(() => root.forget(n));
                if (prev !== n && prev.tracked)
                    prev.dismiss();
                return;
            }
        }

        const entry = entryComp.createObject(root, {
            n: n,
            id: ++root.serial,
            tag: tag,
            time: new Date(),
            app: n.appName || "",
            critical: n.urgency === NotificationUrgency.Critical,
            passing: n.transient || tag !== ""
        });

        if (!entry.passing)
            root.history = [entry].concat(root.history).slice(0, 200);

        if (!root.dnd || entry.critical)
            root.popups = [entry].concat(root.popups);

        n.closed.connect(() => root.forget(n));
    }

    // The sender closed it, or it expired on the sender's side.
    function forget(n) {
        const gone = root.popups.concat(root.history).filter(p => p.n === n);
        root.popups = root.popups.filter(p => p.n !== n);
        root.history = root.history.filter(p => p.n !== n);
        for (const e of gone)
            if (root.popups.indexOf(e) === -1 && root.history.indexOf(e) === -1)
                e.destroy(1000);
    }

    // A toast timing out only hides the toast; the notification stays in
    // the panel, which is what swaync did.
    function hidePopup(entry) {
        root.popups = root.popups.filter(p => p !== entry);
        if (entry.passing && entry.n.tracked)
            entry.n.expire();
    }

    function dismiss(entry) {
        root.popups = root.popups.filter(p => p !== entry);
        root.history = root.history.filter(p => p !== entry);
        if (entry.n.tracked)
            entry.n.dismiss();
    }

    function dismissApp(app) {
        for (const e of root.history.filter(p => p.app === app))
            root.dismiss(e);
    }

    function clearAll() {
        for (const e of root.history.slice())
            root.dismiss(e);
        for (const e of root.popups.slice())
            root.hidePopup(e);
    }

    // Opening the panel clears the toasts, as swaync did, so the same
    // notification is not on screen twice.
    onPanelOpenChanged: if (panelOpen)
        for (const e of root.popups.slice())
            root.hidePopup(e);

    // Groups for the panel: one per app, newest app first, newest card first.
    readonly property var groups: {
        const order = [], map = {};
        for (const e of root.history) {
            const key = e.app || "\u0000" + e.id;
            if (!map[key]) {
                map[key] = [];
                order.push(key);
            }
            map[key].push(e);
        }
        return order.map(k => ({ key: k, app: map[k][0].app, entries: map[k] }));
    }

    // A clock for "N mins ago", ticking once a minute.
    property date now: new Date()
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // swaync's relative timestamps.
    function ago(t) {
        const s = Math.max(0, Math.floor((root.now - t) / 1000));
        if (s < 60)
            return "Now";
        const m = Math.floor(s / 60);
        if (m < 60)
            return m + (m === 1 ? " min ago" : " mins ago");
        const h = Math.floor(m / 60);
        if (h < 24)
            return h + (h === 1 ? " hour ago" : " hours ago");
        const d = Math.floor(h / 24);
        return d + (d === 1 ? " day ago" : " days ago");
    }
}
