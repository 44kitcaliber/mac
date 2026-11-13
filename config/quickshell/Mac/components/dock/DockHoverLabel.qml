import QtQuick
import "../.."

DockGlassPanel {
    id: lp
    required property var host
    required property var cellData
    required property bool isSep

    readonly property string title: isSep ? "" : ((cellData.kind === "win" && cellData.tl && cellData.tl.title) ? cellData.tl.title : cellData.name)
    readonly property string sub: (!isSep && cellData.kind === "win" && cellData.name && cellData.name !== title) ? cellData.name : ""
    readonly property real fs: Math.max(9, Math.round(13 * k))

    dark: host.darkMode
    k: host.labelK
    radius: Math.min(11.7 * k, bodyH / 2)
    tailW: 21 * k
    tailH: 5.8 * k
    tailTipR: 2.4 * k
    bodyH: sub !== "" ? 32 * k : 26 * k
    width: Math.ceil(Math.max(tt.width, st.visible ? st.width : 0)) + 2 * Math.round(12 * k)

    Text {
        id: tt
        text: lp.title
        width: Math.min(implicitWidth, Math.round(320 * lp.k))
        elide: Text.ElideRight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: lp.sub !== "" ? 9.2 * lp.k : lp.bodyH / 2 + 0.5 * lp.k
        color: lp.dark ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0, 0, 0, 0.86)
        font.pixelSize: lp.fs
        font.family: lp.host.fontForWeight(Font.Normal, lp.host.fontFamily)
    }
    Text {
        id: st
        visible: lp.sub !== ""
        text: lp.sub
        width: Math.min(implicitWidth, Math.round(320 * lp.k))
        elide: Text.ElideRight
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.top
        anchors.verticalCenterOffset: 22.4 * lp.k
        color: lp.dark ? Qt.rgba(1, 1, 1, 0.60) : Qt.rgba(0, 0, 0, 0.58)
        font.pixelSize: Math.max(8, Math.round(10.2 * lp.k))
        font.family: lp.host.fontForWeight(Font.Normal, lp.host.fontFamily)
    }
}
