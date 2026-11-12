pragma Singleton

import Quickshell

// The stage 5 extras, each on its own switch so any of them can go with a
// one-word change. The user is trying all three before deciding.
Singleton {
    // A short fade and scale when the picker opens and closes.
    readonly property bool pickerAnimation: true
    // Clipboard images as thumbnails with a preview beside the list.
    readonly property bool clipThumbnails: true
    // A sum typed into the app launcher shows its answer as the top row.
    readonly property bool launcherCalculator: true
}
