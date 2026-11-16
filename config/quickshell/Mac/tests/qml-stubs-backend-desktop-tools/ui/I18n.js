.pragma library
// Identity translator for the offscreen tool smoke: the exact English strings
// are contract, so tr() must return them unchanged.
function tr(text) {
    return text;
}

function locale() {
    return Qt.locale();
}
