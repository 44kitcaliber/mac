.pragma library

// Parse xdg-desktop-portal-hyprland's XDPH_WINDOW_SHARING_LIST format:
//   [HC>]<id>[HT>]<class>[HT>]<title>[HT>]<handle>[HE>]...
function parseWindowList(raw) {
    if (!raw || typeof raw !== "string") return [];
    var entries = raw.split("[HE>]");
    var out = [];
    for (var i = 0; i < entries.length; i++) {
        var chunk = entries[i].trim();
        if (!chunk) continue;
        var hc = chunk.indexOf("[HC>]");
        if (hc >= 0) chunk = chunk.slice(hc + 5);
        var parts = chunk.split("[HT>]");
        if (parts.length < 3) continue;
        var id = parts[0].trim();
        var cls = parts[1].trim();
        var title = parts[2].trim();
        var handle = parts.length >= 4 ? parts[3].trim() : id;
        if (!id) continue;
        out.push({
            id: id,
            appClass: cls || "Window",
            title: title || cls || id,
            handle: handle
        });
    }
    return out;
}

// Format XDPH stdout selection string.
function formatSelection(kind, target, allowRestore) {
    var k = String(kind || "");
    var t = String(target || "").trim();
    if (!t) return "";
    var prefix = allowRestore ? "[SELECTION]r/" : "[SELECTION]/";
    if (k === "screen" || k === "window" || k === "region")
        return prefix + k + ":" + t;
    return "";
}

function filterWindows(windows, query) {
    if (!Array.isArray(windows)) return [];
    var q = String(query || "").trim().toLowerCase();
    if (!q) return windows;
    var out = [];
    for (var i = 0; i < windows.length; i++) {
        var w = windows[i];
        var hay = (String(w.appClass || "") + " " + String(w.title || "")).toLowerCase();
        if (hay.indexOf(q) >= 0) out.push(w);
    }
    return out;
}
