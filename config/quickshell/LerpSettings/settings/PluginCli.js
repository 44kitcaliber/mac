.pragma library

// Helpers for locating and querying the lerp-plugin CLI.
var USER_ID = /^[a-z0-9]+(?:\.[a-z0-9-]+)+$/;

function toolPath(configHome, env) {
    var vars = env || {}, home = vars.HOME;
    if (vars.LERP_CORE_DIR) return vars.LERP_CORE_DIR + "/bin/lerp-plugin";
    var bin = vars.XDG_BIN_HOME || (home ? home + "/.local/bin" : "");
    if (bin) return bin + "/lerp-plugin";
    var cfg = configHome || vars.XDG_CONFIG_HOME || "";
    return cfg ? cfg + "/quickshell/Mac/bin/lerp-plugin" : "lerp-plugin";
}

function listCommand(tool) { return [tool, "list", "--json"]; }
function removeArgs(id) { return ["remove", id]; }
function updateArgs(id) { return ["update", id]; }

function command(tool, args) {
    return args === null || args === undefined ? [tool] : [tool].concat(args);
}

function isManageable(p) {
    return !!p && typeof p === "object" && p.builtin !== true && p.required !== true
        && typeof p.id === "string" && p.id.substring(0, 5) !== "lerp." && USER_ID.test(p.id);
}

function canUpdate(p, busy) { return busy !== true && isManageable(p) && p.git === true && p.error === ""; }
function canRemove(p, busy) { return busy !== true && isManageable(p); }

function textField(value, fallback) { return typeof value === "string" && value !== "" ? value : fallback; }

function projectRow(p) {
    return {
        id: p.id, name: textField(p.name, p.id), version: textField(p.version, ""),
        enabled: p.enabled === true, error: textField(p.error, ""),
        git: p.git === true, rev: textField(p.rev, "")
    };
}

function parseList(text) {
    var raw = text ? String(text).trim() : "";
    var payload;
    try { payload = JSON.parse(raw); }
    catch (e) {
        var lines = raw.split(/\r?\n/);
        for (var i = lines.length - 1; i >= 0; i--) {
            var line = lines[i].trim();
            if (line.length > 0 && line.charAt(0) === "[") {
                try { payload = JSON.parse(line); break; } catch (e2) {}
            }
        }
        if (payload === undefined) return { ok: false, rows: [] };
    }
    if (!Array.isArray(payload)) return { ok: false, rows: [] };
    return { ok: true, rows: payload.filter(isManageable).map(projectRow) };
}
