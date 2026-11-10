#!/usr/bin/env python3
"""power-osd -- toast the power profile whenever it changes.

Fn+Q is not a keybind and cannot be made into one. On this laptop (IdeaPad Flex
5 14IAU7) the EC owns that key completely: pressing it cycles the platform
profile in firmware, low-power -> balanced -> performance, and emits no input
event at all -- eleven presses watched across every /dev/input/event* node
produced not one keycode. It is Fn+Space and the keyboard backlight again: the
key works, and the compositor never hears it. So the only place an OSD can come
from is the outcome, which is what this watches.

The outcome is read from the sysfs attribute, woken by POLLPRI, which the
kernel raises the instant the profile changes -- including when the EC changes
it behind everyone's back. Measured against real key presses: CHANGE at 5.36s,
toast at 5.38s; 6.92s -> 6.93s; 8.93s -> 8.94s -- ten to twenty milliseconds
from key to toast.

Not power-profiles-daemon's ActiveProfile property, which was the obvious
source and is the wrong one. ppd finds out about a firmware change by polling
this same file about every 2 seconds, so its signal lands ~2s after the press
(measured, sysfs -> D-Bus: 8.6s -> 10.6s, 11.4s -> 13.4s, 14.6s -> 16.6s).
Worse, presses inside one interval vanish: three fast presses took the profile
right round the cycle, ppd saw no net change, and emitted nothing at all. An
OSD two seconds late that silently drops fast presses is worse than none. ppd
is still the thing applying the profile -- this only reads.

Not bash, for once. Waiting on POLLPRI is the whole design and bash cannot do
it; the read-and-sleep alternative is the polling this avoids.

The 250ms poll timeout is a backstop, and on the evidence above it is not
needed -- POLLPRI has never been seen to miss an EC change. It is kept anyway
because a missed notification fails silently and invisibly, which is the exact
failure this feature exists to remove, and because it is close to free: a read
costs 2.9us, so the timeout burns 0.0012% of one core, well under the 2s poll
ppd is already running against the same file.

A warning for anyone changing this, paid for the hard way. An earlier version
of this watcher was wired to ppd's D-Bus property and tested perfectly -- with
`powerprofilesctl set`, which drives ppd from the wrong side and exercises none
of the path the key uses. Then a later test appeared to show POLLPRI never
firing for the EC at all, and that was wrong too: the detector was reading the
line after `string "OSD"` in the dbus-monitor output, which is `uint32 0`, so
it reported "no toast" no matter what happened. Both mistakes looked like clean
results. Test this against the key itself, and give the harness a positive
control before believing anything it says.
"""

import glob
import os
import select
import subprocess

OSD = os.path.join(os.path.dirname(os.path.abspath(__file__)), "osd.sh")

# Backstop only; POLLPRI is what actually delivers the toast. See the note on
# it in the docstring -- short enough that a missed notification would still
# look like a response to the key, cheap enough not to matter if it never does.
INTERVAL_MS = 250


def profile_path():
    """The sysfs attribute to watch.

    The class device is the current interface; /sys/firmware/acpi/platform_profile
    is the legacy one the kernel documents as deprecated, kept as a fallback
    because it is what older kernels expose. Both carry the same value.
    """
    for path in sorted(glob.glob("/sys/class/platform-profile/*/profile")):
        return path
    return "/sys/firmware/acpi/platform_profile"


def main():
    fd = os.open(profile_path(), os.O_RDONLY)

    def read():
        os.lseek(fd, 0, os.SEEK_SET)
        return os.read(fd, 64).decode().strip()

    # This first read also clears the POLLPRI that sysfs raises on a freshly
    # opened attribute. Without it the loop below would spin, and the session
    # would open with a toast nobody asked for.
    last = read()

    poller = select.poll()
    poller.register(fd, select.POLLPRI | select.POLLERR)

    while True:
        # The return value is deliberately ignored: POLLPRI and a timeout are
        # answered the same way -- read the file and see. Reading also clears
        # the POLLPRI, without which this would spin.
        poller.poll(INTERVAL_MS)
        current = read()
        if current == last:
            continue
        last = current
        subprocess.run([OSD, "power", "show", current], check=False)


if __name__ == "__main__":
    main()
