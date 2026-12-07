import QtQuick
import Quickshell
import Quickshell.Services.Pam

// Authentication.
//
// IMPORTANT, and the thing that does not port for free: fingerprint unlock in
// hyprlock did NOT go through PAM. hyprlock has its own fprintd D-Bus client
// (auth { fingerprint { enabled = true } }), and /etc/pam.d/system-auth on this
// machine contains no pam_fprintd at all. Quickshell has no fprintd binding and
// no generic D-Bus, so the only route is pam_fprintd -- a different code path
// from the one already proven with libfprint-goodixtls-55x4.
//
// /etc/pam.d/sudo already stacks `auth sufficient pam_fprintd.so`, so the cheap
// proof is `sudo -k; sudo true` with a finger. If that works, this works.
//
// Two contexts rather than one stacked config, deliberately: pam_fprintd blocks
// for ~30s waiting for a finger, and stacking it in front of system-auth would
// leave the keyboard dead for that whole window. That is a worse failure than
// anything this arrangement risks.
//
// WATCH OUT for pam_faillock. system-auth runs preauth/authfail/authsucc, so
// repeated wrong passwords lock the ACCOUNT (3 tries / 10 min) and look exactly
// like a broken lock screen. `faillock --user gaurab --reset` from a TTY.
QtObject {
    id: root

    property bool fingerprintEnabled: true

    property string message: ""
    property bool error: false
    property bool busy: false
    property int failures: 0

    signal succeeded

    readonly property PamContext password: PamContext {
        configDirectory: Quickshell.shellDir + "/pam"
        config: "password"

        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.failures = 0;
                root.succeeded();
            } else {
                root.failures++;
                root.error = true;
                root.message = root.failures >= 3 ? "Wrong password. Watch for faillock." : "Wrong password";
            }
        }

        onPamMessage: {
            if (password.responseRequired)
                password.respond(root.pending);
        }

        onError: err => {
            root.busy = false;
            root.error = true;
            root.message = "PAM error: " + err;
        }
    }

    readonly property PamContext fingerprint: PamContext {
        configDirectory: Quickshell.shellDir + "/pam"
        config: "fingerprint"

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.succeeded();
                return;
            }
            // A failed scan is not a failed unlock -- restart and keep waiting,
            // which is what the "Scan finger or type password" prompt implies.
            if (root.fingerprintEnabled && !root.busy)
                restartTimer.start();
        }

        onError: {
            // No reader, no enrolment, or no pam_fprintd. Fall back to the
            // password silently rather than nagging on every lock.
            root.fingerprintEnabled = false;
        }
    }

    readonly property Timer restartTimer: Timer {
        interval: 400
        onTriggered: if (root.fingerprintEnabled && !root.busy)
            root.fingerprint.start()
    }

    property string pending: ""

    function submit(text) {
        if (!text)
            return;
        root.pending = text;
        root.error = false;
        root.busy = true;
        root.message = "Checking";

        // The two must not run at once while a password is being verified:
        // whichever PAM conversation is mid-flight owns the exchange.
        if (root.fingerprint.active)
            root.fingerprint.abort();

        root.password.start();
    }

    function begin() {
        if (root.fingerprintEnabled)
            root.fingerprint.start();
    }
}
