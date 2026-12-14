import QtQuick
import "../../panes"
import "../.."
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Dock Behaviour")
    description: I18n.tr("Auto-hide, monitor, labels and indicators.")
    helpLabel: I18n.tr("Dock Behaviour Help")

    BehaviorPane {
        width: parent.width
        ctx: page.ctx
    }
}
