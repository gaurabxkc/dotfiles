// Firefox Developer Edition prefs, mirroring the Brave setup (brave-flags.conf).
// Symlinked into the profile as user.js; Firefox re-applies it on every start,
// so changing a pref in about:config only lasts until restart if it is here.

// --- Video / GPU (Brave: VaapiVideoDecodeLinuxGL, --ignore-gpu-blocklist)
user_pref("media.ffmpeg.vaapi.enabled", true);
user_pref("media.hardware-video-decoding.force-enabled", true);
user_pref("gfx.webrender.all", true);

// --- Touch + gestures (Brave: --touch-events, TouchpadOverscrollHistoryNavigation)
user_pref("dom.w3c_touch_events.enabled", 1);
user_pref("widget.disable-swipe-tracker", false);
user_pref("apz.overscroll.enabled", true);

// --- Tabs (Brave: vertical tabs, collapsed)
user_pref("sidebar.revamp", true);
user_pref("sidebar.verticalTabs", true);
user_pref("sidebar.visibility", "expand-on-hover");
user_pref("sidebar.main.tools", "aichat,history,bookmarks");
user_pref("browser.tabs.groups.enabled", true);
user_pref("browser.tabs.splitView.enabled", true);
user_pref("browser.toolbars.bookmarks.visibility", "always");

// AI sidebar -> Claude instead of Brave Leo
user_pref("browser.ml.chat.enabled", true);
user_pref("browser.ml.chat.provider", "https://claude.ai/new");

// --- Session + language
user_pref("browser.startup.page", 3);
user_pref("intl.accept_languages", "en-GB,en-US,en");

// --- DRM (Spotify web, Netflix)
user_pref("media.eme.enabled", true);
user_pref("media.gmp-widevinecdm.enabled", true);

// --- Privacy, roughly Brave Shields
user_pref("browser.contentblocking.category", "strict");
user_pref("dom.security.https_only_mode", true);
user_pref("datareporting.healthreport.uploadEnabled", false);

// --- Customisation (theme-set writes chrome/userChrome.css)
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("xpinstall.signatures.required", false);

// --- Devtools
user_pref("devtools.chrome.enabled", true);
user_pref("devtools.debugger.remote-enabled", true);
user_pref("devtools.debugger.prompt-connection", false);

// --- Desk theme (theme-set gen_firefox drops a proxy file in extensions/)
// 14 = every scope except the profile, so the profile-scope theme is enabled
// without the "another program added an add-on" prompt.
user_pref("extensions.autoDisableScopes", 14);
user_pref("extensions.activeThemeID", "desk-theme@local");
// Sync would otherwise pull the account's theme (stock dark) over the Desk theme.
user_pref("services.sync.prefs.sync.extensions.activeThemeID", false);
// Open/save dialogs go through the xdg FileChooser portal, which is Strata.
// The default (2) only uses the portal inside Flatpak/Snap.
user_pref("widget.use-xdg-desktop-portal.file-picker", 1);
