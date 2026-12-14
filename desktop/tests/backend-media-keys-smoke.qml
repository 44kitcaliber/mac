// Offscreen behaviour smoke for services/MediaKeys.qml.
//
// Run by tests/backend-media-keys.test.sh with the fake
// Quickshell.Services.Mpris module from tests/qml-stubs-backend-media-keys.
// The real singleton is copied into a temporary import tree and referenced as
// imported code. No Wayland session, shell, D-Bus, MPRIS player or compositor
// is started. Assertions use only the public members and observable player
// calls, never the service's source shape.
import QtQuick
import Quickshell.Services.Mpris
import LerpTestServices 1.0

Item {
    id: host
    visible: false

    FakeRegistry { id: registry }
    Component { id: playerProto; FakePlayer { } }

    function check(ok, message) {
        if (!ok)
            throw new Error(message);
    }
    function eq(actual, expected, message) {
        if (actual !== expected)
            throw new Error(message + ": got " + actual + " (" + typeof actual
                            + "), expected " + expected);
    }
    function calls(player) {
        return player.calls.join(",");
    }
    function resetCalls() {
        for (var i = 0; i < arguments.length; i++)
            arguments[i].calls = [];
    }
    function makePlayer(options) {
        var player = playerProto.createObject(host);
        var opts = options || {};
        if (opts.isPlaying !== undefined)
            player.isPlaying = opts.isPlaying;
        if (opts.canPause !== undefined)
            player.canPause = opts.canPause;
        if (opts.canTogglePlaying !== undefined)
            player.canTogglePlaying = opts.canTogglePlaying;
        if (opts.canGoNext !== undefined)
            player.canGoNext = opts.canGoNext;
        if (opts.canGoPrevious !== undefined)
            player.canGoPrevious = opts.canGoPrevious;
        if (opts.canControl !== undefined)
            player.canControl = opts.canControl;
        if (opts.trackTitle !== undefined)
            player.trackTitle = opts.trackTitle;
        return player;
    }
    function setPlayers(list) {
        Mpris.players.values = list;
    }
    function useRegistry() {
        Mpris.players = registry;
    }
    function runAllActions() {
        MediaKeys.playPause();
        MediaKeys.pause();
        MediaKeys.next();
        MediaKeys.previous();
    }

    function run() {
        var service = MediaKeys;

        // MK1: singleton exists, six public members, empty default registry.
        useRegistry();
        registry.values = [];
        check(typeof service.playPause === "function", "playPause is not a function");
        check(typeof service.pause === "function", "pause is not a function");
        check(typeof service.next === "function", "next is not a function");
        check(typeof service.previous === "function", "previous is not a function");
        check(service.players !== undefined, "players is missing");
        check(service.player !== undefined, "player is missing");
        check(Array.isArray(service.players), "players is not a plain array");
        eq(service.players.length, 0, "empty registry players");
        eq(service.player, null, "empty registry selection");
        eq(service.ctx, undefined, "MediaKeys must not expose ctx");
        eq(service.running, undefined, "MediaKeys must not expose running");
        eq(service.start, undefined, "MediaKeys must not expose start");
        eq(service.stop, undefined, "MediaKeys must not expose stop");
        eq(service.status, undefined, "MediaKeys must not expose status");
        eq(service.host, undefined, "MediaKeys must not expose host");
        runAllActions();

        // MK2: registry absent or nullish; actions stay silent.
        Mpris.players = null;
        eq(service.players.length, 0, "absent registry players");
        eq(service.player, null, "absent registry selection");
        runAllActions();
        useRegistry();
        registry.values = null;
        eq(service.players.length, 0, "null registry players");
        eq(service.player, null, "null registry selection");
        runAllActions();
        registry.values = undefined;
        eq(service.players.length, 0, "undefined registry players");
        eq(service.player, null, "undefined registry selection");
        runAllActions();
        registry.values = [];

        // MK3: one paused player with no title is still selected.
        var pausedA = makePlayer({ trackTitle: "" });
        setPlayers([pausedA]);
        eq(service.players.length, 1, "one-player listing");
        check(service.players[0] === pausedA, "players lost the live player identity");
        check(service.player === pausedA, "paused player not selected");

        // MK4: two paused players follow list order, and reversing reverses.
        var pausedB = makePlayer({ trackTitle: "Title" });
        setPlayers([pausedA, pausedB]);
        check(service.player === pausedA, "first paused player not selected");
        setPlayers([pausedB, pausedA]);
        check(service.player === pausedB, "reversed paused order not followed");

        // MK5: a playing player beats an earlier paused player.
        var playingA = makePlayer({ isPlaying: true });
        setPlayers([pausedA, playingA]);
        check(service.player === playingA, "playing second player not selected");

        // MK6: with two playing players the first in list order wins.
        var playingB = makePlayer({ isPlaying: true });
        setPlayers([playingA, playingB]);
        check(service.player === playingA, "first playing player not selected");
        setPlayers([playingB, playingA]);
        check(service.player === playingB, "reversed playing order not followed");

        // MK7: titles do not affect selection; playback state and order do.
        var stoppedNoTitle = makePlayer({ trackTitle: "" });
        var pausedTitled = makePlayer({ trackTitle: "A title" });
        setPlayers([stoppedNoTitle, pausedTitled]);
        check(service.player === stoppedNoTitle, "untitled stopped fallback not first");
        setPlayers([pausedTitled, stoppedNoTitle]);
        check(service.player === pausedTitled, "titled paused fallback not first");
        var playingNoTitle = makePlayer({ isPlaying: true, trackTitle: "" });
        setPlayers([playingNoTitle, pausedTitled]);
        check(service.player === playingNoTitle, "untitled playing player not selected");

        // MK8: a non-controllable playing player stays selected and no-ops.
        var nonControllable = makePlayer({ isPlaying: true, canControl: false });
        var controllable = makePlayer({ canPause: true, canTogglePlaying: true,
                                        canGoNext: true, canGoPrevious: true });
        setPlayers([nonControllable, controllable]);
        check(service.player === nonControllable, "non-controllable player not selected");
        resetCalls(nonControllable, controllable);
        runAllActions();
        eq(calls(nonControllable), "", "non-controllable player was called");
        eq(calls(controllable), "", "action fell through to another player");

        // MK9: replacing the registry updates players and player immediately.
        var memberA = makePlayer({ });
        var memberB = makePlayer({ });
        var memberC = makePlayer({ });
        setPlayers([memberA, memberB]);
        eq(service.players.length, 2, "membership listing not refreshed");
        check(service.players[0] === memberA && service.players[1] === memberB,
              "membership order not preserved");
        check(service.player === memberA, "membership selection not refreshed");
        setPlayers([memberC, memberA]);
        check(service.players[0] === memberC, "replaced membership not visible");
        check(service.player === memberC, "replaced selection not visible");
        setPlayers([memberB]);
        check(service.players.length === 1 && service.player === memberB,
              "shrunk membership not visible");

        // MK10: playback changes move selection without a manual refresh.
        var reactA = makePlayer({ });
        var reactB = makePlayer({ });
        setPlayers([reactA, reactB]);
        check(service.player === reactA, "reactivity baseline");
        reactA.isPlaying = true;
        check(service.player === reactA, "isPlaying true did not select");
        reactB.isPlaying = true;
        check(service.player === reactA, "later playing player displaced the first");
        reactA.isPlaying = false;
        check(service.player === reactB, "stopping the selected player did not fall through");
        reactB.isPlaying = false;
        check(service.player === reactA, "all-paused fallback is not first entry");
        reactA.isPlaying = true;
        setPlayers([reactA]);
        check(service.player === reactA, "removed later player changed selection");
        setPlayers([reactB]);
        check(service.player === reactB, "removing the selected player kept a stale target");

        // MK11: players is a plain snapshot; entries are live objects.
        var snapA = makePlayer({ });
        var snapB = makePlayer({ });
        setPlayers([snapA]);
        var snapshot = service.players;
        check(Array.isArray(snapshot), "players snapshot is not a plain array");
        check(snapshot !== Mpris.players.values, "players is not isolated from the registry");
        check(snapshot[0] === snapA, "snapshot entry is not the live player object");
        snapshot.push(snapB);
        eq(Mpris.players.values.length, 1, "appending to players mutated the registry");
        snapshot.length = 0;
        eq(Mpris.players.values.length, 1, "clearing players mutated the registry");
        setPlayers([snapA, snapB]);
        eq(service.players.length, 2, "replaced registry not visible after snapshot use");
        check(service.players[1] === snapB, "snapshot entries lost live identity");

        // MK12: each action gates on exactly its own capability.
        var gate = makePlayer({ isPlaying: true });
        setPlayers([gate]);
        resetCalls(gate);
        runAllActions();
        eq(calls(gate), "", "false capabilities still called a method");
        gate.canTogglePlaying = true;
        service.playPause();
        eq(calls(gate), "togglePlaying", "playPause capability gate");
        gate.canTogglePlaying = false;
        resetCalls(gate);
        gate.canPause = true;
        service.pause();
        eq(calls(gate), "pause", "pause capability gate");
        gate.canPause = false;
        resetCalls(gate);
        gate.canGoNext = true;
        service.next();
        eq(calls(gate), "next", "next capability gate");
        gate.canGoNext = false;
        resetCalls(gate);
        gate.canGoPrevious = true;
        service.previous();
        eq(calls(gate), "previous", "previous capability gate");

        // Missing capability values are falsy and must not throw.
        var loose = { isPlaying: true };
        setPlayers([loose]);
        check(service.player === loose, "capability-free object not selected");
        runAllActions();

        // MK13: a false capability on the selected player is final.
        var noNext = makePlayer({ isPlaying: true, canGoNext: false });
        var yesNext = makePlayer({ canGoNext: true });
        setPlayers([noNext, yesNext]);
        resetCalls(noNext, yesNext);
        service.next();
        eq(calls(noNext), "", "selected player unexpectedly called next");
        eq(calls(yesNext), "", "next fell through to another player");
        check(service.player === noNext, "next changed the selection");
        var noPause = makePlayer({ isPlaying: true, canPause: false });
        var yesPause = makePlayer({ canPause: true });
        setPlayers([noPause, yesPause]);
        resetCalls(noPause, yesPause);
        service.pause();
        eq(calls(noPause), "", "selected player unexpectedly called pause");
        eq(calls(yesPause), "", "pause fell through to another player");

        // MK14: pause and play/pause stay distinct commands.
        var transport = makePlayer({ isPlaying: true, canPause: true,
                                     canTogglePlaying: false });
        setPlayers([transport]);
        resetCalls(transport);
        service.pause();
        eq(calls(transport), "pause", "pause key did not call pause");
        resetCalls(transport);
        service.playPause();
        eq(calls(transport), "", "play/pause key used pause capability");
        transport.canPause = false;
        transport.canTogglePlaying = true;
        resetCalls(transport);
        service.pause();
        eq(calls(transport), "", "pause key toggled the player");
        service.playPause();
        eq(calls(transport), "togglePlaying", "play/pause key did not toggle");
        transport.canPause = true;
        transport.canTogglePlaying = true;
        resetCalls(transport);
        service.pause();
        eq(calls(transport), "pause", "pause key called the toggle method");
        resetCalls(transport);
        service.playPause();
        eq(calls(transport), "togglePlaying", "play/pause key called pause");

        // MK15: every action resolves the current selection at call time.
        var targetA = makePlayer({ canPause: true });
        var targetB = makePlayer({ canPause: true });
        setPlayers([targetA, targetB]);
        resetCalls(targetA, targetB);
        service.pause();
        eq(calls(targetA), "pause", "first selected target not used");
        eq(calls(targetB), "", "unselected target was called");
        targetB.isPlaying = true;
        resetCalls(targetA, targetB);
        service.pause();
        eq(calls(targetA), "", "previous target was remembered");
        eq(calls(targetB), "pause", "newly selected target not used");
        setPlayers([targetB, targetA]);
        targetA.isPlaying = false;
        targetB.isPlaying = false;
        resetCalls(targetA, targetB);
        service.pause();
        eq(calls(targetB), "pause", "reordered first target not used");
        eq(calls(targetA), "", "reordered second target was called");

        // MK16: empty registry: all actions are silent no-ops.
        setPlayers([]);
        eq(service.players.length, 0, "empty-registry listing");
        eq(service.player, null, "empty-registry player");
        runAllActions();
        eq(Mpris.players.values.length, 0, "empty-registry action changed the list");

        // MK17: nullish entries are skipped, never dereferenced.
        var nullishPlaying = makePlayer({ isPlaying: true });
        var nullishPaused = makePlayer({ });
        setPlayers([null, nullishPlaying, nullishPaused]);
        eq(service.players.length, 3, "nullish entry not kept in players");
        check(service.player === nullishPlaying, "playing entry after nullish not selected");
        nullishPlaying.isPlaying = false;
        setPlayers([null, undefined, nullishPaused]);
        check(service.player === nullishPaused, "first non-null fallback after nullish");
        setPlayers([null, null]);
        eq(service.players.length, 2, "all-nullish listing length");
        eq(service.player, null, "all-nullish selection");
        runAllActions();
        setPlayers([null]);
        eq(service.player, null, "single-nullish selection");
        runAllActions();
        setPlayers([undefined, null]);
        eq(service.player, null, "undefined-led nullish selection");
        runAllActions();

        // MK18: a throwing player call is contained; other actions still work.
        var throwing = makePlayer({ isPlaying: true, canPause: true,
                                    canTogglePlaying: true, canGoNext: true,
                                    canGoPrevious: true });
        setPlayers([throwing]);
        check(service.player === throwing, "throwing player not selected");
        resetCalls(throwing);
        throwing.throwTogglePlaying = true;
        service.playPause();
        eq(calls(throwing), "togglePlaying", "throwing toggle was not attempted");
        throwing.throwTogglePlaying = false;
        service.next();
        eq(calls(throwing), "togglePlaying,next", "service unusable after a thrown toggle");
        throwing.throwNext = true;
        service.next();
        eq(calls(throwing), "togglePlaying,next,next", "throwing next was not attempted");
        throwing.throwNext = false;
        service.pause();
        eq(calls(throwing), "togglePlaying,next,next,pause", "service unusable after a thrown next");
        throwing.throwPause = true;
        service.pause();
        eq(calls(throwing), "togglePlaying,next,next,pause,pause", "throwing pause was not attempted");
        throwing.throwPause = false;
        service.previous();
        eq(calls(throwing), "togglePlaying,next,next,pause,pause,previous",
           "service unusable after a thrown pause");
        throwing.throwPrevious = true;
        service.previous();
        eq(calls(throwing), "togglePlaying,next,next,pause,pause,previous,previous",
           "throwing previous was not attempted");
        throwing.throwPrevious = false;
        check(service.player === throwing, "throwing action changed the selection");

        console.log("backend-media-keys: ok");
    }

    Component.onCompleted: {
        try {
            run();
        } catch (e) {
            console.error("backend-media-keys: FAIL: " + e.message);
            Qt.callLater(function () { Qt.exit(1); });
            return;
        }
        Qt.callLater(function () { Qt.exit(0); });
    }
}
