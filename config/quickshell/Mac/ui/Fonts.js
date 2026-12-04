.pragma library

function forWeight(weight, family) {
    if (family === "Open Runde" && Number(weight) >= 600)
        return "Open Runde Semibold";
    if (family === "SF Pro")
        return "SF Pro Text";
    return family;
}
