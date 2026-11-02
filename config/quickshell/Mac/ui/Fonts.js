.pragma library

function forWeight(weight, family) {
    if (family === "Open Runde" && Number(weight) >= 600)
        return "Open Runde Semibold";
    return family;
}
