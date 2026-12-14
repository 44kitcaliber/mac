// Bundled emoji fallback fixture. Rows match the five-field shape the service
// documents: [glyph, name, extra keywords, category index, search text].
.pragma library

var list = [
    ["😀", "grinning face", "smile happy", 0, "grinning face smile happy"],
    ["😁", "beaming face with smiling eyes", "grin", 0, "beaming face with smiling eyes grin"],
    ["🐶", "dog face", "puppy pet", 2, "dog face puppy pet"],
    ["🍎", "red apple", "fruit food", 3, "red apple fruit food"],
    ["🚀", "rocket", "space launch", 4, "rocket space launch"]
];
