// Behaviour smoke for the real LerpSettings/SettingsFacade.qml.
//
// Run by settings-store.test.sh with the B5 fakes: a recording Process, a read-only
// SettingsStore, fake Paths/Settings and a fake `qs` on PATH. The facade is
// copied to a temp app directory and imported through its real qmldir
// singleton registration. Assertions are argv/queue/error/glass behaviour only.
import QtQuick
import Quickshell
import Quickshell.Io
import SettingsCore
import B5Env
import "../app" as App
import "B5Assert.js" as B5

Item {
    id: smoke
    visible: false
    width: 1
    height: 1

    property int checks: 0
    property var failures: []
    property var steps: []
    property int stepIndex: 0
    property string observedGlass: App.SettingsFacade.glassMode()

    function check(condition, message) { B5.check(smoke, condition, message); }
    function eq(actual, expected, message) { B5.eq(smoke, actual, expected, message); }
    function argvEq(actual, expected, message) { B5.argv(smoke, actual, expected, message); }

    function facade() { return App.SettingsFacade; }
    function writer() { return App.SettingsFacade.writer; }
    function command() { return App.SettingsFacade.writer.command; }
    function finish(code, out, order, err) { return App.SettingsFacade.writer.finish(code, out, order, err); }

    function step(fn) { steps.push(fn); }
    function pushDrain(count) {
        for (var i = 0; i < count; i++) {
            step(function () {
                var w = writer();
                if (w.running) w.finish(0, "true");
            });
        }
    }
    function pushIdleCheck(label) {
        step(function () {
            check(!writer().running, label + ": a writer process is still running");
            eq(facade().writeQueue, [], label + ": writeQueue did not drain");
        });
    }

    function beginCase() {
        SettingsStore.resetFixture();
        SettingsStore.seed("bar", "showSeconds", false);
        SettingsStore.seed("dock", "iconSize", 48);
        SettingsStore.seedOverlay("dock", "DP-1", ({ iconSize: 60, _screen: "DP-1", _overlay: true }));
        var facade = smoke.facade();
        facade.writeError = "";
        writer().command = [];
        writer().resetLog();
        B5Procs.reset();
        check(!writer().running, "case started with a running writer");
        eq(facade.writeQueue, [], "case started with a pending queue");
    }

    function exactSet(section, key, value) {
        return ["qs", "-c", "Lerp", "ipc", "call", "config", "setJson", section, key,
                JSON.stringify(value)];
    }
    function exactPatch(section, value) {
        return ["qs", "-c", "Lerp", "ipc", "call", "config", "patch", section,
                JSON.stringify(value)];
    }
    function exactReset(section) {
        return ["qs", "-c", "Lerp", "ipc", "call", "config", "reset", section];
    }
    function exactFlush() {
        return ["qs", "-c", "Lerp", "ipc", "call", "config", "flush"];
    }
    function exactScreen(section, screen, key, value) {
        return ["qs", "-c", "Lerp", "ipc", "call", "config", "setForScreenJson",
                section, screen, key, JSON.stringify(value)];
    }

    function buildSurface() {
        step(function () {
            beginCase();
            var facade = smoke.facade();
            eq(facade.glassTintChoices,
               ["#17171a", "#f7f7f9", "#0a84ff", "#5e5ce6", "#bf5af2",
                "#ff375f", "#ff9f0a", "#ffd60a", "#30d158", "#64d2ff"],
               "the tint list or its order changed");
            eq(facade.maxPendingWrites, 32, "maxPendingWrites is not 32");
            eq(facade.writeError, "", "writeError does not start empty");
            eq(facade.writeQueue, [], "writeQueue does not start empty");
            check(Array.isArray(facade.writeQueue), "writeQueue is not an array");
            check(Array.isArray(facade.glassTintChoices), "glassTintChoices is not an array");
            check(typeof facade.configHome === "string", "configHome is not a string");
            check(typeof facade.path === "string", "path is not a string");
            check(typeof facade.ready === "boolean", "ready is not a bool");
            check(typeof facade.generation === "number", "generation is not an int");
            check(typeof facade.maxPendingWrites === "number", "maxPendingWrites is not an int");
            check(typeof facade.writeError === "string", "writeError is not a string");
            check(typeof facade.writer === "object", "writer is not a process object");
            eq(facade.writer.command, [], "writer has a command before any write");
            eq(facade.writer.running, false, "writer starts running");
            eq(facade.writer.starts, 0, "reading the surface started a process");
            eq(B5Procs.processes.length, 1, "the facade did not create exactly one Process");
            eq(facade.configHome, SettingsStore.configHome, "configHome is not forwarded");
            eq(facade.path, SettingsStore.path, "path is not forwarded");
            eq(facade.ready, true, "ready is not forwarded");
            eq(SettingsStore.readOnly, true, "the fake store is not read-only");
            eq(SettingsStore.totalMutations, 0, "the facade called a store mutator");
            eq(facade.generation, SettingsStore.generation, "generation is not forwarded");
            eq(facade.appearance, SettingsStore.appearance, "appearance is not forwarded");
            eq(facade.glass, SettingsStore.glass, "glass is not forwarded");
            eq(facade.bar, SettingsStore.bar, "bar is not forwarded");
            eq(facade.dock, SettingsStore.dock, "dock is not forwarded");
            eq(facade.widgets, SettingsStore.widgets, "widgets is not forwarded");
            eq(facade.tokens, SettingsStore.tokens, "tokens is not forwarded");
            eq(facade.plugins, SettingsStore.plugins, "plugins is not forwarded");
            eq(facade.titlebars, SettingsStore.titlebars, "titlebars is not forwarded");
            eq(facade.diagnostics, [], "diagnostics is not forwarded");
            eq(B5Files.views, [], "the facade created a FileView");
            check(typeof facade.glassLiquidOn === "undefined",
                  "the app facade grew glassLiquidOn");
            check(typeof facade.glassFrostOn === "undefined",
                  "the app facade grew glassFrostOn");
            check(typeof facade.screenChanged === "undefined",
                  "the app facade exposed the store's screenChanged signal");
        });
        step(function () {
            var facade = smoke.facade();
            eq(facade.defaultsAppearance(), SettingsStore.defaultsMap.appearance,
               "defaultsAppearance is not forwarded");
            eq(facade.defaultsBar(), SettingsStore.defaultsMap.bar,
               "defaultsBar is not forwarded");
            eq(facade.defaultsDock(), SettingsStore.defaultsMap.dock,
               "defaultsDock is not forwarded");
            eq(facade.defaultGlass(), SettingsStore.defaultsMap.glass,
               "defaultGlass is not forwarded");
            eq(facade.defaultsWidgets(), SettingsStore.defaultsMap.widgets,
               "defaultsWidgets is not forwarded");
            eq(facade.defaultsTitlebars(), SettingsStore.defaultsMap.titlebars,
               "defaultsTitlebars is not forwarded");
            eq(facade.defaultsPlugins(), SettingsStore.defaultsMap.plugins,
               "defaultsPlugins is not forwarded");
            eq(facade.defaultTokens(), SettingsStore.defaultsMap.tokens,
               "defaultTokens is not forwarded");
            SettingsStore.seed("bar", "showSeconds", true);
            eq(facade.get("bar", "showSeconds"), true, "get does not read the store");
            eq(facade.get("bar", "absent"), undefined, "get invented a missing value");
            eq(facade.forScreen("dock", "DP-1"), SettingsStore.overlays.dock["DP-1"],
               "forScreen does not forward the overlay snapshot");
            eq(facade.forScreen("dock", "DP-9"),
               ({ _globalOnly: [], _screen: "DP-9", _overlay: false }),
               "forScreen metadata is wrong");
            var before = SettingsStore.generation;
            eq(facade.reload(), true, "reload did not return the store result");
            eq(SettingsStore.reloadCalls, 1, "reload was not called exactly once");
            eq(SettingsStore.generation, before + 1, "reload did not bump generation");
            eq(writer().starts, 0, "reload started a process");
            eq(SettingsStore.mutatorCalls, [], "a read called a store mutator");
        });
        pushDrain(4);
        pushIdleCheck("surface");
    }

    function buildArgv() {
        step(function () {
            beginCase();
            eq(facade().set("bar", "showSeconds", true), true, "set did not report success");
            argvEq(command(), exactSet("bar", "showSeconds", true),
                   "set argv is wrong");
            eq(command().length, 10, "setJson must have 10 tokens");
            eq(command()[6], "setJson", "the action word is not at index 6");
            check(writer().running, "the first write did not dispatch synchronously");
            eq(facade().writeQueue, [], "the in-flight command is also in writeQueue");
            finish(0, "true");
        });
        step(function () {
            eq(facade().writeError, "", "a successful write set an error");
            var text = "a b\"c\nd";
            eq(facade().set("bar", "name", text), true, "string set was refused");
            argvEq(command(), exactSet("bar", "name", text), "string payload is not JSON-quoted");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "int", 0), true, "zero was refused");
            argvEq(command(), exactSet("num", "int", 0), "zero payload is wrong");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "negative", -1.5), true, "negative number was refused");
            argvEq(command(), exactSet("num", "negative", -1.5), "negative payload is wrong");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "null", null), true, "null was refused");
            argvEq(command(), exactSet("num", "null", null), "null payload is wrong");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "nan", NaN), true, "NaN was refused");
            argvEq(command(), exactSet("num", "nan", null), "NaN did not become null");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "inf", Infinity), true, "Infinity was refused");
            argvEq(command(), exactSet("num", "inf", null), "Infinity did not become null");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("num", "bool", false), true, "false was refused");
            argvEq(command(), exactSet("num", "bool", false), "false payload is wrong");
            finish(0, "true");
        });
        step(function () {
            var value = ({ a: 1, b: [true, null], c: { d: "x y" } });
            eq(facade().set("obj", "nested", value), true, "object was refused");
            argvEq(command(), exactSet("obj", "nested", value), "nested payload is wrong");
            finish(0, "true");
        });
        step(function () {
            eq(facade().set("obj", "array", [1, "two", false]), true, "array was refused");
            argvEq(command(), exactSet("obj", "array", [1, "two", false]), "array payload is wrong");
            finish(0, "true");
        });
        step(function () {
            beginCase();
            eq(facade().set("bar", "undefined", undefined), false, "set(undefined) was accepted");
            eq(writer().starts, 0, "set(undefined) started a process");
            eq(command(), [], "set(undefined) built an argv");
        });
        step(function () {
            eq(facade().patch("dock", ({})), false, "patch(empty) was accepted");
            eq(facade().patch("dock", []), false, "patch(array) was accepted");
            eq(facade().patch("dock", "text"), false, "patch(string) was accepted");
            eq(facade().patch("dock", 7), false, "patch(number) was accepted");
            eq(facade().patch("dock", null), false, "patch(null) was accepted");
            eq(writer().starts, 0, "a rejected patch started a process");
            eq(command(), [], "a rejected patch built an argv");
        });
        step(function () {
            eq(facade().patch("dock", ({ iconSize: 64 })), true, "patch(object) was refused");
            argvEq(command(), exactPatch("dock", ({ iconSize: 64 })), "patch argv is wrong");
            eq(command().length, 9, "patch must have 9 tokens");
            eq(command()[6], "patch", "patch action word moved");
            finish(0, "true");
        });
        step(function () {
            eq(facade().patch("dock", ({ a: undefined, b: undefined })), true,
               "an all-undefined patch did not pass the pre-check");
            argvEq(command(), exactPatch("dock", ({})), "an all-undefined patch is not {}");
            finish(0, "false");
            eq(facade().writeError, "rejected", "an empty patch refusal was not recorded");
        });
        step(function () {
            eq(facade().reset("dock"), true, "reset was refused");
            argvEq(command(), exactReset("dock"), "reset argv is wrong");
            eq(command().length, 8, "reset must have 8 tokens");
            eq(command()[6], "reset", "reset action word moved");
            finish(0, "true");
        });
        step(function () {
            // setForScreen(undefined) is intentionally unpinned: HEAD enqueues
            // an undefined JSON token while the spec calls the value unspecified.
            // Pin it only when a rewrite chooses a defined behavior.
            eq(facade().setForScreen("dock", "DP-1", "iconSize", 64), true,
               "setForScreen was refused");
            argvEq(command(), exactScreen("dock", "DP-1", "iconSize", 64),
                   "setForScreen argv is wrong");
            eq(command().length, 11, "setForScreenJson must have 11 tokens");
            eq(command()[6], "setForScreenJson", "per-screen action word moved");
            finish(0, "true");
        });
        pushDrain(8);
        pushIdleCheck("argv");
    }

    function buildOrdering() {
        step(function () {
            beginCase();
            facade().set("ord", "a", 1);
            facade().set("ord", "a", 2);
            facade().set("ord", "a", 3);
            facade().set("ord", "b", 1);
            eq(command()[9], "1", "the in-flight value was replaced");
            eq(facade().writeQueue.length, 2, "same-key writes were not coalesced");
        });
        step(function () {
            eq(command(), exactSet("ord", "a", 1), "the in-flight value was replaced");
            check(writer().running, "the first ordered write is not running");
            finish(0, "true");
        });
        step(function () {
            eq(command(), exactSet("ord", "a", 3), "the coalesced value did not dispatch next");
            eq(facade().writeQueue.length, 1, "the b write was lost");
            facade().set("ord", "a", 4);
            eq(facade().writeQueue.length, 2, "a repeated key was not appended at the tail");
            finish(0, "true");
        });
        step(function () {
            eq(command(), exactSet("ord", "b", 1), "the older b write did not stay ahead of a4");
            finish(0, "true");
        });
        step(function () {
            eq(command(), exactSet("ord", "a", 4), "a4 did not dispatch last");
            finish(0, "true");
        });
        pushDrain(4);
        pushIdleCheck("ordering");
    }

    function buildNonCoalesced() {
        step(function () {
            beginCase();
            facade().set("nc", "a", 1);
            facade().patch("nc", ({ a: 2 }));
            facade().patch("nc", ({ a: 2 }));
            facade().reset("nc");
            eq(facade().writeQueue.length, 3, "patch/reset were coalesced");
            finish(0, "true");
        });
        pushDrain(10);
        step(function () {
            var inv = writer().invocations;
            eq(inv.length, 4, "not every non-coalesced command was dispatched");
            if (inv.length === 4) {
                argvEq(inv[1], exactPatch("nc", ({ a: 2 })), "first patch order is wrong");
                argvEq(inv[2], exactPatch("nc", ({ a: 2 })), "second patch was collapsed");
                argvEq(inv[3], exactReset("nc"), "reset order is wrong");
            }
        });
        pushIdleCheck("non-coalesced");
    }

    function buildScopeSplit() {
        step(function () {
            beginCase();
            facade().set("mix", "k", 1);
            facade().setForScreen("mix", "DP-1", "k", 2);
            facade().patch("mix", ({ k: 4 }));
            facade().set("mix", "k", 5);
            eq(facade().writeQueue.length, 3, "global/per-screen/patch traffic was coalesced");
            finish(0, "true");
        });
        pushDrain(10);
        step(function () {
            var inv = writer().invocations;
            eq(inv.length, 4, "the global/per-screen split lost a command");
            if (inv.length === 4) {
                argvEq(inv[1], exactScreen("mix", "DP-1", "k", 2),
                       "per-screen command is not separate from the global command");
                argvEq(inv[2], exactPatch("mix", ({ k: 4 })), "patch order is wrong");
                argvEq(inv[3], exactSet("mix", "k", 5), "the set after the patch is missing");
            }
        });
        pushIdleCheck("scope split");
    }

    function buildCap() {
        step(function () {
            beginCase();
            facade().set("cap", "in", 0);
            var allTrue = true;
            for (var i = 1; i <= 33; i++)
                if (!facade().set("cap", "k" + i, i)) allTrue = false;
            check(allTrue, "an enqueue above the cap returned false");
            eq(facade().writeQueue.length, 32, "the queue did not stop at 32 pending entries");
            eq(writer().starts, 1, "more than one command was in flight while hung");
            check(writer().running, "the in-flight command was not left running");
            eq(facade().writeError, "", "a cap drop set a user-visible error");
        });
        pushDrain(40);
        step(function () {
            var inv = writer().invocations;
            eq(inv.length, 33, "the cap drain sent the wrong number of commands");
            eq(inv[0], exactSet("cap", "in", 0), "the in-flight command was replaced");
            if (inv.length === 33) {
                argvEq(inv[1], exactSet("cap", "k2", 2), "the oldest pending key was not dropped");
                argvEq(inv[32], exactSet("cap", "k33", 33), "the newest key was dropped");
            }
            eq(facade().writeQueue, [], "the capped queue did not drain");
        });
        pushIdleCheck("cap");
    }

    function buildCapRepeat() {
        step(function () {
            beginCase();
            facade().set("cap", "in", 0);
            for (var i = 1; i <= 32; i++) facade().set("cap", "k" + i, i);
            eq(facade().writeQueue.length, 32, "exactly 32 pending entries were not accepted");
            for (var j = 0; j < 50; j++) facade().set("cap", "k1", 100 + j);
            eq(facade().writeQueue.length, 32, "a repeated key tripped the cap");
            finish(0, "true");
        });
        pushDrain(40);
        step(function () {
            var inv = writer().invocations;
            eq(inv.length, 33, "the repeated-key case sent the wrong number of commands");
            if (inv.length === 33) {
                argvEq(inv[1], exactSet("cap", "k2", 2), "the repeat dropped an unrelated key");
                argvEq(inv[32], exactSet("cap", "k1", 149), "the repeat did not move to the tail");
            }
        });
        pushIdleCheck("cap repeat");
    }

    function buildScreenCoalesce() {
        step(function () {
            beginCase();
            facade().setForScreen("dock", "DP-1", "iconSize", 60);
            facade().setForScreen("dock", "DP-1", "iconSize", 64);
            facade().setForScreen("dock", "DP-2", "iconSize", 70);
            eq(facade().writeQueue.length, 2, "per-screen writes were not coalesced");
            finish(0, "true");
        });
        pushDrain(5);
        step(function () {
            var inv = writer().invocations;
            eq(inv.length, 3, "per-screen coalescing sent the wrong number of commands");
            if (inv.length === 3) {
                argvEq(inv[1], exactScreen("dock", "DP-1", "iconSize", 64),
                       "the newest DP-1 value was not kept");
                argvEq(inv[2], exactScreen("dock", "DP-2", "iconSize", 70),
                       "the other screen's value was lost");
            }
            eq(SettingsStore.reloadCalls, 3, "per-screen exits did not reload every time");
        });
        pushIdleCheck("screen coalesce");
    }

    function buildErrors() {
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            finish(0, "false");
            eq(facade().writeError, "rejected", "stdout false did not produce rejected");
            eq(facade().writeQueue, [], "a rejection left the queue dirty");
        });
        step(function () {
            beginCase();
            facade().set("err", "quiet", true);
            finish(0, "garbage");
            eq(facade().writeError, "", "non-false stdout produced an error");
        });
        step(function () {
            beginCase();
            facade().set("err", "trimmed", true);
            finish(0, "  false  ");
            eq(facade().writeError, "rejected", "trimmed false was not rejected");
        });
        step(function () {
            beginCase();
            facade().set("err", "empty", true);
            finish(0, "");
            eq(facade().writeError, "", "empty stdout produced an error");
        });
        step(function () {
            beginCase();
            facade().set("err", "stderr", true);
            finish(0, "true", undefined, "stderr is not the result");
            eq(facade().writeError, "", "stderr was used as the write result");
        });
        step(function () {
            beginCase();
            SettingsStore.seed("err", "a", 7);
            facade().set("err", "a", 8);
            eq(facade().writeError, "", "a new enqueue did not clear the error");
            eq(facade().get("err", "a"), 7, "set wrote an optimistic local value");
            finish(0, "true");
            eq(facade().writeError, "", "a success introduced an error");
            eq(facade().get("err", "a"), 7, "a successful write changed the read-only store");
            eq(SettingsStore.mutatorCalls, [], "the facade called a store mutator");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            facade().set("err", "b", 2);
            finish(0, "false");
            eq(facade().writeError, "rejected", "the first error was not recorded");
            eq(facade().writeQueue.length, 1, "a failed command cleared the queue");
        });
        step(function () {
            eq(command(), exactSet("err", "b", 2), "the queued command did not run after a failure");
            finish(0, "true");
            eq(facade().writeError, "rejected", "a later success cleared an older error");
        });
        step(function () {
            facade().set("err", "c", 3);
            eq(facade().writeError, "", "a new command did not clear the older error");
            finish(0, "true");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            finish(1, "");
            eq(facade().writeError, "shell-unavailable", "a nonzero exit did not become shell-unavailable");
        });
        step(function () {
            facade().set("err", "a", 2);
            eq(facade().writeError, "", "a new enqueue after unavailable did not clear the error");
            finish(0, "true");
            eq(facade().writeError, "", "success after unavailable left an error");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            facade().set("err", "b", 2);
            writer().spawnFailed();
            eq(facade().writeError, "shell-unavailable", "a spawn failure did not become shell-unavailable");
        });
        step(function () {
            eq(command(), exactSet("err", "b", 2), "a spawn failure stopped the queue");
            finish(0, "true");
            eq(facade().writeError, "shell-unavailable", "success cleared the spawn error");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            finish(1, "false");
            check(facade().writeError === "rejected" || facade().writeError === "shell-unavailable",
                  "false + nonzero produced no defined error literal");
            check(facade().writeError !== "", "false + nonzero left no error");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            finish(1, "false", "exit-first");
            check(facade().writeError === "rejected" || facade().writeError === "shell-unavailable",
                  "false + nonzero (exit first) produced no defined error literal");
            check(facade().writeError !== "", "false + nonzero (exit first) left no error");
        });
        step(function () {
            beginCase();
            facade().set("err", "a", 1);
            finish(0, "false");
            eq(facade().set("err", "a", undefined), false, "set(undefined) was accepted");
            eq(facade().writeError, "rejected", "set(undefined) cleared the error");
            eq(writer().starts, 1, "set(undefined) started a process");
        });
        pushDrain(10);
        pushIdleCheck("errors");
    }

    function buildReload() {
        step(function () {
            beginCase();
            facade().setForScreen("dock", "DP-1", "iconSize", 66);
            finish(0, "true");
            eq(SettingsStore.reloadCalls, 1, "a successful per-screen write did not reload");
            eq(facade().writeError, "", "a successful per-screen write set an error");
        });
        step(function () {
            beginCase();
            facade().setForScreen("dock", "DP-1", "iconSize", 67);
            finish(0, "false");
            eq(SettingsStore.reloadCalls, 1, "a refused per-screen write did not reload");
            eq(facade().writeError, "rejected", "a refused per-screen write was not reported");
        });
        step(function () {
            beginCase();
            facade().setForScreen("dock", "DP-1", "iconSize", 68);
            finish(1, "");
            eq(SettingsStore.reloadCalls, 0, "a failed per-screen write reloaded");
            eq(facade().writeError, "shell-unavailable", "a failed per-screen write was not reported");
        });
        step(function () {
            beginCase();
            facade().set("bar", "showSeconds", true);
            finish(0, "true");
            eq(SettingsStore.reloadCalls, 0, "a global set reloaded");
        });
        step(function () {
            beginCase();
            facade().patch("dock", ({ iconSize: 50 }));
            finish(0, "true");
            eq(SettingsStore.reloadCalls, 0, "a patch reloaded");
        });
        step(function () {
            beginCase();
            facade().reset("dock");
            finish(0, "true");
            eq(SettingsStore.reloadCalls, 0, "a reset reloaded");
        });
        pushDrain(8);
        pushIdleCheck("reload");
    }

    function buildStaleExit() {
        // A write accepted while the prior command was still running must not
        // inherit that command's exit code. The extra same-turn write forces
        // the queued per-screen item to dispatch before any deferred stop
        // handler can run.
        step(function () {
            beginCase();
            facade().set("stale", "probe", true);
            facade().setForScreen("stale", "DP-1", "v", 2);
            finish(0, "true");
            facade().set("stale", "newer", 3);
        });
        step(function () {
            eq(command(), exactScreen("stale", "DP-1", "v", 2),
               "the queued per-screen write did not dispatch");
            check(writer().running, "the per-screen write is not running");
            eq(SettingsStore.reloadCalls, 0,
               "the prior success was misattributed to the newer per-screen write");
            eq(facade().writeError, "", "the prior success produced an error");
            finish(0, "true");
        });
        step(function () {
            eq(SettingsStore.reloadCalls, 1, "the per-screen success did not reload once");
            eq(command(), exactSet("stale", "newer", 3),
               "the next write did not dispatch after the per-screen exit");
            check(writer().running, "the next write is not running");
            finish(0, "true");
        });
        step(function () {
            eq(SettingsStore.reloadCalls, 1, "a stale exit caused an extra reload");
            eq(facade().writeError, "", "a stale exit introduced an error");
            eq(facade().writeQueue, [], "the stale-exit queue did not drain");
        });
        pushDrain(6);
        pushIdleCheck("stale exit success");

        step(function () {
            beginCase();
            facade().set("stale", "probe", true);
            facade().setForScreen("stale", "DP-1", "v", 2);
            finish(1, "");
            facade().set("stale", "newer", 3);
        });
        step(function () {
            eq(command(), exactScreen("stale", "DP-1", "v", 2),
               "the queued per-screen write did not dispatch after a failure");
            check(writer().running, "the per-screen write is not running after a failure");
            eq(SettingsStore.reloadCalls, 0,
               "a failed prior exit reloaded the newer per-screen write");
            eq(facade().writeError, "",
               "a new enqueue did not clear the prior failure error");
            finish(0, "true");
        });
        step(function () {
            eq(SettingsStore.reloadCalls, 1,
               "the per-screen success was finished with the prior exit code");
            eq(command(), exactSet("stale", "newer", 3),
               "the next write did not dispatch after the per-screen failure window");
            check(writer().running, "the next write is not running");
            finish(0, "true");
        });
        step(function () {
            eq(SettingsStore.reloadCalls, 1, "the per-screen failure window caused an extra reload");
            eq(facade().writeError, "",
               "a stale exit re-applied the cleared prior failure");
            eq(facade().writeQueue, [], "the stale-failure queue did not drain");
        });
        pushDrain(6);
        pushIdleCheck("stale exit failure");
    }

    function buildReadOnly() {
        step(function () {
            beginCase();
            SettingsStore.readOnly = true;
            SettingsStore.seed("bar", "showSeconds", true);
            eq(facade().set("bar", "showSeconds", false), true, "read-only set was not queued");
            eq(facade().patch("dock", ({ iconSize: 50 })), true, "read-only patch was not queued");
            eq(facade().reset("dock"), true, "read-only reset was not queued");
            eq(facade().setForScreen("dock", "DP-1", "iconSize", 70), true,
               "read-only per-screen set was not queued");
            eq(facade().get("bar", "showSeconds"), true, "read-only get stopped working");
            eq(SettingsStore.mutatorCalls, [], "a read-only write called a store mutator");
            eq(SettingsStore.values.bar.showSeconds, true, "a read-only write changed the snapshot");
            eq(facade().writeQueue.length, 3, "read-only writes were not queued");
            finish(0, "true");
        });
        pushDrain(10);
        step(function () {
            eq(writer().invocations.length, 4, "read-only writes did not all reach the shell argv");
            eq(SettingsStore.mutatorCalls, [], "read-only mode invoked a store mutator");
            eq(SettingsStore.values.bar.showSeconds, true, "read-only mode changed the store");
        });
        step(function () {
            beginCase();
            SettingsStore.ready = false;
            facade().set("bar", "showSeconds", true);
            check(writer().running, "writes were gated on store readiness");
            finish(0, "true");
            eq(SettingsStore.mutatorCalls, [], "a write while not ready called a store mutator");
        });
        pushDrain(5);
        pushIdleCheck("read-only");
    }

    function buildGlass() {
        step(function () {
            var facade = smoke.facade();
            eq(facade.resolveGlassMode(null, "full"), "none", "null glass is not none");
            eq(facade.resolveGlassMode(undefined, "full"), "none", "undefined glass is not none");
            eq(facade.resolveGlassMode(({ enabled: false }), "full"), "none",
               "enabled:false is not none");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: false }), "full"), "none",
               "blurEnabled:false is not none");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true, reduceTransparency: true }), "full"),
               "frost", "reduceTransparency did not downgrade to frost");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true, style: "liquid" }), "lite"),
               "frost", "the lite profile did not downgrade to frost");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true, style: "frost" }), "full"),
               "frost", "style frost did not resolve to frost");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true, style: "unknown" }), "full"),
               "liquid", "an unknown style is not liquid");
            eq(facade.resolveGlassMode(({}), "full"), "liquid", "empty glass is not liquid");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true }), undefined), "liquid",
               "a missing profile is not full/liquid");
            eq(facade.resolveGlassMode(({ enabled: true, blurEnabled: true }), "full"), "liquid",
               "the full profile is not liquid");
        });
        step(function () {
            beginCase();
            SettingsStore.glass = ({ enabled: true, blurEnabled: true, style: "liquid" });
            SettingsStore.bar = ({ profile: "full" });
            eq(facade().glassMode(), "liquid", "glassMode ignored the full profile");
            check(facade().glassBlurOn(), "glassBlurOn is false for a liquid material");
            SettingsStore.bar = ({ profile: "lite" });
            eq(facade().glassMode(), "frost", "glassMode ignored the lite profile");
            check(facade().glassBlurOn(), "glassBlurOn is false for a frost material");
            SettingsStore.bar = ({ profile: "full" });
            SettingsStore.glass = ({ enabled: true, blurEnabled: false, style: "liquid" });
            eq(facade().glassMode(), "none", "glassMode ignored blurEnabled:false");
            check(!facade().glassBlurOn(), "glassBlurOn is true with blur disabled");
            SettingsStore.glass = ({ enabled: false, blurEnabled: true, style: "liquid" });
            eq(facade().glassMode(), "none", "glassMode ignored enabled:false");
            check(!facade().glassBlurOn(), "glassBlurOn is true with glass disabled");
            SettingsStore.glass = ({ enabled: true, blurEnabled: true, reduceTransparency: true });
            eq(facade().glassMode(), "frost", "glassMode ignored reduceTransparency");
            check(facade().glassBlurOn(), "glassBlurOn is false for accessibility frost");
            SettingsStore.bar = null;
            SettingsStore.glass = ({ enabled: true, blurEnabled: true, style: "liquid" });
            eq(facade().glassMode(), "liquid", "missing bar did not default the profile to full");
            SettingsStore.glass = null;
            eq(facade().glassMode(), "none", "glassMode(null glass) is not none");
            SettingsStore.glass = ({});
            eq(facade().glassMode(), "liquid", "glassMode(empty glass) is not liquid");
            SettingsStore.bar = ({});
            SettingsStore.glass = ({ enabled: true, blurEnabled: true, style: "frost" });
            eq(facade().glassMode(), "frost", "glassMode ignored style frost");
            SettingsStore.bar = ({ profile: "full" });
        });
        step(function () {
            beginCase();
            SettingsStore.glass = ({ enabled: true, blurEnabled: true, style: "liquid" });
            SettingsStore.bar = ({ profile: "full" });
        });
        step(function () {
            eq(observedGlass, "liquid", "the glass binding did not start at liquid");
            SettingsStore.bar.profile = "lite";
            SettingsStore.bumpGeneration();
        });
        step(function () {
            eq(observedGlass, "frost",
               "the glass binding did not re-evaluate after an in-place change plus a generation bump");
        });
        pushDrain(4);
        pushIdleCheck("glass");
    }

    function buildValues() {
        step(function () {
            beginCase();
            SettingsStore.seed("bar", "showSeconds", true);
            eq(facade().set("bar", "showSeconds", false), true, "set was refused");
            eq(facade().get("bar", "showSeconds"), true,
               "set exposed an optimistic value before the store reloaded");
            finish(0, "true");
            eq(facade().get("bar", "showSeconds"), true,
               "a write changed the read-only store snapshot");
        });
        step(function () {
            beginCase();
            eq(facade().set("unknown", "key", "value"), true,
               "an unknown section was rejected in the app");
            argvEq(command(), exactSet("unknown", "key", "value"),
                   "the app validated a section instead of forwarding it");
            finish(0, "false");
            eq(facade().writeError, "rejected", "a shell refusal was not surfaced");
            eq(SettingsStore.values.unknown, undefined, "a refusal changed the store snapshot");
        });
        pushDrain(4);
        pushIdleCheck("values");
    }

    function build() {
        buildSurface();
        buildArgv();
        buildOrdering();
        buildNonCoalesced();
        buildScopeSplit();
        buildCap();
        buildCapRepeat();
        buildScreenCoalesce();
        buildErrors();
        buildReload();
        buildStaleExit();
        buildReadOnly();
        buildGlass();
        buildValues();
        step(function () {
            eq(SettingsStore.totalMutations, 0, "a facade write called a store mutator");
            eq(B5Files.views, [], "the facade created a FileView");
            eq(B5Files.writes, [], "the facade wrote through a FileView");
        });
    }

    function finishRun() {
        if (failures.length > 0) {
            console.error("settings-facade: FAIL " + failures.length + " of " + checks + " checks");
            for (var i = 0; i < failures.length; i++)
                console.error("settings-facade: " + failures[i]);
            Qt.exit(1);
            return;
        }
        console.log("settings-facade: " + checks + " behaviour checks");
        Qt.exit(0);
    }

    function runStep() {
        if (failures.length > 0) {
            finishRun();
            return;
        }
        if (stepIndex >= steps.length) {
            finishRun();
            return;
        }
        var fn = steps[stepIndex++];
        try {
            fn();
        } catch (e) {
            failures.push("exception in step " + stepIndex + ": " + e);
        }
        if (failures.length > 0) {
            finishRun();
            return;
        }
        stepTimer.restart();
    }

    Timer {
        id: stepTimer
        interval: 1
        repeat: false
        onTriggered: smoke.runStep()
    }

    Component.onCompleted: {
        try {
            SettingsStore.resetFixture();
            build();
            stepTimer.start();
        } catch (e) {
            console.error("settings-facade: exception: " + e);
            Qt.exit(2);
        }
    }
}
