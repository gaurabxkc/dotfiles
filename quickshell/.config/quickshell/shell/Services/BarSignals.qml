pragma Singleton

import Quickshell

// waybar's "signal": N, without the signals.
//
// Scripts that changed something the bar shows used to `pkill -RTMIN+N waybar`
// and the module with that number re-ran its exec. The same numbers arrive
// here over IPC -- `qs -c shell ipc call bar signal 7` -- and a module that
// cares connects to `fired`.
//
//    7  brightness      9  desk-doctor      10  touch dock + OSK
Singleton {
    signal fired(int n)
}
