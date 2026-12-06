pragma Singleton
import QtQml
import Quickshell

QtObject {
    function src(name, logicalPx) {
        var n = String(name || "");
        if (n === "") return "";
        if (n.indexOf("file:") === 0) return n;
        if (n.charAt(0) === "/")
            return "file://" + encodeURI(n).replace(/#/g, "%23").replace(/\?/g, "%3F");
        return Quickshell.iconPath(n, true);
    }
    function appSrc(name, logicalPx) { return src(name, logicalPx); }
    function cached(name, logicalPx) { return ""; }
    function resolve(value, logicalPx) { return src(value, logicalPx); }
}
