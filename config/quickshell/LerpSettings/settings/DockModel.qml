import QtQuick

QtObject {
    property var target: null

    readonly property var settingsOpen: target && target.settingsWindow ? target.settingsWindow.visible : false

    readonly property var items: target ? target.items : []
    readonly property var monList: target ? target.monList : []
    readonly property var displayOptions: target && target.displayOptions ? target.displayOptions : ({})
    readonly property var pinnedFolders: target ? target.pinnedFolders : []
    readonly property var tintChoices: target ? target.tintChoices : []

    readonly property var accent: target ? target.accent : undefined
    readonly property var appearanceMode: target ? target.appearanceMode : undefined
    readonly property var bounceOnLaunch: target ? target.bounceOnLaunch : undefined
    readonly property var cornerRadius: target ? target.cornerRadius : undefined
    readonly property var desktopIconSize: target ? target.desktopIconSize : undefined
    readonly property var desktopMenuStyle: target ? target.desktopMenuStyle : "lerp"
    readonly property var desktopIcons: target ? target.desktopIcons : undefined
    readonly property var dockDark: target ? target.dockDark : undefined
    readonly property var dockEnabled: target ? target.dockEnabled : undefined
    readonly property var fontFamily: target ? target.fontFamily : undefined
    readonly property var fullscreenReveal: target ? target.fullscreenReveal : undefined
    readonly property var glassOpacity: target ? target.glassOpacity : undefined
    readonly property var hideDelay: target ? target.hideDelay : undefined
    readonly property var hideMode: target ? target.hideMode : undefined
    readonly property var iconSize: target ? target.iconSize : undefined
    readonly property var iconTint: target ? target.iconTint : undefined
    readonly property var iconTintColor: target ? target.iconTintColor : undefined
    readonly property var iconTintStrength: target ? target.iconTintStrength : undefined
    readonly property var magnification: target ? target.magnification : undefined
    readonly property var magnificationEnabled: target ? target.magnificationEnabled : undefined
    readonly property var margin: target ? target.margin : undefined
    readonly property var monitor: target ? target.monitor : undefined
    readonly property var monitorPrimary: target ? target.monitorPrimary : undefined
    readonly property var pendingOut: target ? target.pendingOut : undefined
    readonly property var pendingScale: target ? target.pendingScale : undefined
    readonly property var revertLeft: target ? target.revertLeft : undefined
    readonly property var showIndicators: target ? target.showIndicators : undefined
    readonly property var showLabels: target ? target.showLabels : undefined
    readonly property var showThumbs: target ? target.showThumbs : undefined
    readonly property var thumbsMinimizedOnly: target ? target.thumbsMinimizedOnly : undefined
    readonly property var showTrash: target ? target.showTrash : undefined
    readonly property var spacing: target ? target.spacing : undefined
    readonly property var userName: target ? target.userName : undefined
    readonly property var wallpaperPath: target ? target.wallpaperPath : undefined
    readonly property var windowCapture: target ? target.windowCapture : undefined
    // Dock style sources (DockFacade + LerpCore DockStyle); DockPane's Style section reads these.
    readonly property var dockData: target && target.dockData ? target.dockData : ({})
    readonly property var styleOverall: target && target.styleOverall ? target.styleOverall : "lerp"

    function styleSource() {
        return target && target.styleSource ? target.styleSource.apply(target, arguments) : "lerp";
    }

    function pickStyle() {
        return target && target.pickStyle ? target.pickStyle.apply(target, arguments) : undefined;
    }

    function pickStylePreset() {
        return target && target.pickStylePreset ? target.pickStylePreset.apply(target, arguments) : undefined;
    }

    function closeSettings() {
        if (target && target.settingsWindow)
            target.settingsWindow.visible = false;
    }

    function iconSrc() {
        return target ? target.iconSrc.apply(target, arguments) : undefined;
    }

    function keepMode() {
        return target ? target.keepMode.apply(target, arguments) : undefined;
    }

    function unpinFolder() {
        return target ? target.unpinFolder.apply(target, arguments) : undefined;
    }

    function pickFolderToPin() {
        return target ? target.pickFolderToPin.apply(target, arguments) : undefined;
    }

    function refreshMons() {
        return target ? target.refreshMons.apply(target, arguments) : undefined;
    }

    function resetPins() {
        return target ? target.resetPins.apply(target, arguments) : undefined;
    }

    function revertMode() {
        return target ? target.revertMode.apply(target, arguments) : undefined;
    }

    function setAppearance() {
        return target ? target.setAppearance.apply(target, arguments) : undefined;
    }

    function setLook() {
        return target ? target.setLook.apply(target, arguments) : undefined;
    }

    function setPrimary() {
        return target ? target.setPrimary.apply(target, arguments) : undefined;
    }

    function setScale() {
        return target ? target.setScale.apply(target, arguments) : undefined;
    }

    function setDisplayOption() {
        return target && target.setDisplayOption ? target.setDisplayOption.apply(target, arguments) : undefined;
    }

    function togglePin() {
        return target ? target.togglePin.apply(target, arguments) : undefined;
    }

    function tryMode() {
        return target ? target.tryMode.apply(target, arguments) : undefined;
    }

    function tryPosition() {
        return target ? target.tryPosition.apply(target, arguments) : undefined;
    }

    function tryScale() {
        return target ? target.tryScale.apply(target, arguments) : undefined;
    }
}
