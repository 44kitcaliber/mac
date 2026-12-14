pragma Singleton
import QtQuick
import B5Env

// Fake app Paths. Production SettingsFacade forwards SettingsStore.configHome,
// but expose the same XDG-derived home for any rewrite that imports Paths.
QtObject {
    readonly property string configHome: B5Env.configHome
    readonly property string home: "/tmp/lerp-settings-store/home"
}
