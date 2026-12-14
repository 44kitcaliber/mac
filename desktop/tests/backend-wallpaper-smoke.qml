// Offscreen behaviour smoke for the real services/WallpaperService.qml.
//
// The test runner copies the service into a temporary LerpTestServices module
// with fake Settings/Paths, and supplies fake Quickshell env/Scope/Timer,
// Process + StdioCollector and IpcHandler modules. Nothing here starts awww,
// mpvpaper, a shell, a compositor or a settings process.
//
// Assertions are on observable behaviour: public properties, generated argv,
// exit-status commits, persisted bar deltas, scan parsing and the wallpapers
// IPC surface. The generated helper commands are asserted at their process
// boundary because the service owns the command, not the helper internals.
import QtQuick
import Quickshell
import Quickshell.Io
import LerpTestServices 1.0

Item {
    id: host
    visible: false

    property int checks: 0
    property int applied: 0

    function check(ok, message) {
        checks++;
        if (!ok) throw new Error(message);
    }
    function eq(actual, expected, message) {
        checks++;
        var a = JSON.stringify(actual), e = JSON.stringify(expected);
        if (a !== e) throw new Error(message + " | expected " + e + " | got " + a);
    }
    function has(text, token, message) {
        check(String(text).indexOf(token) >= 0, message + " | missing " + token);
    }
    function lacks(text, token, message) {
        check(String(text).indexOf(token) < 0, message + " | unexpectedly has " + token);
    }
    function joinText(parts) {
        var out = [];
        for (var i = 0; i < parts.length; i++) out.push(String(parts[i]));
        return out.join(" ");
    }
    function keys(object) { return Object.keys(object).sort(); }
    function merge(base, extra) {
        var out = {};
        for (var k in base) out[k] = base[k];
        for (var k2 in extra) out[k2] = extra[k2];
        return out;
    }
    function startMark() { return ProcessRegistry.events.length; }
    function startedSince(mark) { return ProcessRegistry.events.slice(mark); }
    function runningMatching(token) {
        var out = [], all = ProcessRegistry.all;
        for (var i = 0; i < all.length; i++)
            if (all[i].running && joinText(all[i].command).indexOf(token) >= 0) out.push(all[i]);
        return out;
    }
    function oneRunning(token, message) {
        var list = runningMatching(token);
        eq(list.length, 1, message + " | running processes");
        return list[0];
    }
    function finish(process, code, out, err) {
        process.finish(code === undefined ? 0 : code, out === undefined ? "" : out, err === undefined ? "" : err);
    }
    function idle(message) {
        var list = ProcessRegistry.running();
        eq(list.length, 0, message + " | still running: " + joinText(list.length ? list[0].command : []));
    }
    function advanceTo(ms) {
        if (ms > FakeClock.now) FakeClock.advance(ms - FakeClock.now);
        FakeClock.flush();
    }
    function fullBar() { return ({
        wallpaperPath: "/store/base.png",
        wallpaperDir: "/store/pics",
        wallpaperFavs: ["/store/fav.png"],
        wallpaperCmd: "",
        wallpaperVideo: "",
        wpRestorePath: "/store/base.png",
        wpPairLight: "",
        wpPairDark: "",
        wallpaperAppearance: "auto",
        darkMode: true
    }); }
    function reload(bar) {
        Settings.bar = bar;
        Settings.generation = Settings.generation + 1;
        FakeClock.flush();
    }

    function checkDefaults(s) {
        eq(s.storeKeys, ["wallpaperPath", "wallpaperDir", "wallpaperFavs", "wallpaperCmd",
                         "wallpaperVideo", "wpRestorePath", "wpPairLight", "wpPairDark",
                         "wallpaperAppearance"], "storeKeys ownership");
        eq(s.wallpaperPath, "", "default wallpaperPath");
        eq(s.dir, "", "default dir");
        eq(s.favs, [], "default favs");
        eq(s.video, "", "default video");
        eq(s.restorePath, "", "default restorePath");
        eq(s.cmd, "", "default cmd");
        eq(s.appearance, "auto", "default appearance");
        eq(s.pairLight, "", "default pairLight");
        eq(s.pairDark, "", "default pairDark");
        eq(s.wpHasPair, false, "default wpHasPair");
        eq(s.wpAppliedPair, "", "default wpAppliedPair");
        eq(s.wpOpen, false, "default wpOpen");
        eq(s.wpStatus, "", "default wpStatus");
        eq(s.wpQuery, "", "default wpQuery");
        eq(s.wpThumbs, {}, "default wpThumbs");
        eq(s.wpPreviews, {}, "default wpPreviews");
        eq(s.wpDirList, [], "default wpDirList");
        eq(s.wpFiles, [], "default wpFiles");
        eq(s.wpShown, [], "default wpShown");
        eq(s.wpDirEff, "/tmp/lerp-test/Pictures/Wallpapers", "default folder");
        eq(s.darkMode, true, "missing bar must default darkMode true");
        check(s.host === undefined, "the singleton exposes no host property");
    }

    function checkStoreLoad(s) {
        Settings.bar = fullBar();
        Settings.ready = true;
        FakeClock.flush();
        eq(s.wallpaperPath, "/store/base.png", "initial store wallpaperPath");
        eq(s.dir, "/store/pics", "initial store wallpaperDir");
        eq(s.favs, ["/store/fav.png"], "initial store favs");
        eq(s.video, "", "initial store video");
        eq(s.restorePath, "/store/base.png", "initial store restorePath");
        eq(s.appearance, "auto", "initial store appearance");
        eq(s.darkMode, true, "store darkMode");

        reload({ wallpaperPath: "/store/two.png", darkMode: false });
        eq(s.wallpaperPath, "/store/two.png", "generation reload path");
        eq(s.dir, "/store/pics", "absent store key must keep local dir");
        eq(s.favs, ["/store/fav.png"], "absent store key must keep local favs");
        eq(s.darkMode, false, "explicit darkMode false");

        Settings.bar = null;
        Settings.generation = Settings.generation + 1;
        FakeClock.flush();
        eq(s.darkMode, true, "absent bar section means darkMode true");

        Settings.ready = false;
        Settings.bar = { wallpaperPath: "/store/skipped.png" };
        Settings.generation = Settings.generation + 1;
        FakeClock.flush();
        eq(s.wallpaperPath, "/store/two.png", "not ready must not load");

        Settings.ready = true;
        FakeClock.flush();
        eq(s.wallpaperPath, "/store/skipped.png", "ready transition loads the store");
        reload(fullBar());
        eq(s.wallpaperPath, "/store/base.png", "restored store fixture");
    }

    function checkPure(s) {
        var savedHome = Quickshell.home;
        Quickshell.home = "/tmp/lerp-tester";
        s.dir = "   ";
        eq(s.wpDirEff, "/tmp/lerp-tester/Pictures/Wallpapers", "blank dir uses default folder");
        s.dir = "~/Pics/";
        eq(s.wpDirEff, "/tmp/lerp-tester/Pics", "leading tilde and trailing slash");
        s.dir = "~user/Pics";
        eq(s.wpDirEff, "/tmp/lerp-testeruser/Pics", "only a leading tilde is special");
        s.dir = "/";
        eq(s.wpDirEff, "/", "root stays root");
        s.dir = "///";
        eq(s.wpDirEff, "/", "slash-only path collapses to root");
        s.dir = "  /a//  ";
        eq(s.wpDirEff, "/a", "whitespace trimmed and trailing slashes stripped");
        Quickshell.home = savedHome;

        eq(s.wpName("/a/b.tar.gz"), "b.tar", "wpName removes only the last extension");
        eq(s.wpName("/a/.hidden"), ".hidden", "wpName keeps a leading-dot name");
        eq(s.wpName("plain"), "plain", "wpName without extension");
        eq(s.wpName(""), "", "wpName empty");

        eq(s.wpIsVideo("/a/CLIP.MP4"), true, "video extension is case-insensitive");
        eq(s.wpIsVideo("/a/movie.webm"), true, "webm is video");
        eq(s.wpIsVideo("/a/still.PNG"), false, "png is not video");
        eq(s.wpIsVideo(""), false, "empty path is not video");

        eq(s.hhmmToMin("2024-01-01T06:30:00"), 390, "ISO timestamp minutes");
        eq(s.hhmmToMin("T23:59"), 1439, "bare T time");
        eq(s.hhmmToMin("junk"), -1, "invalid time is -1");
        eq(s.hhmmToMin(""), -1, "empty time is -1");

        s.wpParse("A:/pics/Wall-Light.png\nA:/pics/Wall-Dark.jpg\nA:/pics/Sub_Dark.PNG\nA:/pics/Sub_Light.bmp\nA:/pics/Other.png");
        var p = s.wpPairOf("/pics/Wall-Light.png");
        eq(p, { light: "/pics/Wall-Light.png", dark: "/pics/Wall-Dark.jpg" }, "light-to-dark pair, extension mismatch");
        p = s.wpPairOf("/pics/Wall-Dark.jpg");
        eq(p, { light: "/pics/Wall-Light.png", dark: "/pics/Wall-Dark.jpg" }, "dark-to-light pair");
        p = s.wpPairOf("/pics/Sub_Dark.PNG");
        eq(p, { light: "/pics/Sub_Light.bmp", dark: "/pics/Sub_Dark.PNG" }, "underscore pair");
        eq(s.wpPairOf("/pics/Other.png"), null, "no counterpart yields null");
        eq(s.wpPairOf("/pics/Wall-DARK.jpg"), { light: "/pics/Wall-Light.png", dark: "/pics/Wall-DARK.jpg" }, "uppercase label");
        s.wpDirList = [];
        eq(s.wpPairOf("/pics/Wall-Light.png"), null, "empty scan list yields null");
    }

    function checkParse(s) {
        s.favs = ["/fav/a.png", "/fav/missing.png", "/fav/absent.png", "/pics/z.png"];
        s.wpParse([
            "A:/pics/z.png",
            "A:/pics/a.mp4",
            "A:/pics/B.PNG",
            "F:/fav/a.png",
            "F:/fav/missing.png",
            "X:ignored"
        ].join("\n"));
        eq(s.wpDirList, ["/pics/z.png", "/pics/a.mp4", "/pics/B.PNG"], "A: scan order is preserved");
        eq(s.wpThumbs, {}, "wpParse starts with an empty thumbnail map");
        eq(s.wpPreviews, {}, "wpParse starts with an empty preview map");
        eq(s.wpFiles.length, 5, "favourites first, then scan entries; absent favourite skipped");
        eq(s.wpFiles[0], { path: "/fav/a.png", name: "a", fav: true, video: false, thumb: "", preview: "" }, "favourite first row");
        eq(s.wpFiles[1].path, "/fav/missing.png", "existing out-of-folder favourite kept");
        eq(s.wpFiles[2].path, "/pics/z.png", "in-folder favourite stays in favourite order");
        eq(s.wpFiles[3], { path: "/pics/a.mp4", name: "a", fav: false, video: true,
                           thumb: "", preview: "" }, "video row before thumb merge");
        eq(s.wpFiles[4].path, "/pics/B.PNG", "non-favourite scan entry last");

        s.wpQuery = " A ";
        eq(s.wpShown.length, 2, "case-insensitive trimmed query");
        eq(s.wpShown[0].path, "/fav/a.png", "wpShown preserves favourite order");
        eq(s.wpShown[1].path, "/pics/a.mp4", "wpShown preserves scan order");
        s.wpQuery = "zzz";
        eq(s.wpShown, [], "no query match is empty");
        s.wpQuery = "";

        s.wpMergeThumbs("T:/pics/a.mp4\t/cache/merged.jpg\nT:/pics/B.PNG\t/cache/b.jpg\nnonsense\n");
        eq(s.wpThumbs["/pics/a.mp4"], "/cache/merged.jpg", "merge updates one thumbnail");
        eq(s.wpThumbs["/pics/B.PNG"], "/cache/b.jpg", "merge adds a thumbnail");
        eq(s.wpFiles[3].thumb, "/cache/merged.jpg", "merge updates row thumbnail");

        s.wpParse("A:/pics/one.png\nA:/pics/two.png");
        eq(s.wpThumbs, {}, "a new parse replaces the thumbnail map");
        eq(s.wpPreviews, {}, "a new parse replaces the preview map");
        eq(s.wpDirList, ["/pics/one.png", "/pics/two.png"], "new parse replaces the directory list");
    }

    function checkScan(s) {
        drain();
        s.dir = "";
        s.favs = ["/fav/one.png"];
        var mark = startMark();
        s.wpRefresh();
        var events = startedSince(mark);
        eq(events.length, 1, "one scan process per refresh");
        var command = events[0].command;
        eq(command.slice(0, 4), ["sh", "-c", command[2], "sh"], "scan runs through sh -c");
        eq(command[4], "/tmp/lerp-test/Pictures/Wallpapers", "blank dir scans the default folder");
        eq(command[5], "1", "blank dir may create the default folder");
        eq(command[6], "/fav/one.png", "favourites are scan arguments");
        var script = String(command[2]);
        has(script, "mkdir -p \"$d\"", "scan creates only the default folder");
        has(script, "find -L \"$d\" -maxdepth 3 -type f", "scan uses find -L maxdepth 3");
        has(script, "jpe?g|png|webp|bmp|gif|mp4|webm|mkv|mov|m4v", "scan extension filter");
        has(script, "sort -V", "scan version sort");
        has(script, "sed \"s/^/A:/\"", "scan prefixes files with A:");
        has(script, "echo \"F:$f\"", "scan reports existing favourites");
        has(script, "exit 0", "scan always exits zero");
        var process = events[0].process;
        s.wpRefresh();
        eq(startedSince(mark).length, 1, "refresh while a scan runs is a no-op");

        var thumbMark = startMark();
        finish(process, 0, [
            "A:/pics/z.png",
            "A:/pics/a.mp4",
            "A:/pics/B.PNG",
            "F:/fav/one.png"
        ].join("\n") + "\n");
        eq(s.wpDirList, ["/pics/z.png", "/pics/a.mp4", "/pics/B.PNG"], "scan result parsed in order");
        eq(s.wpFiles[0].path, "/fav/one.png", "favourite is first even though out of folder");
        eq(s.wpFiles[0].fav, true, "favourite flag");
        eq(s.wpFiles[1].path, "/pics/z.png", "scan entries follow favourites");
        eq(s.wpFiles[1].fav, false, "scan entry not favourite");

        var thumbEvents = startedSince(thumbMark);
        eq(thumbEvents.length, 1, "video scan starts one thumbnail build");
        var thumbCommand = thumbEvents[0].command;
        eq(thumbCommand[0], "sh", "thumbnail build shell");
        eq(thumbCommand[4], "/pics/a.mp4", "thumbnail build receives each video");
        var thumbScript = String(thumbCommand[2]);
        has(thumbScript, "${XDG_CACHE_HOME:-$HOME/.cache}/lerp/thumbs", "thumbnail cache root");
        has(thumbScript, "stat -c %Y", "thumbnail key uses mtime seconds");
        has(thumbScript, "cut -c1-16", "thumbnail key is 16 hex characters");
        has(thumbScript, "-ss 1 -i \"$v\" -frames:v 1 -vf \"scale=360:-2\"", "thumbnail extraction");
        has(thumbScript, "printf \"T:%s\\t%s\\n\"", "thumbnail output tag");
        has(thumbScript, "[ ! -s \"$w\" ]", "prepare only when the preview is absent");
        has(thumbScript, "[ -x ", "prepare only for an executable helper");
        has(thumbScript, "--prepare", "executable helper is asked to prepare a preview");
        has(thumbScript, "setsid nice -n 15", "prepare runs detached at low priority");

        s.wpParse("A:/pics/a.mp4\nA:/pics/b.mp4\n");
        eq(startedSince(thumbMark).length, 1, "a second video parse does not start another thumbnail build");
        finish(thumbEvents[0].process, 0, "T:/pics/a.mp4\t/cache/merged.jpg\nT:/pics/b.mp4\t/cache/b.jpg\n");
        eq(s.wpThumbs["/pics/a.mp4"], "/cache/merged.jpg", "thumbnail stdout merged into the map");
        eq(s.wpThumbs["/pics/b.mp4"], "/cache/b.jpg", "second thumbnail merged");
        drain();

        s.wpStatus = "old error";
        s.wpSetDir("  /missing  ");
        eq(s.dir, "/missing", "wpSetDir trims");
        eq(s.wpStatus, "", "wpSetDir clears the status");
        var missing = startedSince(startMark() - 1);
        var running = runningMatching("find -L");
        eq(running.length, 1, "wpSetDir starts a scan");
        eq(running[0].command[4], "/missing", "non-blank dir is scanned as given");
        eq(running[0].command[5], "0", "non-blank dir is never created");
        finish(running[0], 0, "");
        eq(s.wpDirList, [], "missing folder yields an empty list");
        eq(s.wpStatus, "", "missing folder is not an error");
        drain();
    }

    function checkStoreWrites(s) {
        s.wallpaperPath = "/base.png";
        s.dir = "/base";
        s.favs = [];
        s.cmd = "";
        s.video = "";
        s.restorePath = "/base.png";
        s.pairLight = "";
        s.pairDark = "";
        s.appearance = "auto";
        FakeClock.advance(400);
        Settings.patches = [];

        s.wallpaperPath = "/deb.png";
        eq(Settings.patches.length, 0, "debounce holds the local write");
        FakeClock.advance(399);
        eq(Settings.patches.length, 0, "no write before 400 ms");
        FakeClock.advance(1);
        eq(Settings.patches.length, 1, "one coalesced write at 400 ms");
        eq(Settings.patches[0].section, "bar", "wallpaper keys live in bar");
        eq(keys(Settings.patches[0].values), ["wallpaperPath"], "delta contains only the changed key");
        eq(Settings.patches[0].values.wallpaperPath, "/deb.png", "delta value");
        Settings.patches = [];

        s.video = "/deb.mp4";
        Settings.bar = merge(Settings.bar, { wallpaperDir: "/other-writer" });
        FakeClock.advance(400);
        eq(Settings.patches.length, 1, "pending local write after an external store change");
        eq(keys(Settings.patches[0].values), ["wallpaperVideo"], "unrelated store key is not resent");
        Settings.patches = [];
        FakeClock.advance(400);
        eq(Settings.patches.length, 0, "an empty delta performs no write");

        s.cmd = "pending-cmd";
        Settings.bar = merge(Settings.bar, { wallpaperPath: "/store-older.png" });
        Settings.generation = Settings.generation + 1;
        FakeClock.flush();
        eq(Settings.patches.length, 1, "pending local write flushed before the store load");
        eq(Settings.patches[0].values.wallpaperCmd, "pending-cmd", "flushed write carries its own key");
        eq(s.wallpaperPath, "/store-older.png", "store load after the flush wins");
        eq(s.cmd, "pending-cmd", "the flushed value was not undone");
        Settings.patches = [];

        Settings.ready = false;
        Settings.bar = { wallpaperPath: "/not-yet.png" };
        Settings.generation = Settings.generation + 1;
        FakeClock.flush();
        eq(s.wallpaperPath, "/store-older.png", "ready false suppresses loading");
        Settings.ready = true;
        FakeClock.flush();
        eq(s.wallpaperPath, "/not-yet.png", "ready true loads the latest store");
    }

    function checkStartupTimers(s) {
        drain();
        s.video = "";
        s.cmd = "";
        s.restorePath = "/startup-restore.png";
        s.pairLight = "";
        s.pairDark = "";
        s.appearance = "auto";
        advanceTo(1500);
        var scans = runningMatching("find -L");
        eq(scans.length, 1, "startup scan at 1500 ms");
        finish(scans[0], 0, "A:/pics/startup.png\n");
        eq(s.wpDirList, ["/pics/startup.png"], "startup scan parsed");
        advanceTo(2500);
        eq(runningMatching("awww img").length, 0, "appearance one-shot no-ops without a pair");
        advanceTo(3500);
        var restores = runningMatching("[ -f \"$1\" ]");
        eq(restores.length, 1, "restore runs at 3500 ms");
        has(joinText(restores[0].command), "awww query", "still restore can skip an already-shown picture");
        finish(restores[0], 0, "");
        eq(s.wallpaperPath, "/startup-restore.png", "zero-exit restore commits the pending path");
    }

    function checkStill(s) {
        drain();
        s.wpDirList = [];
        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";
        s.cmd = "";
        s.video = "";
        s.wallpaperPath = "/base.png";
        s.restorePath = "/base.png";
        var mark = startMark(), before = applied;

        s.wpApply("/pics/still-one.png");
        var events = startedSince(mark);
        eq(events.length, 1, "still apply starts one process");
        var command = events[0].command;
        eq(command.slice(0, 4), ["sh", "-c", command[2], "sh"], "still apply runs through sh -c");
        eq(command[4], "/pics/still-one.png", "still path is $1");
        var script = String(command[2]);
        has(script, "$cfg/lerp/wallpaper-video", "still apply stops by removing the source marker");
        has(script, "wallpaper-video-play", "still apply removes the playback marker");
        has(script, "wallpaper-video-glass", "still apply removes the glass marker");
        has(script, "${XDG_CACHE_HOME:-$HOME/.cache}/lerp/wallsup.pid", "still apply reads the watchdog pid");
        has(script, "kill -TERM -- \"-$g\"", "still apply stops the watchdog group");
        has(script, "pkill -CONT -x mpvpaper", "still apply continues a paused mpvpaper");
        has(script, "pkill -TERM -x mpvpaper", "still apply terminates mpvpaper");
        has(script, "pkill -KILL -x mpvpaper", "still apply kills a stubborn mpvpaper");
        has(script, "setsid awww-daemon", "still apply starts the awww daemon");
        has(script, "awww query", "still apply probes the daemon");
        has(script, "awww img \"$p\" --transition-type fade --transition-duration 0.7", "awww fade apply");
        has(script, "swww img \"$p\"", "swww fallback");
        has(script, "hyprctl hyprpaper wallpaper \",$p\"", "hyprpaper fallback");
        has(script, "hyprctl hyprpaper preload \"$p\"", "hyprpaper preload retry");
        var swaybgAt = script.indexOf("pgrep -x swaybg");
        var failAt = script.indexOf("no wallpaper daemon accepted the image");
        check(swaybgAt >= 0 && swaybgAt < failAt,
              "swaybg fallback precedes the final failure");
        has(script, "swaybg -i \"$p\" -m fill", "swaybg fallback");
        has(script, "no wallpaper daemon accepted the image (tried awww, swww, hyprpaper, swaybg)",
            "final fallback failure message");
        has(script, "notify-send \"Wallpaper\"", "final fallback notification");

        s.wpApply("/pics/still-two.png");
        s.wpRestore();
        s.wpApplyAppearance();
        eq(startedSince(mark).length, 1, "apply/restore/appearance are no-ops while a still runs");

        finish(events[0].process, 1, "", "daemon said no");
        eq(s.wpStatus, "daemon said no", "failure status is the collected stderr");
        eq(s.wallpaperPath, "/base.png", "failure keeps wallpaperPath");
        eq(s.restorePath, "/base.png", "failure keeps restorePath");
        eq(applied, before + 1, "wallpaperApplied fires on a failed inline exit");

        mark = startMark();
        s.wpApply("/pics/fail.png");
        var fail = startedSince(mark)[0];
        finish(fail.process, 1, "", "");
        eq(s.wpStatus, "Could not set the wallpaper.", "generic failure status");
        eq(s.wallpaperPath, "/base.png", "generic failure keeps the old path");

        mark = startMark();
        before = applied;
        s.wpApply("/pics/ok.png");
        var ok = startedSince(mark)[0];
        finish(ok.process, 0, "applied with: awww\n", "");
        eq(s.wallpaperPath, "/pics/ok.png", "success commits wallpaperPath");
        eq(s.restorePath, "/pics/ok.png", "success commits restorePath");
        eq(s.video, "", "still success clears video");
        eq(s.wpStatus, "", "success clears status");
        eq(applied, before + 1, "wallpaperApplied fires on a successful inline exit");

        s.cmd = "  my-setter --image {} --tag {}  ";
        mark = startMark();
        s.wpApply("/pics/custom.png");
        var custom = startedSince(mark)[0];
        var customScript = String(custom.command[2]);
        has(customScript, "pkill -TERM -x mpvpaper", "custom command keeps the video-stop preamble");
        has(customScript, "my-setter --image \"$1\" --tag \"$1\"", "every {} is replaced with the quoted path");
        lacks(customScript, "no wallpaper daemon accepted the image", "custom command has no auto fallback");
        finish(custom.process, 0, "", "");
        eq(s.wallpaperPath, "/pics/custom.png", "custom command success commits");

        s.cmd = "";
        mark = startMark();
        s.wpApply("/pics/auto.png");
        finish(startedSince(mark)[0].process, 0, "applied with: awww\n", "");
        eq(s.wallpaperPath, "/pics/auto.png", "auto chain success commits");
    }

    function checkVideo(s) {
        drain();
        s.wpDirList = [];
        s.cmd = "";
        s.wallpaperPath = "/pics/ok.png";
        s.restorePath = "/pics/ok.png";
        s.video = "";
        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";
        var mark = startMark(), before = applied;

        s.wpApply("/vids/clip.MP4");
        var events = startedSince(mark);
        eq(events.length, 1, "video apply starts one process");
        var helper = Paths.config("hypr-lerp/scripts/lerp-setwall.sh");
        eq(events[0].command, [helper, "/vids/clip.MP4"], "video runs the helper directly");
        s.wpApply("/pics/other.png");
        eq(startedSince(mark).length, 1, "video apply is gated while the helper runs");

        finish(events[0].process, 1, "", "ffmpeg missing");
        eq(s.wpStatus, "ffmpeg missing", "video failure status");
        eq(s.video, "", "video failure keeps the old video");
        eq(s.wallpaperPath, "/pics/ok.png", "video failure keeps wallpaperPath");
        eq(applied, before, "video apply does not emit wallpaperApplied");

        mark = startMark();
        s.wpApply("/vids/clip.MP4");
        finish(startedSince(mark)[0].process, 0, "noise\n/frames/clip.png\n", "");
        eq(s.video, "/vids/clip.MP4", "video success commits the source");
        eq(s.wallpaperPath, "/frames/clip.png", "video success adopts the last stdout line");
        eq(s.wpStatus, "", "video success clears status");
        eq(applied, before, "video success still emits no wallpaperApplied");

        mark = startMark();
        s.wpApply("/vids/empty.mp4");
        finish(startedSince(mark)[0].process, 0, "", "");
        eq(s.video, "/vids/empty.mp4", "empty stdout still commits the video");
        eq(s.wallpaperPath, "/frames/clip.png", "empty stdout leaves wallpaperPath alone");

        s.pairLight = "/pics/Light.png";
        s.pairDark = "/pics/Dark.png";
        s.wpAppliedPair = "/pics/Dark.png";
        mark = startMark();
        s.wpApply("/vids/clearpair.mp4");
        eq(s.pairLight, "", "video apply clears pairLight");
        eq(s.pairDark, "", "video apply clears pairDark");
        eq(s.wpAppliedPair, "", "video apply clears wpAppliedPair");
        finish(startedSince(mark)[0].process, 0, "/frames/clearpair.png\n", "");

        mark = startMark();
        s.wpApply("/pics/still-after-video.png");
        finish(startedSince(mark)[0].process, 0, "", "");
        eq(s.video, "", "still success clears active video");
        eq(s.wallpaperPath, "/pics/still-after-video.png", "still success commits path");
    }

    function checkPairs(s) {
        drain();
        s.wpParse("A:/pics/Wall-Light.png\nA:/pics/Wall-Dark.jpg\nA:/pics/Other.png");
        s.cmd = "should-not-run {}";
        s.video = "";
        s.appearance = "auto";
        s.wpAppliedPair = "";
        s.wallpaperPath = "/pics/base.png";
        s.restorePath = "/pics/base.png";
        Settings.bar = merge(Settings.bar, { darkMode: true });
        var mark = startMark();

        s.wpApply("/pics/Wall-Light.png");
        eq(s.pairLight, "/pics/Wall-Light.png", "pair detection stores light");
        eq(s.pairDark, "/pics/Wall-Dark.jpg", "pair detection stores dark");
        eq(s.wpAppliedPair, "", "pair detection clears the applied marker");
        var events = startedSince(mark);
        eq(events.length, 1, "pair apply starts the appearance apply");
        eq(events[0].command[4], "/pics/Wall-Dark.jpg", "auto applies dark when darkMode is true");
        lacks(String(events[0].command[2]), "should-not-run", "pair apply ignores a custom cmd");
        has(String(events[0].command[2]), "awww img \"$p\"", "pair apply uses the automatic awww chain");
        finish(events[0].process, 0, "", "");
        eq(s.wallpaperPath, "/pics/Wall-Dark.jpg", "pair success commits the chosen path");
        eq(s.wpAppliedPair, "/pics/Wall-Dark.jpg", "pair success records the applied pair");

        mark = startMark();
        s.wpApplyAppearance();
        eq(startedSince(mark).length, 0, "applying the pair already on screen is a no-op");

        mark = startMark();
        Settings.bar = merge(Settings.bar, { darkMode: false });
        eq(s.darkMode, false, "darkMode follows the store");
        events = startedSince(mark);
        eq(events.length, 1, "auto mode reacts to darkMode becoming false");
        eq(events[0].command[4], "/pics/Wall-Light.png", "auto applies light when darkMode is false");
        finish(events[0].process, 0, "", "");
        eq(s.wpAppliedPair, "/pics/Wall-Light.png", "light pair committed");

        mark = startMark();
        s.appearance = "dark";
        events = startedSince(mark);
        eq(events.length, 1, "forced dark appearance applies");
        eq(events[0].command[4], "/pics/Wall-Dark.jpg", "forced dark chooses the dark path");
        finish(events[0].process, 0, "", "");
        mark = startMark();
        s.appearance = "light";
        events = startedSince(mark);
        eq(events.length, 1, "forced light appearance applies");
        eq(events[0].command[4], "/pics/Wall-Light.png", "forced light chooses the light path");
        finish(events[0].process, 0, "", "");

        s.appearance = "auto";
        s.wpAppliedPair = "";
        s.weather = {
            daily: {
                sunrise: ["2024-01-01T08:00:00"],
                sunset: ["2024-01-01T17:00:00"]
            }
        };
        s.appearance = "dynamic";
        drain();
        s.wpAppliedPair = "";
        var now = new Date();
        var minutes = now.getHours() * 60 + now.getMinutes();
        var expected = (minutes >= 480 && minutes < 1020) ? "/pics/Wall-Light.png" : "/pics/Wall-Dark.jpg";
        mark = startMark();
        s.wpApplyAppearance();
        events = startedSince(mark);
        eq(events.length, 1, "dynamic appearance applies once");
        eq(events[0].command[4], expected, "dynamic uses sunrise/sunset");
        finish(events[0].process, 0, "", "");

        s.weather = { daily: { sunrise: ["junk"], sunset: ["junk"] } };
        s.wpAppliedPair = "";
        expected = (minutes >= 390 && minutes < 1110) ? "/pics/Wall-Light.png" : "/pics/Wall-Dark.jpg";
        mark = startMark();
        s.wpApplyAppearance();
        events = startedSince(mark);
        eq(events[0].command[4], expected, "malformed weather falls back to 06:30/18:30");
        finish(events[0].process, 0, "", "");

        s.pairLight = "";
        s.pairDark = "";
        s.appearance = "auto";
        mark = startMark();
        s.wpApplyAppearance();
        eq(startedSince(mark).length, 0, "no pair means appearance is a no-op");

        Settings.bar = merge(Settings.bar, { darkMode: true });
        s.pairLight = "/pics/Wall-Light.png";
        s.pairDark = "/pics/Wall-Dark.jpg";
        s.video = "/vids/active.mp4";
        s.wpAppliedPair = "";
        mark = startMark();
        s.wpApplyAppearance();
        events = startedSince(mark);
        eq(events.length, 1, "pair apply while a video is active");
        has(String(events[0].command[2]), "pkill -TERM -x mpvpaper", "pair apply stops the video first");
        finish(events[0].process, 0, "", "");
        eq(s.video, "", "pair success clears the active video");
        eq(s.wallpaperPath, "/pics/Wall-Dark.jpg", "pair after video commits the still");

        drain();
        s.video = "";
        s.cmd = "";
        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";
        s.wallpaperPath = "/pics/Wall-Light.png";
        s.appearance = "auto";
        Settings.bar = merge(Settings.bar, { darkMode: true });
        mark = startMark();
        s.wpParse("A:/pics/Wall-Light.png\nA:/pics/Wall-Dark.jpg\n");
        events = startedSince(mark);
        eq(events.length, 1, "a scan that reveals the pair applies it without a pick");
        eq(s.pairLight, "/pics/Wall-Light.png", "startup pair detection stores light");
        eq(s.pairDark, "/pics/Wall-Dark.jpg", "startup pair detection stores dark");
        eq(events[0].command[4], "/pics/Wall-Dark.jpg", "startup pair detection applies the dark variant");
        finish(events[0].process, 0, "", "");
        eq(s.wpAppliedPair, "/pics/Wall-Dark.jpg", "startup pair detection commits the applied variant");
    }

    function checkGaming(s) {
        drain();
        s.weather = null;
        s.pairLight = "/pics/Wall-Light.png";
        s.pairDark = "/pics/Wall-Dark.jpg";
        s.wpAppliedPair = "";
        s.appearance = "dynamic";
        drain();
        s.wpAppliedPair = "";
        s.gaming = true;
        var mark = startMark();
        FakeClock.advance(60000);
        eq(startedSince(mark).length, 0, "gaming stops the 60 s dynamic timer");
        s.gaming = false;
        FakeClock.advance(60000);
        check(startedSince(mark).length >= 1, "leaving gaming resumes the dynamic timer");
        drain();
        s.gaming = true;
        mark = startMark();
        FakeClock.advance(60000);
        eq(startedSince(mark).length, 0, "gaming stops it again");
        s.gaming = false;
        s.appearance = "auto";
        drain();
    }

    function checkRestore(s) {
        drain();
        s.pairLight = "/pics/Wall-Light.png";
        s.pairDark = "/pics/Wall-Dark.jpg";
        s.video = "";
        s.restorePath = "/pics/restore.png";
        var mark = startMark();
        s.wpRestore();
        eq(startedSince(mark).length, 0, "restore is a no-op while a pair is active");
        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";

        s.video = "/vids/restore.mp4";
        mark = startMark();
        s.wpRestore();
        var events = startedSince(mark);
        eq(events.length, 1, "video restore starts one process");
        eq(events[0].command.slice(0, 4), ["sh", "-c", "[ -x \"$1\" ] && exec \"$1\" \"$2\"", "sh"],
           "video restore guards the helper executable");
        eq(events[0].command[4], Paths.config("hypr-lerp/scripts/lerp-setwall.sh"),
           "video restore passes the installed helper");
        eq(events[0].command[5], "/vids/restore.mp4", "video restore passes the video");
        finish(events[0].process, 0, "/frames/restored.png\n", "");
        eq(s.video, "/vids/restore.mp4", "video restore keeps the video source");
        eq(s.wallpaperPath, "/frames/restored.png", "video restore adopts the frame");

        mark = startMark();
        s.wpRestore();
        finish(startedSince(mark)[0].process, 1, "", "helper not executable");
        eq(s.wpStatus, "helper not executable", "missing helper failure status");
        eq(s.video, "/vids/restore.mp4", "missing helper keeps video state");

        s.video = "";
        s.restorePath = "/pics/custom-restore.png";
        s.cmd = "setter {}";
        mark = startMark();
        s.wpRestore();
        events = startedSince(mark);
        var customScript = String(events[0].command[2]);
        has(customScript, "[ -f \"$1\" ] || exit 0", "custom restore skips a missing file");
        has(customScript, "setter \"$1\"", "custom restore substitutes {}");
        has(customScript, "pkill -TERM -x mpvpaper", "custom restore stops video first");
        finish(events[0].process, 0, "", "");
        eq(s.wallpaperPath, "/pics/custom-restore.png", "custom restore commits on zero");

        s.cmd = "";
        s.restorePath = "/pics/default-restore.png";
        mark = startMark();
        s.wpRestore();
        events = startedSince(mark);
        var defaultScript = String(events[0].command[2]);
        has(defaultScript, "[ -f \"$1\" ] || exit 0", "default restore skips a missing file");
        has(defaultScript, "awww query 2>/dev/null | grep -qF -- \"$1\"", "default restore skips an already-shown picture");
        has(defaultScript, "awww img \"$p\"", "default restore uses the awww chain");
        finish(events[0].process, 0, "", "");
        eq(s.wallpaperPath, "/pics/default-restore.png", "zero-exit restore without output commits the pending path");

        s.restorePath = "/pics/busy-restore.png";
        mark = startMark();
        s.wpRestore();
        var busy = startedSince(mark);
        eq(busy.length, 1, "restore starts");
        s.wpApply("/pics/busy-apply.png");
        s.wpRestore();
        s.wpApplyAppearance();
        eq(startedSince(mark).length, 1, "restore/apply are no-ops while another apply runs");
        finish(busy[0].process, 0, "", "");
        drain();

        s.restorePath = "";
        mark = startMark();
        s.wpRestore();
        eq(startedSince(mark).length, 0, "empty restore path is a no-op");
    }

    function checkPicker(s) {
        drain();
        s.wpOpen = false;
        s.wpStatus = "";
        var mark = startMark();
        s.wpToggle();
        eq(s.wpOpen, true, "wpToggle opens");
        eq(runningMatching("find -L").length, 1, "opening triggers a scan");
        drain();
        mark = startMark();
        s.wpToggle();
        eq(s.wpOpen, false, "wpToggle closes");
        eq(startedSince(mark).length, 0, "closing does not scan");

        s.wpStatus = "old";
        s.wpSetDir("  /newdir/  ");
        eq(s.dir, "/newdir/", "wpSetDir trims");
        eq(s.wpDirEff, "/newdir", "wpDirEff strips the trailing slash");
        eq(s.wpStatus, "", "wpSetDir clears status");
        var scans = runningMatching("find -L");
        eq(scans.length, 1, "wpSetDir scans");
        eq(scans[0].command[4], "/newdir", "wpSetDir scans the resolved directory");
        finish(scans[0], 0, "A:/newdir/a.png\n");

        s.wpParse("A:/pics/one.png\nA:/pics/two.png\n");
        s.favs = ["/pics/two.png"];
        s.wpToggleFav("/pics/one.png");
        eq(s.favs, ["/pics/two.png", "/pics/one.png"], "favourite appended");
        eq(s.wpFiles[0].path, "/pics/two.png", "stored favourite still first");
        eq(s.wpFiles[1].fav, true, "new favourite rebuilt immediately");
        s.wpToggleFav("/pics/two.png");
        eq(s.favs, ["/pics/one.png"], "favourite removed");
        s.wpToggleFav("/pics/one.png");
        eq(s.favs, [], "favourite toggled off");
        s.wpToggleFav("/pics/one.png");
        eq(s.favs, ["/pics/one.png"], "favourite toggled back on");
        FakeClock.advance(400);
        var favPatch = null;
        for (var i = 0; i < Settings.patches.length; i++)
            if (Settings.patches[i].values.wallpaperFavs !== undefined) favPatch = Settings.patches[i];
        check(favPatch !== null, "favourite change persists through Settings");
        eq(favPatch.values.wallpaperFavs, ["/pics/one.png"], "persisted favourites match");

        s.dir = "/pics";
        s.wpStatus = "";
        s.wpOpen = true;
        mark = startMark();
        s.wpPickFolder();
        eq(s.wpOpen, false, "folder dialog hides the overlay");
        var picks = runningMatching("zenity");
        eq(picks.length, 1, "folder dialog process");
        var pickScript = String(picks[0].command[2]);
        has(pickScript, "zenity --file-selection --directory", "zenity picker");
        has(pickScript, "kdialog --getexistingdirectory", "kdialog fallback");
        has(pickScript, "yad --file --directory", "yad fallback");
        has(pickScript, "echo \"!nopicker\"", "no-picker marker");
        eq(picks[0].command[4], "/pics", "dialog starts in the current folder");
        finish(picks[0], 0, "!nopicker\n");
        eq(s.wpStatus, "No folder dialog found (install zenity or kdialog) - type the path instead.",
           "no picker status text");
        eq(s.wpOpen, true, "overlay reopens after the dialog");
        eq(runningMatching("find -L").length, 1, "picker refreshes after the dialog");
        drain();

        s.dir = "/pics";
        s.wpStatus = "";
        s.wpOpen = true;
        mark = startMark();
        s.wpPickFolder();
        finish(runningMatching("zenity")[0], 0, "\n");
        eq(s.dir, "/pics", "cancelled dialog keeps the folder");
        eq(s.wpOpen, true, "cancelled dialog reopens the overlay");
        eq(runningMatching("find -L").length, 1, "cancelled dialog still refreshes");
        drain();

        s.wpOpen = true;
        mark = startMark();
        s.wpPickFolder();
        finish(runningMatching("zenity")[0], 0, "/chosen\n");
        eq(s.dir, "/chosen", "chosen folder is stored");
        eq(s.wpStatus, "", "chosen folder clears the status");
        eq(s.wpOpen, true, "chosen folder reopens the overlay");
        eq(runningMatching("find -L").length, 1, "chosen folder scans");
        drain();

        s.dir = "/definitely/missing/wallpapers";
        s.wpStatus = "";
        s.wpOpen = true;
        mark = startMark();
        s.wpPickFolder();
        eq(s.wpOpen, false, "missing-folder dialog hides the overlay");
        var missingPick = runningMatching("zenity")[0];
        var missingScript = String(missingPick.command[2]);
        eq(missingPick.command[4], "/definitely/missing/wallpapers",
           "the configured missing folder is passed for fallback resolution");
        has(missingScript, 'd="$1"; [ -d "$d" ] || d="$HOME"',
            "a missing current folder falls back to HOME");
        has(missingScript, '--filename="$d/"', "the dialog receives the resolved folder");
        lacks(missingScript, '--filename="$1/"', "the dialog never receives the raw missing path");
        var fallbackAt = missingScript.indexOf('[ -d "$d" ] || d="$HOME"');
        var dialogAt = missingScript.indexOf("zenity --file-selection");
        check(fallbackAt >= 0 && fallbackAt < dialogAt,
              "the HOME fallback runs before the folder dialog");
        finish(missingPick, 0, "\n");
        eq(s.dir, "/definitely/missing/wallpapers", "cancelled fallback dialog keeps the configured folder");
        drain();
    }

    function checkIpc(s) {
        drain();
        var ipc = IpcHandlerRegistry.forTarget("wallpapers");
        check(ipc !== null, "wallpapers IPC handler is registered");
        eq(ipc.target, "wallpapers", "IPC target");

        s.wpOpen = false;
        var mark = startMark();
        ipc.toggle();
        eq(s.wpOpen, true, "IPC toggle opens");
        eq(runningMatching("find -L").length, 1, "IPC toggle open scans");
        drain();
        ipc.close();
        eq(s.wpOpen, false, "IPC close");
        ipc.open();
        eq(s.wpOpen, true, "IPC open opens");
        eq(runningMatching("find -L").length, 1, "IPC open scans");
        drain();
        mark = startMark();
        ipc.open();
        eq(startedSince(mark).length, 0, "IPC open is idempotent while open");
        ipc.close();

        var before = s.appearance;
        ipc.appearance("bogus");
        eq(s.appearance, before, "invalid IPC appearance is a no-op");
        ipc.appearance("dark");
        eq(s.appearance, "dark", "valid IPC appearance assigned");

        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";
        s.wpDirList = [];
        mark = startMark();
        ipc.set("/pics/ipc.png");
        var events = startedSince(mark);
        eq(events.length, 1, "IPC set starts an apply");
        eq(events[0].command[4], "/pics/ipc.png", "IPC set passes the path");
        finish(events[0].process, 0, "", "");
        eq(s.wallpaperPath, "/pics/ipc.png", "IPC set commits");
        s.appearance = "auto";
    }

    function checkLockContract(s) {
        drain();
        s.pairLight = "";
        s.pairDark = "";
        s.wpAppliedPair = "";
        s.cmd = "";
        s.wpDirList = [];
        s.restorePath = "/pics/lock-still.png";
        s.video = "";
        var mark = startMark();
        s.wpApply("/pics/lock-still.png");
        var stillScript = String(startedSince(mark)[0].command[2]);
        finish(startedSince(mark)[0].process, 0, "", "");
        FakeClock.advance(400);

        s.wpApply("/vids/lock-video.mp4");
        var videoEvent = startedSince(mark)[startedSince(mark).length - 1];
        finish(videoEvent.process, 0, "/frames/lock.png\n", "");
        FakeClock.advance(400);

        has(stillScript, "$cfg/lerp/wallpaper-video", "lock marker path visible in the still command");
        has(stillScript, "wallpaper-video-play", "lock playback marker visible");
        eq(Settings.bar.wallpaperPath, "/frames/lock.png", "lock reads the committed frame path from bar");
        eq(Settings.bar.wallpaperVideo, "/vids/lock-video.mp4", "lock reads the active video from bar");
        eq(Settings.bar.wpRestorePath, "/pics/lock-still.png", "lock still restore path is persisted");
        check(s.storeKeys.indexOf("wallpaperVideo") >= 0, "video key is owned");
        check(s.storeKeys.indexOf("wpRestorePath") >= 0, "restore key is owned");
        check(s.storeKeys.indexOf("wallpaperPath") >= 0, "wallpaper path key is owned");
        idle("lock contract");
    }

    function drain() {
        var guard = 0;
        while (guard++ < 30) {
            var running = ProcessRegistry.running();
            if (running.length === 0) return;
            for (var i = 0; i < running.length; i++) running[i].finish(0, "", "");
        }
    }

    function finishRun() {
        idle("end of test");
        console.log("backend-wallpaper: " + checks + " behaviour checks");
        console.log("backend-wallpaper: ok");
        Qt.exit(0);
    }

    function run() {
        Settings.ready = false;
        Settings.bar = {};
        Settings.generation = 0;
        Settings.patches = [];
        Quickshell.home = "/tmp/lerp-test";
        var s = WallpaperService;
        s.wallpaperApplied.connect(function () { applied = applied + 1; });

        checkDefaults(s);
        checkStoreLoad(s);
        checkPure(s);
        checkParse(s);
        checkScan(s);
        checkStartupTimers(s);
        checkStoreWrites(s);
        checkStill(s);
        checkVideo(s);
        checkPairs(s);
        checkGaming(s);
        checkRestore(s);
        checkPicker(s);
        checkIpc(s);
        checkLockContract(s);
        finishRun();
    }

    Component.onCompleted: {
        try {
            run();
        } catch (e) {
            console.error("backend-wallpaper: " + e);
            console.error("backend-wallpaper: " + (e && e.stack ? e.stack : ""));
            Qt.exit(2);
        }
    }
}
