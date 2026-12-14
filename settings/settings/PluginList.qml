import QtQuick
import UI
import Lerp.Core.I18n

// Installed plugins, enable toggles, theme picker, and manifest schema rows.
Column {
    id: page
    property var host: null
    width: parent ? parent.width : 0
    spacing: 10

    readonly property var themeChoices: page.host ? page.host.pluginThemes : []
    // Only watch per-plugin config.json when the manifest defines a schema or defaults.
    function hasSchema(d) {
        var settings = d && d.manifest ? d.manifest.settings : null;
        if (!settings) return false;
        if (Array.isArray(settings.schema) && settings.schema.length > 0) return true;
        return !!(settings.defaults && Object.keys(settings.defaults).length > 0);
    }
    function saveErrorText(kind) {
        if (kind === "unavailable") return I18n.tr("The desktop shell is not running; this plugin setting was not saved.");
        if (kind === "rejected") return I18n.tr("The shell rejected this plugin setting.");
        return I18n.tr("Could not save plugin setting");
    }
    function themeNames() {
        return [I18n.tr("Default (no theme)")].concat(page.themeChoices.map(d => d.name + " (" + d.id + ")"));
    }
    function themeIndex() {
        var selected = page.host ? page.host.pluginTheme : "";
        for (var i = 0; i < page.themeChoices.length; i++)
            if (page.themeChoices[i].id === selected) return i + 1;
        // Shell falls back to the first enabled theme if the selected one was disabled or removed.
        return selected !== "" && page.themeChoices.length > 0 ? 1 : 0;
    }
    function chooseTheme(index) {
        if (!page.host) return;
        if (index <= 0) { page.host.setPluginTheme(""); return; }
        var d = page.themeChoices[index - 1];
        if (d) page.host.setPluginTheme(d.id);
    }

    PluginManager {
        host: page.host
    }

    Section {
        visible: page.themeChoices.length > 0
        title: I18n.tr("Theme Plugin")

        Field {
            width: parent.width
            title: I18n.tr("Theme")
            subtitle: I18n.tr("Override UI tokens with an enabled theme plugin. " +
                              "Default restores the shell's own settings.")
            Dropdown {
                id: themeDrop
                width: 220
                options: page.themeNames()
                currentIndex: page.themeIndex()
                onActivated: index => page.chooseTheme(index)
            }
            // ComboBox breaks its currentIndex binding on pick; resync on external updates.
            Connections {
                target: page.host
                function onPluginThemeChanged() { themeDrop.currentIndex = page.themeIndex(); }
                function onPluginThemesChanged() { themeDrop.currentIndex = page.themeIndex(); }
            }
        }
    }

    Label {
        visible: page.host && page.host.plugins && page.host.plugins.length > 0
        header: true
        topPadding: 10
        text: I18n.tr("Extensions")
    }

    Repeater {
        model: page.host ? page.host.plugins : []
        delegate: Column {
            id: cardCol
            required property var modelData
            readonly property var plugin: modelData
            readonly property bool withSchema: page.hasSchema(plugin)
            readonly property var caps: plugin && plugin.manifest && plugin.manifest.capabilities
                ? plugin.manifest.capabilities : []
            width: page.width
            spacing: 6

            // Empty pluginId keeps FileView inactive when the plugin has no schema.
            PluginSettings {
                id: pluginStore
                pluginId: cardCol.plugin && !cardCol.plugin.error && cardCol.withSchema ? cardCol.plugin.id : ""
                configHome: page.host && page.host.settings ? page.host.settings.configHome : ""
                defaults: cardCol.withSchema ? (cardCol.plugin.manifest.settings.defaults || {}) : ({})
            }
            Card {
                width: parent.width
                Field {
                    width: parent.width
                    emphasized: true
                    title: cardCol.plugin ? cardCol.plugin.name : ""
                    subtitle: cardCol.plugin
                        ? (cardCol.plugin.id + " · v" + cardCol.plugin.version +
                           (cardCol.plugin.error !== "" ? " · " + cardCol.plugin.error : ""))
                        : ""
                    Row {
                        spacing: 8
                        Tag {
                            anchors.verticalCenter: parent.verticalCenter
                            text: cardCol.plugin && cardCol.plugin.builtin ? I18n.tr("Built-in") : I18n.tr("User")
                            variant: cardCol.plugin && cardCol.plugin.builtin ? "neutral" : "accent"
                        }
                        Toggle {
                            anchors.verticalCenter: parent.verticalCenter
                            enabled: cardCol.plugin && !cardCol.plugin.required && !cardCol.plugin.error
                            // Re-evaluate on pluginsGeneration updates from the shell.
                            checked: {
                                if (page.host) page.host.pluginsGeneration;
                                return cardCol.plugin ? cardCol.plugin.enabled === true : false;
                            }
                            onToggled: v => { if (page.host && cardCol.plugin) page.host.setPluginEnabled(cardCol.plugin.id, v); }
                        }
                    }
                }
                Field {
                    visible: pluginStore.error !== ""
                    title: page.saveErrorText(pluginStore.errorKind)
                    titleColor: Theme.colors.danger
                }
                Field {
                    visible: cardCol.plugin && !cardCol.plugin.builtin
                    title: I18n.tr("User plugin")
                    subtitle: I18n.tr("Runs unsandboxed in the shell. Only enable plugins whose source you trust.")
                }
                Field {
                    visible: cardCol.caps.length > 0
                    title: I18n.tr("Capabilities")
                    Row {
                        spacing: 4
                        Repeater {
                            model: cardCol.caps
                            delegate: Tag {
                                required property string modelData
                                text: modelData
                                variant: "neutral"
                            }
                        }
                    }
                }
                Repeater {
                    model: cardCol.withSchema && cardCol.plugin.manifest.settings.schema
                           ? cardCol.plugin.manifest.settings.schema : []
                    delegate: PluginOptionRow {
                        required property var modelData
                        width: parent.width
                        option: modelData
                        store: pluginStore
                    }
                }
            }
        }
    }
}
