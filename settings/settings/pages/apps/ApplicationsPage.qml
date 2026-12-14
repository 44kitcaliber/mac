import QtQuick
import UI
import "../.."
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Dock Apps")
    description: I18n.tr("Apps kept in the Dock and their shortcuts.")
    helpLabel: I18n.tr("Dock Apps Help")

    readonly property var dock: page.ctx ? page.ctx.dock : null
    readonly property int pinCount: page.dock ? page.dock.items.filter(function (i) {
        return i.kind === "app" && i.pinned && !i.special;
    }).length : 0

    IpcWaiter {
        id: pinWaiter
        process: page.ctx && page.ctx.sourceDock ? page.ctx.sourceDock.pinQuery : null
        hasData: page.pinCount > 0
    }
    ConfirmTimer { id: resetConfirm }

    function readPins() {
        // pinQuery/refreshPins live on DockFacade (ctx.sourceDock), not DockModel.
        if (!page.ctx || !page.ctx.sourceDock) return;
        pinWaiter.start();
        page.ctx.sourceDock.refreshPins();
    }

    Component.onCompleted: page.readPins()

    Section {
        title: I18n.tr("Kept in Dock")
        footer: I18n.tr("Drag icons in the Dock to reorder them.")

        StatusRow {
            visible: pinWaiter.pending && page.pinCount === 0
            busy: true
            title: I18n.tr("Reading Dock items…")
            subtitle: I18n.tr("Waiting for the shell's Dock snapshot.")
        }
        StatusRow {
            visible: pinWaiter.failed
            variant: "warning"
            title: I18n.tr("Could not read Dock items")
            subtitle: I18n.tr("The shell did not answer its Dock query. The list below is unknown, not empty.")
            Button { text: I18n.tr("Retry"); onClicked: page.readPins() }
        }
        Field {
            visible: !pinWaiter.pending && !pinWaiter.failed && page.pinCount === 0
            title: I18n.tr("No apps are kept in the Dock")
            subtitle: I18n.tr("Right-click a running app and choose Keep in Dock.")
        }
        Repeater {
            model: page.dock ? page.dock.items : []
            delegate: Field {
                id: appRow
                required property var modelData
                visible: modelData.kind === "app" && modelData.pinned === true && !modelData.special
                title: modelData.name || ""
                iconSource: modelData.icon ? page.dock.iconSrc(modelData.icon) : ""
                Button {
                    text: I18n.tr("Remove")
                    onClicked: if (page.dock) page.dock.togglePin(appRow.modelData)
                }
            }
        }
    }

    Card {
        Field {
            title: I18n.tr("Reset Dock Items")
            subtitle: resetConfirm.armed
                      ? I18n.tr("Click Confirm Reset to restore the default apps")
                      : I18n.tr("Go back to the default set of apps")
            Button {
                variant: resetConfirm.armed ? "destructive" : "secondary"
                text: resetConfirm.armed ? I18n.tr("Confirm Reset") : I18n.tr("Reset")
                onClicked: {
                    if (!resetConfirm.check()) return;
                    if (page.dock) {
                        pinWaiter.start();
                        page.dock.resetPins();
                    }
                }
            }
        }
    }
}
