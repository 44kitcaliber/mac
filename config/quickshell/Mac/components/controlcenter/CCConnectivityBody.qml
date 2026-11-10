import QtQuick

CCToggleBody {
    signal clicked
    hasDetail: true
    wrapTitle: false
    compactOnTint: "#121216"
    onDetailClicked: clicked()
}
