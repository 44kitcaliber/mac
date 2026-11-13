// Dock wheel cycling over an app's windows in stable creation order.

var NOTCH = 120;
var PX_TO_UNITS = 120 / 10;      // ~10 px trackpad travel = one notch
var THROTTLE_MS = 150;

// Pixel delta (trackpads) wins over angle delta; positive = scroll up.
function wheelUnits(ev) {
    var py = ev && ev.pixelDelta ? ev.pixelDelta.y : 0;
    if (py) return py * PX_TO_UNITS;
    return ev && ev.angleDelta ? ev.angleDelta.y : 0;
}

// Scroll down -> +1 (next), up -> -1 (prev); clamp backlog to one notch so flicks don't spin on.
function wheelStep(state, units, now) {
    if (!units) return { steps: 0, state: state || wheelState() };
    var acc = (state ? state.acc : 0) - units;
    var last = state ? state.last : -Infinity;
    var steps = 0;
    if ((acc >= NOTCH || acc <= -NOTCH) && now - last >= THROTTLE_MS) {
        steps = acc > 0 ? 1 : -1;
        last = now;
        acc -= steps * NOTCH;
    }
    acc = Math.max(-NOTCH, Math.min(NOTCH, acc));
    return { steps: steps, state: { acc: acc, last: last } };
}

function wheelState() { return { acc: 0, last: -Infinity }; }

function cycleTarget(addrs, active, steps) {
    if (!addrs || addrs.length < 2 || !steps) return null;
    var key = function (a) { return String(a || "").replace(/^0x/i, "").toLowerCase(); };
    var cur = -1, want = key(active);
    for (var i = 0; i < addrs.length; i++) if (key(addrs[i]) === want) { cur = i; break; }
    if (cur < 0) return addrs[0];
    var n = addrs.length;
    return addrs[(((cur + steps) % n) + n) % n];
}

if (typeof module !== "undefined") {
    module.exports = {
        NOTCH: NOTCH, PX_TO_UNITS: PX_TO_UNITS, THROTTLE_MS: THROTTLE_MS,
        wheelUnits: wheelUnits, wheelStep: wheelStep, wheelState: wheelState,
        cycleTarget: cycleTarget
    };
}
