// Offscreen behaviour smoke for services/AppHelpers.qml.
//
// Run by backend-app-helpers.test.sh with a temporary import path:
//   Quickshell       recording execDetached/iconPath, literal screen list
//   Quickshell.Io    in-memory DesktopEntries with optional heuristic
//   LerpAppHelpers   copied real AppHelpers.qml as a singleton
//
// Assertions are on observable argv, returned entries/URLs and the exact
// key-chord script. No shell process, icon theme, desktop file or surface is
// involved.
import QtQuick
import Quickshell
import Quickshell.Io
import LerpAppHelpers 1.0

Item {
    id: host
    visible: false

    property var failures: []
    property int checks: 0

    function check(condition, message) {
        checks++;
        if (!condition) failures.push(message);
    }

    function show(value) {
        try { return JSON.stringify(value); }
        catch (e) { return String(value); }
    }

    function eq(actual, expected, message) {
        checks++;
        if (actual !== expected)
            failures.push(message + " | expected " + show(expected) + " | got " + show(actual));
    }

    function jeq(actual, expected, message) {
        eq(JSON.stringify(actual), JSON.stringify(expected), message);
    }

    function surface() {
        check(typeof AppHelpers.logoPath === "string", "logoPath is not a string");
        var fns = ["sh", "toolCommand", "runTool", "lookup", "iconSrc", "appKind", "keysCommand"];
        for (var i = 0; i < fns.length; i++)
            check(typeof AppHelpers[fns[i]] === "function", fns[i] + " is missing");
        check(AppHelpers.host === undefined, "AppHelpers exposes a host property");
    }

    function shellHelpers() {
        Quickshell.reset();
        eq(AppHelpers.sh("echo a b"), undefined, "sh must return undefined");
        jeq(Quickshell.calls[0], ["sh", "-c", "echo a b"], "sh argv changed");
        check(Quickshell.calls.length === 1, "sh ran more than one command");

        AppHelpers.sh("");
        jeq(Quickshell.calls[1], ["sh", "-c", ""], "sh with an empty command changed");

        var cmd = AppHelpers.toolCommand("lerp-test", ["--flag", "a b"]);
        eq(cmd[0], "sh", "toolCommand argv[0]");
        eq(cmd[1], "-c", "toolCommand argv[1]");
        eq(cmd[3], "sh", "toolCommand $0");
        eq(cmd[4], "lerp-test", "toolCommand tool name");
        eq(cmd[5], AppHelpers.repoBin, "toolCommand repoBin");
        eq(cmd[6], "/tmp/lerp-test-home/.local/bin/lerp-test", "toolCommand Paths.bin");
        jeq(cmd.slice(7), ["--flag", "a b"], "toolCommand forwarded args");

        eq(AppHelpers.runTool("lerp-test", ["x"]), undefined, "runTool must return undefined");
        jeq(Quickshell.calls[2], AppHelpers.toolCommand("lerp-test", ["x"]), "runTool argv");
        check(Quickshell.calls.length === 3, "sh/runTool appended or dropped a call");
    }

    function makeEntry(id, icon) {
        return {
            id: id,
            name: id + " Name",
            icon: icon || id,
            categories: ["Utility"],
            genericName: "Generic " + id
        };
    }

    function lookupHelpers() {
        var firefox = makeEntry("firefox", "firefox-icon");
        var app = makeEntry("org.example.App");
        var heuristic = makeEntry("org.example.Heuristic");
        var entries = {};
        entries["firefox"] = firefox;
        entries["org.example.App"] = app;
        entries["heuristic:org.example"] = heuristic;
        DesktopEntries.reset();
        DesktopEntries.entries = entries;

        eq(AppHelpers.lookup(""), null, "falsy empty id must return null");
        eq(AppHelpers.lookup(null), null, "null id must return null");
        eq(AppHelpers.lookup(undefined), null, "undefined id must return null");
        eq(AppHelpers.lookup(0), null, "zero id must return null");

        eq(AppHelpers.lookup("firefox"), firefox, "by-id hit must return the entry unchanged");
        eq(firefox.name, "firefox Name", "lookup normalised the entry name");
        eq(firefox.icon, "firefox-icon", "lookup normalised the entry icon");

        DesktopEntries.heuristicLookup = function (id) {
            DesktopEntries.heuristicCalls = DesktopEntries.heuristicCalls.concat([id]);
            return DesktopEntries.entries["heuristic:" + id];
        };
        eq(AppHelpers.lookup("org.example"), heuristic,
           "a by-id miss must fall back to heuristicLookup");
        jeq(DesktopEntries.heuristicCalls, ["org.example"],
            "heuristicLookup did not receive the raw id");

        DesktopEntries.heuristicLookup = null;
        var miss = AppHelpers.lookup("missing");
        check(!miss, "an unknown id must be falsy");
        DesktopEntries.byIdCalls = [];
        var raw = AppHelpers.lookup(" FIREFOX ");
        check(!raw, "lookup must not trim or lowercase the id");
        jeq(DesktopEntries.byIdCalls, [" FIREFOX "], "byId did not receive the raw id");
    }

    function iconHelpers() {
        Quickshell.iconMap = ({
            "application-x-executable": "/icons/application-x-executable.svg",
            "firefox": "/icons/firefox.svg",
            "file:///x": "/icons/theme-file-x.svg"
        });
        Quickshell.iconCalls = [];

        eq(AppHelpers.iconSrc(""), "/icons/application-x-executable.svg",
           "empty icon name must use the executable fallback");
        jeq(Quickshell.iconCalls,
            [["application-x-executable", true]],
            "the fallback icon must be looked up with check=true");

        Quickshell.iconCalls = [];
        eq(AppHelpers.iconSrc("firefox"), "/icons/firefox.svg", "theme icon name changed");
        jeq(Quickshell.iconCalls,
            [["firefox", true]],
            "theme icon lookup order or check flag changed");

        Quickshell.iconCalls = [];
        eq(AppHelpers.iconSrc("/tmp/a b#c?.png"),
           "file:///tmp/a%20b%23c%3F.png", "absolute path file URL encoding changed");
        jeq(Quickshell.iconCalls,
            [],
            "an absolute icon path must not be sent to iconPath");

        // QML's encodeURI percent-encodes the percent sign, so HEAD returns
        // %2520. Pin that observed behaviour rather than the spec's claim that
        // an existing %xx escape is left alone.
        eq(AppHelpers.iconSrc("/tmp/already%20encoded.png"),
           "file:///tmp/already%2520encoded.png", "percent handling changed");
        eq(AppHelpers.iconSrc("/tmp/café.png"), "file:///tmp/caf%C3%A9.png",
           "a non-ASCII path was not percent-encoded");
        eq(AppHelpers.iconSrc("/tmp/a&b=c+d,e;f:g@h$i!j~k*l'm(n)o.png"),
           "file:///tmp/a&b=c+d,e;f:g@h$i!j~k*l'm(n)o.png",
           "URI-safe punctuation was encoded");

        eq(AppHelpers.iconSrc("file:///x"), "file:///x",
           "file:// URLs must pass through unchanged");
        eq(AppHelpers.iconSrc("~/x"), "/icons/application-x-executable.svg",
           "~/ must not take the absolute-file branch and must fall back");

        Quickshell.iconMap = ({ "application-x-executable": "" });
        eq(AppHelpers.iconSrc(""), "", "an empty executable fallback must be returned as-is");
        eq(AppHelpers.iconSrc("missing"), "", "an unresolved name must use an empty fallback");
        Quickshell.iconMap = ({
            "application-x-executable": "/icons/application-x-executable.svg"
        });
    }

    function logoHelper() {
        var p = AppHelpers.logoPath;
        check(p.charAt(0) === "/", "logoPath is not a local absolute path: " + p);
        check(p.indexOf("file://") !== 0, "logoPath kept a file:// prefix: " + p);
        check(p.slice(-"assets/lerp-logo.svg".length) === "assets/lerp-logo.svg",
              "logoPath does not end with the packaged asset: " + p);
        check(p.indexOf("lerp app café") >= 0,
              "logoPath did not decode the percent-encoded module path: " + p);
        check(p.indexOf("%20") < 0 && p.indexOf("%C3%A9") < 0,
              "logoPath kept percent escapes: " + p);
    }

    function appKindHelpers() {
        var groups = [
            ["terminal", ["kitty", "alacritty", "foot", "wezterm", "ghostty", "konsole",
                          "terminal", "xterm", "urxvt", "terminator", "tilix", "ptyxis"]],
            ["browser", ["firefox", "chromium", "chrome", "brave", "zen-browser",
                         "zen_browser", "vivaldi", "librewolf", "floorp", "waterfox",
                         "opera", "epiphany", "falkon", "helium", "thorium",
                         "microsoft-edge", "qutebrowser"]],
            ["files", ["nautilus", "dolphin", "thunar", "nemo", "pcmanfm", "caja",
                       "krusader"]],
            ["editor", ["code", "codium", "cursor", "dev.zed", "kate", "gedit",
                        "sublime", "geany", "neovide", "emacs", "jetbrains", "pycharm",
                        "intellij", "clion", "webstorm"]]
        ];
        for (var g = 0; g < groups.length; g++) {
            var kind = groups[g][0];
            var tokens = groups[g][1];
            for (var i = 0; i < tokens.length; i++) {
                eq(AppHelpers.appKind(tokens[i]), kind,
                   "appKind token " + tokens[i] + " was not " + kind);
                eq(AppHelpers.appKind(tokens[i].toUpperCase()), kind,
                   "appKind is not case-insensitive for " + tokens[i]);
            }
        }
        eq(AppHelpers.appKind("zen"), "browser", "the exact zen id is not a browser");
        eq(AppHelpers.appKind("zen-browser"), "browser", "zen-browser is not a browser");
        eq(AppHelpers.appKind("zen_browser"), "browser", "zen_browser is not a browser");
        eq(AppHelpers.appKind("zenity"), "", "zenity was misclassified as a browser");
        eq(AppHelpers.appKind("vscode"), "editor", "vscode is not an editor");
        eq(AppHelpers.appKind("org.gnome.Terminal"), "terminal",
           "org.gnome.Terminal is not a terminal");
        eq(AppHelpers.appKind("kittyfirefox"), "terminal",
           "terminal must win over browser in one id");
        eq(AppHelpers.appKind("firefoxnautilus"), "browser",
           "browser must win over files in one id");
        eq(AppHelpers.appKind("dolphincode"), "files",
           "files must win over editor in one id");
        eq(AppHelpers.appKind("kittycode"), "terminal",
           "terminal must win over editor in one id");
        eq(AppHelpers.appKind(""), "", "an empty id must be unknown");
        eq(AppHelpers.appKind("gimp"), "", "an unknown id must be unknown");

        // HEAD guards falsy ids before toLowerCase(); a rewrite that drops the
        // guard throws here instead of returning "".
        eq(appKindSafe(null), "", "null id must be unknown, not throw");
        eq(appKindSafe(undefined), "", "undefined id must be unknown, not throw");
        eq(appKindSafe(0), "", "zero id must be unknown, not throw");
        eq(appKindSafe(false), "", "false id must be unknown, not throw");
    }

    function appKindSafe(id) {
        try { return AppHelpers.appKind(id); }
        catch (e) { return "THREW: " + e; }
    }

    function keysHelpers() {
        var base = AppHelpers.keysCommand(["ctrl"], "v", "");
        eq(base.length, 3, "keysCommand must return exactly three argv elements");
        eq(base[0], "sh", "keysCommand argv[0]");
        eq(base[1], "-c", "keysCommand argv[1]");
        eq(base[2],
           "sleep 0.03; if command -v wtype >/dev/null 2>&1; then wtype -M ctrl -k v -m ctrl; elif command -v ydotool >/dev/null 2>&1; then ydotool key ctrl+v; else hyprctl dispatch sendshortcut \"CTRL, v, activewindow\" 2>/dev/null || hyprctl dispatch sendshortcut \"CTRL, v, activewindow\" 2>/dev/null || true; fi",
           "the active-window ctrl+v script changed");
        check(base[2].indexOf("command -v wtype") < base[2].indexOf("command -v ydotool")
              && base[2].indexOf("command -v ydotool") < base[2].indexOf("sendshortcut"),
              "the wtype -> ydotool -> sendshortcut branch order changed");
        check(base[2].indexOf("|| true") >= 0, "the final || true is missing");

        var target = AppHelpers.keysCommand(["ctrl", "shift"], "v", "0xabc")[2];
        eq(target,
           "hyprctl dispatch focuswindow address:0xabc >/dev/null 2>&1; sleep 0.04; if command -v wtype >/dev/null 2>&1; then wtype -M ctrl -M shift -k v -m shift -m ctrl; elif command -v ydotool >/dev/null 2>&1; then ydotool key ctrl+shift+v; else hyprctl dispatch sendshortcut \"CTRL SHIFT, v, address:0xabc\" 2>/dev/null || hyprctl dispatch sendshortcut \"CTRL SHIFT, v, activewindow\" 2>/dev/null || true; fi",
           "the targeted ctrl+shift+v script changed");

        var mapScript = AppHelpers.keysCommand(
            ["control", "super", "win", "cmd", "meta", "SHIFT"], "comma", "0x1")[2];
        check(mapScript.indexOf("wtype -M ctrl -M logo -M logo -M logo -M meta -M shift -k comma -m shift -m meta -m logo -m logo -m logo -m ctrl;") >= 0,
              "the wtype modifier mapping/order or reverse release order changed");
        check(mapScript.indexOf("ydotool key control+super+win+cmd+meta+SHIFT+comma;") >= 0,
              "ydotool must receive the original modifier spelling and case");
        check(mapScript.indexOf('sendshortcut "CONTROL SUPER WIN CMD META SHIFT, comma, address:0x1"') >= 0,
              "the targeted Hyprland modifier spelling changed");
        check(mapScript.indexOf('sendshortcut "CONTROL SUPER WIN CMD META SHIFT, comma, activewindow"') >= 0,
              "the active-window fallback modifier spelling changed");

        var empty = AppHelpers.keysCommand([], "v", "")[2];
        eq(empty,
           "sleep 0.03; if command -v wtype >/dev/null 2>&1; then wtype -k v; elif command -v ydotool >/dev/null 2>&1; then ydotool key v; else hyprctl dispatch sendshortcut \"v, activewindow\" 2>/dev/null || hyprctl dispatch sendshortcut \"v, activewindow\" 2>/dev/null || true; fi",
           "the empty-modifier script changed");

        var duplicates = AppHelpers.keysCommand(["ctrl", "ctrl"], "v", "")[2];
        check(duplicates.indexOf("wtype -M ctrl -M ctrl -k v -m ctrl -m ctrl;") >= 0,
              "duplicate modifiers were not preserved");
        check(duplicates.indexOf("ydotool key ctrl+ctrl+v;") >= 0,
              "duplicate ydotool modifiers were not preserved");
        check(duplicates.indexOf('sendshortcut "CTRL CTRL, v, activewindow"') >= 0,
              "duplicate Hyprland modifiers were not preserved");

        var altMap = AppHelpers.keysCommand(["alt"], "v", "")[2];
        check(altMap.indexOf("wtype -M alt -k v -m alt;") >= 0, "alt must map to wtype alt");
        check(altMap.indexOf("ydotool key alt+v;") >= 0, "alt must map to ydotool alt");
        check(altMap.indexOf('sendshortcut "ALT, v, activewindow"') >= 0,
              "alt must map to Hyprland ALT");

        var unknownMap = AppHelpers.keysCommand(["MeTa"], "x", "")[2];
        check(unknownMap.indexOf("wtype -M meta -k x -m meta;") >= 0,
              "an unknown modifier must be lowercased for wtype");
        check(unknownMap.indexOf("ydotool key MeTa+x;") >= 0,
              "an unknown modifier must keep its original case for ydotool");
        check(unknownMap.indexOf('sendshortcut "META, x, activewindow"') >= 0,
              "an unknown modifier must be uppercased for Hyprland");

        var tokens = ["comma", "equal", "minus", "period"];
        for (var i = 0; i < tokens.length; i++) {
            var s = AppHelpers.keysCommand(["ctrl"], tokens[i], "")[2];
            check(s.indexOf("wtype -M ctrl -k " + tokens[i] + " -m ctrl;") >= 0,
                  "key token " + tokens[i] + " was normalised for wtype");
            check(s.indexOf("ydotool key ctrl+" + tokens[i] + ";") >= 0,
                  "key token " + tokens[i] + " was normalised for ydotool");
            check(s.indexOf('sendshortcut "CTRL, ' + tokens[i] + ', activewindow"') >= 0,
                  "key token " + tokens[i] + " was normalised for Hyprland");
        }

        var undefinedTarget = AppHelpers.keysCommand(["ctrl"], "v", undefined)[2];
        check(undefinedTarget.indexOf("hyprctl dispatch focuswindow address:undefined") === 0,
              "an undefined target must take the address branch verbatim: " + undefinedTarget);

        var raw = AppHelpers.keysCommand(["ctrl"], "a b", "0x1; echo pwn")[2];
        check(raw.indexOf("wtype -M ctrl -k a b -m ctrl;") >= 0,
              "the key must be interpolated without quoting");
        check(raw.indexOf('sendshortcut "CTRL, a b, address:0x1; echo pwn"') >= 0,
              "the key and target must be interpolated raw (current escaping decision)");

        var numericKey = AppHelpers.keysCommand(["ctrl"], 5, "")[2];
        check(numericKey.indexOf("wtype -M ctrl -k 5 -m ctrl;") >= 0,
              "a non-string key must be stringified, not rejected");

        // HEAD maps the empty modifier to "" and joins an empty hyprMods, so
        // no ", " modifier prefix is added. The wtype flag keeps its empty
        // argument ("-M  -k") and ydotool receives a leading "+".
        var emptyMod = AppHelpers.keysCommand([""], "v", "")[2];
        eq(emptyMod,
           "sleep 0.03; if command -v wtype >/dev/null 2>&1; then wtype -M  -k v -m ; elif command -v ydotool >/dev/null 2>&1; then ydotool key +v; else hyprctl dispatch sendshortcut \"v, activewindow\" 2>/dev/null || hyprctl dispatch sendshortcut \"v, activewindow\" 2>/dev/null || true; fi",
           "the empty-modifier active-window script changed");
        check(emptyMod.indexOf('sendshortcut ", v, activewindow"') < 0,
              "an empty modifier must not add a \", \" Hyprland prefix");

        var emptyModTarget = AppHelpers.keysCommand([""], "v", "0x1")[2];
        eq(emptyModTarget,
           "hyprctl dispatch focuswindow address:0x1 >/dev/null 2>&1; sleep 0.04; if command -v wtype >/dev/null 2>&1; then wtype -M  -k v -m ; elif command -v ydotool >/dev/null 2>&1; then ydotool key +v; else hyprctl dispatch sendshortcut \"v, address:0x1\" 2>/dev/null || hyprctl dispatch sendshortcut \"v, activewindow\" 2>/dev/null || true; fi",
           "the empty-modifier targeted script changed");
        check(emptyModTarget.indexOf('sendshortcut ", v, address:0x1"') < 0,
              "an empty modifier must not add a targeted \", \" Hyprland prefix");
    }

    function run() {
        surface();
        shellHelpers();
        lookupHelpers();
        iconHelpers();
        logoHelper();
        appKindHelpers();
        keysHelpers();
    }

    function finish() {
        if (failures.length > 0) {
            console.error("backend-app-helpers: FAIL " + failures.length
                          + " of " + checks + " checks");
            for (var i = 0; i < failures.length; i++)
                console.error("backend-app-helpers: " + failures[i]);
            Qt.callLater(function () { Qt.exit(1); });
            return;
        }
        console.log("backend-app-helpers: " + checks + " behaviour checks");
        Qt.callLater(function () { Qt.exit(0); });
    }

    Component.onCompleted: {
        try {
            run();
        } catch (e) {
            console.error("backend-app-helpers: FAIL: " + e);
            Qt.callLater(function () { Qt.exit(1); });
            return;
        }
        finish();
    }
}
