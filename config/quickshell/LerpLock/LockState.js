.pragma library

var graceMs = 3000;

function stateName(requested, elapsedMs, secured, everSecured) {
    if (!requested) return everSecured ? "stopping" : "ready";
    if (secured) return "busy";
    if (everSecured) return "stopping";
    return elapsedMs < graceMs ? "busy" : "ready";
}

function sentinelOwed(requested, elapsedMs, secured, everSecured) {
    if (!requested) return false;
    return secured || everSecured || elapsedMs < graceMs;
}
