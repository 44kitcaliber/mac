.pragma library

// Assertion helpers shared by the B5 smokes. They take the smoke object so
// failures and the check count stay in one place.
function display(value) {
    if (typeof value === "undefined") return "undefined";
    try {
        var text = JSON.stringify(value);
        return text === undefined ? String(value) : text;
    } catch (e) {
        return String(value);
    }
}

function check(smoke, condition, message) {
    smoke.checks++;
    if (!condition) smoke.failures.push(message);
}

function eq(smoke, actual, expected, message) {
    smoke.checks++;
    var a = display(actual);
    var e = display(expected);
    if (a !== e)
        smoke.failures.push(message + " | expected " + e + " | got " + a);
}

function argv(smoke, actual, expected, message) {
    eq(smoke, actual, expected, message);
}
