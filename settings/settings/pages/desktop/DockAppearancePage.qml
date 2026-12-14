import QtQuick
import "../../panes"
import "../.."
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Dock Appearance")
    description: I18n.tr("Preview, size, spacing and icon tint.")
    helpLabel: I18n.tr("Dock Appearance Help")

    DockPane {
        width: parent.width
        ctx: page.ctx
    }
}
