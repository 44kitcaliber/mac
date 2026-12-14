import QtQuick
import UI
import Quickshell
import "../.."
import Lerp.Core.I18n

PageBase {
    id: page
    title: I18n.tr("Configuration Health")
    description: I18n.tr("Validation and migration notes from the settings store.")
    helpUrl: "https://wiki.archlinux.org/title/XDG_Base_Directory"
    footerRight: [
        Button {
            text: I18n.tr("Reload")
            onClicked: if (page.ctx && page.ctx.settings) page.ctx.settings.reload()
        }
    ]

    readonly property var diagnostics: page.ctx && page.ctx.settings ? page.ctx.settings.diagnostics : []

    Card {
        Field {
            title: I18n.tr("Store Status")
            subtitle: page.diagnostics.length === 0
                      ? I18n.tr("Defaults, ranges, enums and migrations are all valid.")
                      : page.diagnostics.length + I18n.tr(" notice(s) reported by SettingsStore.")
            Tag {
                text: page.diagnostics.length === 0 ? I18n.tr("Healthy") : String(page.diagnostics.length)
                variant: page.diagnostics.length === 0 ? "success" : "warning"
            }
        }
    }

    Section {
        title: I18n.tr("Issues")

        Repeater {
            model: page.diagnostics
            delegate: Field {
                required property var modelData

                title: modelData.code !== "" ? modelData.code : I18n.tr("Settings notice")
                subtitle: (modelData.path !== "" ? modelData.path + " \u00b7 " : "") + (modelData.message || "")
            }
        }

        Field {
            visible: page.diagnostics.length === 0
            title: I18n.tr("No configuration issues")
            subtitle: I18n.tr("Everything in config.json matches the current schema.")
        }
    }

    Section {
        title: I18n.tr("Files")
        Field {
            title: I18n.tr("Configuration file")
            subtitle: page.ctx && page.ctx.settings ? page.ctx.settings.path : ""
            Button {
                text: I18n.tr("Open Folder")
                onClicked: if (page.ctx) Quickshell.execDetached(["xdg-open", page.ctx.configDir])
            }
        }
    }
}
