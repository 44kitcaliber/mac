import QtQuick
import "../.."
import "../DockStackFan.js" as Fan

// The Grid stack's backdrop: Tahoe's cartouche glass (corner radius 26) with its tail pointing at
// the Dock tile.
DockGlassPanel {
    frosted: false
    radius: Fan.GRID_RADIUS
    tailW: Fan.GRID_TAIL_W
    tailH: Fan.GRID_TAIL_H
    tailTipR: Fan.GRID_TAIL_R
    shadowDark: 0.20
    shadowLight: 0.18
}
