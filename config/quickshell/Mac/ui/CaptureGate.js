.pragma library

var SLOT_MS = 35;
var MAX_FAILS = 64;

var _lastWall = Date.now();
var _elapsed = 0;
var _fails = [];
var _nextSlot = 0;

function elapsedNow() {
    var now = Date.now();
    var delta = now - _lastWall;
    _lastWall = now;
    if (delta > 0)
        _elapsed += delta;
    return _elapsed;
}

function noteFail() {
    _fails.push(elapsedNow());
    if (_fails.length > MAX_FAILS)
        _fails.splice(0, _fails.length - MAX_FAILS);
}

function recentFails(ms) {
    var cutoff = elapsedNow() - ms;
    var count = 0;
    for (var i = _fails.length - 1; i >= 0; --i) {
        if (_fails[i] >= cutoff)
            ++count;
        else
            break;
    }
    return count;
}

function slotDelay() {
    var now = elapsedNow();
    var scheduled = now > _nextSlot ? now : _nextSlot;
    _nextSlot = scheduled + SLOT_MS;
    return scheduled - now;
}
