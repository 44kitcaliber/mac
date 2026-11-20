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
    var payload;
    try { payload = JSON.parse(text ? String(text) : ""); }
    catch (e) { return { ok: false, rows: [] }; }
    if (!Array.isArray(payload)) return { ok: false, rows: [] };
    return { ok: true, rows: payload.filter(isManageable).map(projectRow) };
}
