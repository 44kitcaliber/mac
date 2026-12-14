import QtQuick
import UI
import Lerp.Core

GlassSwitch {
    id: sw

    required property var host
    required property var t

    readonly property bool isDark: sw.t.dark

    accentColor: sw.host.accent
    offColor: sw.t.switchOff
    dark: sw.isDark
    baseColor: sw.isDark ? "#2B2B2D" : "#FFFFFF"
    glass: GlassPolicy.mode === "liquid" && GlassPolicy.enabled
    shaderUrl: sw.host.glassShaderUrl
    glassLiquid: sw.host.glassLiquid
    glassRim: sw.host.glassRim
    glassGrain: sw.host.glassGrain
    glassTint: sw.host.glassOpacity
    borderTint: sw.host.menuBorderColor
    onGlassFailed: sw.host.glassState = "failed"
}
