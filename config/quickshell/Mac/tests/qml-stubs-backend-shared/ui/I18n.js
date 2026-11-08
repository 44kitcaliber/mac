.pragma library
// Identity translator with a fixed locale date, so tests assert the
// composition of translated text and formatted times, not Qt's locale.
// `calls` records every lookup so a smoke can prove a user-visible literal
// actually goes through I18n.tr rather than being assembled in place.

var calls = [];

function tr(text) {
    calls.push(String(text));
    return text;
}

function locale() {
    return {
        toString: function(date, format) {
            return "1 Jan";
        }
    };
}
