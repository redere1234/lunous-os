// Lunous OS defaults (Spanish UI, lighter on RAM)
pref("intl.locale.requested", "es-ES");
pref("intl.accept_languages", "es-DO, es, en-US, en");
pref("browser.startup.homepage", "https://duckduckgo.com/?kl=xl-es");
pref("dom.ipc.processCount", 4);
pref("browser.tabs.unloadOnLowMemory", true);
pref("browser.sessionstore.interval", 60000);
// Prefer hardware video decoding when supported; avoid AV1 software decoding on older CPUs.
pref("media.ffmpeg.vaapi.enabled", true);
pref("media.av1.enabled", false);
pref("datareporting.healthreport.uploadEnabled", false);
pref("toolkit.telemetry.enabled", false);
pref("browser.shell.checkDefaultBrowser", false);
pref("ui.systemUsesDarkTheme", 1);
pref("layout.css.prefers-color-scheme.content-override", 0);
