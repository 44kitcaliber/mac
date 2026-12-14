// Offscreen behavioural harness for SettingsRouter.qml (B5 / §7.1).
//
// The real router file is copied into the temporary tree by settings-nav.test.sh. It
// imports the recording fake registry, inert UI/I18n stubs and recording page
// components in this fixture. Every assertion is on live QML state or on the
// page/registry events, never on router source text.
import QtQuick
import "LerpSettings/settings/SettingsRegistry.js" as Registry
import LerpB5Probe 1.0

Item {
    id: host
    width: 800
    height: 600
    visible: false

    property var routerComponent: null
    property var currentRouter: null
    property int testIndex: 0
    property string currentTest: ""
    property bool testActive: false
    property int checks: 0
    property var failures: []
    property int exitCode: 0

    property var waitPredicate: null
    property var waitCallback: null
    property string waitLabel: ""
    property int waitTicks: 0
    property int waitLimit: 300

    property var testNames: [
        "initial-home", "initial-no-home", "initial-seeded",
        "push", "history", "history-edges",
        "reset", "search", "search-stack-independent", "loader-identity",
        "activation", "initial-properties", "race-supersession",
        "error-retry", "empty-source", "group", "no-side-effects"
    ]

    QtObject { id: ctxA; property string tag: "A" }
    QtObject { id: ctxB; property string tag: "B" }

    Timer {
        id: poll
        interval: 10
        repeat: true
        running: false
        onTriggered: host.pollTick()
    }

    Timer {
        id: cleanupTimer
        interval: 40
        repeat: false
        onTriggered: host.runNext()
    }

    Timer {
        id: exitTimer
        interval: 80
        repeat: false
        onTriggered: Qt.exit(host.exitCode)
    }

    Timer {
        id: bootTimer
        interval: 30
        repeat: false
        onTriggered: host.boot()
    }

    Component.onCompleted: bootTimer.start()

    function show(value) {
        try { return JSON.stringify(value); }
        catch (e) { return String(value); }
    }

    function check(condition, message) {
        checks++;
        if (!condition) failures.push(currentTest + ": " + message);
    }

    function eq(actual, expected, message) {
        checks++;
        if (actual !== expected)
            failures.push(currentTest + ": " + message + " | expected " + show(expected) + " | got " + show(actual));
    }

    function jeq(actual, expected, message) {
        eq(JSON.stringify(actual), JSON.stringify(expected), message);
    }

    function fail(message) {
        failures.push(currentTest + ": " + message);
    }

    function ids(entries) {
        var out = [];
        for (var i = 0; entries && i < entries.length; i++) out.push(entries[i].id);
        return out;
    }

    function route(id, component, group, children) {
        return { id: id, component: component ? component : "", group: group === true, children: children ? children : [] };
    }

    function baseRoutes() {
        return [
            route("general", "pages/General.qml"),
            route("alpha", "pages/Alpha.qml"),
            route("beta", "pages/Beta.qml"),
            route("gamma", "pages/Gamma.qml"),
            route("shared1", "pages/Shared.qml"),
            route("shared2", "pages/Shared.qml"),
            route("emptygroup", "", true, []),
            route("group", "", true, [
                route("child1", "pages/Alpha.qml"),
                route("child2", "pages/Beta.qml")
            ]),
            route("broken", "pages/Broken.qml")
        ];
    }

    function configure(list, homeId) {
        Registry.configure(list, homeId);
    }

    function createRouter(extra) {
        var props = { ctx: ctxA };
        if (extra) {
            for (var key in extra) props[key] = extra[key];
        }
        var r = routerComponent.createObject(host, props);
        if (!r) {
            fail("createObject failed: " + routerComponent.errorString());
            return null;
        }
        currentRouter = r;
        return r;
    }

    function waitFor(predicate, label, done) {
        waitPredicate = predicate;
        waitCallback = done;
        waitLabel = label;
        waitTicks = 0;
        poll.start();
        pollTick();
    }

    function waitMs(ms, done) {
        var until = Date.now() + ms;
        waitFor(function () { return Date.now() >= until; }, ms + "ms", done);
    }

    function pollTick() {
        if (!waitPredicate) return;
        waitTicks++;
        var ok = false;
        try {
            ok = waitPredicate();
        } catch (e) {
            fail("wait predicate threw: " + e);
        }
        if (ok) {
            var callback = waitCallback;
            waitPredicate = null;
            waitCallback = null;
            poll.stop();
            callback();
            return;
        }
        if (waitTicks > waitLimit) {
            var timedOut = waitCallback;
            waitPredicate = null;
            waitCallback = null;
            poll.stop();
            fail("timeout waiting for " + waitLabel);
            timedOut();
        }
    }

    function endTest() {
        if (!testActive) return;
        testActive = false;
        if (currentRouter) {
            currentRouter.destroy();
            currentRouter = null;
        }
        cleanupTimer.start();
    }

    function boot() {
        routerComponent = Qt.createComponent("LerpSettings/settings/SettingsRouter.qml");
        if (routerComponent.status === Component.Ready) {
            runNext();
            return;
        }
        if (routerComponent.status === Component.Loading) {
            routerComponent.statusChanged.connect(function () {
                if (routerComponent.status === Component.Ready) runNext();
                else if (routerComponent.status === Component.Error) {
                    fail("SettingsRouter did not compile: " + routerComponent.errorString());
                    finish();
                }
            });
            return;
        }
        fail("SettingsRouter did not compile: " + routerComponent.errorString());
        finish();
    }

    function runNext() {
        Probe.reset();
        if (testIndex >= testNames.length) {
            finish();
            return;
        }
        currentTest = testNames[testIndex];
        var fn = tests[testIndex];
        testIndex++;
        testActive = true;
        try {
            fn(endTest);
        } catch (e) {
            fail("test threw: " + e);
            endTest();
        }
    }

    function finish() {
        if (currentRouter) {
            currentRouter.destroy();
            currentRouter = null;
        }
        if (failures.length > 0) {
            for (var i = 0; i < failures.length; i++) console.error("settings-nav-router: FAIL " + failures[i]);
            console.log("settings-nav-router: " + checks + " checks, " + failures.length + " failed");
            exitCode = 1;
        } else {
            console.log("settings-nav-router: PASS " + checks + " checks");
            exitCode = 0;
        }
        exitTimer.start();
    }

    property var tests: [
        testInitialHome, testInitialNoHome, testInitialSeeded,
        testPush, testHistory, testHistoryEdges,
        testReset, testSearch, testSearchIndependent, testLoaderIdentity,
        testActivation, testInitialProperties, testRaceSupersession,
        testErrorRetry, testEmptySource, testGroup, testNoSideEffects
    ]

    function testInitialHome(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home page", function () {
            eq(r.homeId, "general", "homeId comes from Registry.home()");
            jeq(ids(r.stack), ["general"], "home is the only stack entry");
            eq(r.currentId, "general", "currentId is home");
            eq(r.forwardStack.length, 0, "forward history is empty at startup");
            eq(r.canBack, false, "canBack is false with one entry");
            eq(r.canForward, false, "canForward is false at startup");
            eq(r.pageSource, "pages/General.qml", "home source loaded");
            eq(r.loadError, "", "startup has no load error");
            eq(r.loading, false, "startup load finished");
            eq(Probe.liveItems, 1, "exactly one page instance is live");
            done();
        });
    }

    function testInitialNoHome(done) {
        configure([route("alpha", "pages/Alpha.qml")], "");
        var r = createRouter({});
        waitMs(120, function () {
            eq(r.homeId, "", "homeId is empty without a registry home");
            eq(r.stack.length, 0, "an empty home leaves the stack empty");
            eq(r.currentId, "", "no current route without a home");
            eq(r.pageSource, "", "no page source without a home");
            eq(r.loadError, "", "an empty home is not a load error");
            eq(r.loading, false, "an empty home is not loading");
            eq(Probe.liveItems, 0, "an empty home creates no item");
            eq(r.reset(), false, "reset to an empty home is rejected");
            done();
        });
    }

    function testInitialSeeded(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({ stack: [{ id: "beta", props: { marker: "seed" } }] });
        waitFor(function () { return Probe.hasEvent("created", "beta"); }, "seeded page", function () {
            jeq(ids(r.stack), ["beta"], "a pre-seeded stack is kept");
            eq(r.currentId, "beta", "the seeded current route loads");
            eq(r.pageSource, "pages/Beta.qml", "the seeded route source loads");
            eq(r.routeProps.marker, "seed", "seeded props reach the page");
            eq(Probe.hasEvent("created", "general"), false, "home is not loaded over a seeded stack");
            done();
        });
    }

    function testPush(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            eq(r.push("alpha", { marker: "a1" }), true, "push accepts a known route");
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha page", function () {
                jeq(ids(r.stack), ["general", "alpha"], "push appends");
                eq(r.forwardStack.length, 0, "push clears forward history");
                eq(r.canBack, true, "canBack after push");
                eq(r.searchQuery, "", "push clears search");

                var props = { marker: "a2" };
                eq(r.push("alpha", props), true, "re-push of the current route succeeds");
                waitFor(function () { return r.routeProps && r.routeProps.marker === "a2"; }, "same-route props", function () {
                    jeq(ids(r.stack), ["general", "alpha"], "same-route push does not grow the stack");
                    eq(r.stack[1].props.marker, "a2", "stack keeps the refreshed props");
                    eq(Probe.countEvent("created"), 2, "same-route push reuses the page");

                    eq(r.push("alpha", undefined), true, "push with undefined props succeeds");
                    waitFor(function () { return r.routeProps && Object.keys(r.routeProps).length === 0; }, "empty props", function () {
                        check(r.stack[1].props !== null && typeof r.stack[1].props === "object", "undefined props become an object");
                        jeq(ids(r.stack), ["general", "alpha"], "undefined props do not grow the stack");

                        eq(r.push("beta", { marker: "b" }), true, "push beta");
                        waitFor(function () { return Probe.hasEvent("created", "beta"); }, "beta page", function () {
                            eq(r.back(), true, "back succeeds");
                            waitFor(function () { return r.currentId === "alpha"; }, "back to alpha", function () {
                                eq(r.forwardStack.length, 1, "back records forward history");
                                var beforeStack = ids(r.stack);
                                var beforeForward = ids(r.forwardStack);
                                r.setSearchQuery("keep");
                                eq(r.push("not-a-route", { x: 1 }), false, "invalid push returns false");
                                jeq(ids(r.stack), beforeStack, "invalid push leaves the stack");
                                jeq(ids(r.forwardStack), beforeForward, "invalid push leaves forward history");
                                eq(r.searchQuery, "keep", "invalid push leaves the query");
                                eq(r.push("file:///etc/passwd", {}), false, "a QML URL is not a route");
                                eq(Probe.hasEvent("created", "not-a-route"), false, "invalid push never loads a page");
                                r.closeSearch();
                                done();
                            });
                        });
                    });
                });
            });
        });
    }

    function testHistory(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("alpha", { marker: "a" });
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha", function () {
                r.push("beta", { marker: "b" });
                waitFor(function () { return Probe.hasEvent("created", "beta"); }, "beta", function () {
                    jeq(ids(r.stack), ["general", "alpha", "beta"], "history starts at three entries");
                    eq(r.canBack, true, "canBack with history");
                    eq(r.canForward, false, "canForward before any back");

                    eq(r.back(), true, "first back");
                    waitFor(function () { return r.currentId === "alpha" && Probe.hasEvent("created", "alpha"); }, "alpha again", function () {
                        jeq(ids(r.stack), ["general", "alpha"], "first back removes the top");
                        jeq(ids(r.forwardStack), ["beta"], "first back appends the leaving entry");
                        eq(r.stack[1].props.marker, "a", "back keeps entry props");
                        eq(r.forwardStack[0].props.marker, "b", "forward keeps leaving props");
                        eq(r.canBack, true, "canBack after one back");
                        eq(r.canForward, true, "canForward after one back");

                        eq(r.back(), true, "second back");
                        waitFor(function () { return r.currentId === "general"; }, "home again", function () {
                            jeq(ids(r.stack), ["general"], "second back leaves the root");
                            jeq(ids(r.forwardStack), ["beta", "alpha"], "forward is LIFO, most recent at the end");
                            eq(r.canBack, false, "canBack false at the root");
                            eq(r.canForward, true, "canForward true at the root");
                            r.setSearchQuery("hold");
                            eq(r.back(), false, "back at the root is a no-op");
                            eq(r.searchQuery, "hold", "root back leaves the query");
                            r.closeSearch();

                            eq(r.forward(), true, "first forward");
                            waitFor(function () { return r.currentId === "alpha"; }, "forward alpha", function () {
                                jeq(ids(r.stack), ["general", "alpha"], "forward restores the entry");
                                jeq(ids(r.forwardStack), ["beta"], "forward shrinks the forward stack");
                                eq(r.forward(), true, "second forward");
                                waitFor(function () { return r.currentId === "beta"; }, "forward beta", function () {
                                    jeq(ids(r.stack), ["general", "alpha", "beta"], "forward restores the full history");
                                    eq(r.forwardStack.length, 0, "forward stack is empty at the end");
                                    eq(r.forward(), false, "forward at the end is a no-op");
                                    done();
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testHistoryEdges(done) {
        configure(baseRoutes(), "general");
        var seeded = createRouter({
            stack: [{ id: "general", props: {} }],
            forwardStack: [{ id: "alpha", props: { marker: "f" } }]
        });
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            eq(seeded.canBack, false, "canBack is false with one entry even with forward history");
            eq(seeded.canForward, true, "canForward does not imply canBack");
            eq(seeded.forward(), true, "forward from a one-entry stack");
            waitFor(function () { return seeded.currentId === "alpha"; }, "alpha", function () {
                jeq(ids(seeded.stack), ["general", "alpha"], "forward appends");
                eq(seeded.forwardStack.length, 0, "forward history consumed");
                eq(seeded.canBack, true, "canBack after forward");
                seeded.destroy();
                currentRouter = null;

                configure(baseRoutes(), "general");
                var r = createRouter({});
                waitFor(function () { return Probe.hasEvent("created", "general"); }, "home two", function () {
                    r.push("alpha", { marker: "a" });
                    waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha two", function () {
                        r.push("beta", { marker: "b" });
                        waitFor(function () { return Probe.hasEvent("created", "beta"); }, "beta two", function () {
                            eq(r.back(), true, "back before branching");
                            waitFor(function () { return r.currentId === "alpha"; }, "alpha branch", function () {
                                eq(r.forwardStack.length, 1, "old forward branch exists");
                                eq(r.push("gamma", { marker: "g" }), true, "push after back");
                                waitFor(function () { return r.currentId === "gamma"; }, "gamma", function () {
                                    eq(r.forwardStack.length, 0, "push discards the old forward branch");
                                    jeq(ids(r.stack), ["general", "alpha", "gamma"], "branch stack");
                                    eq(r.pop(), true, "pop is a back alias");
                                    waitFor(function () { return r.currentId === "alpha"; }, "pop back", function () {
                                        jeq(ids(r.stack), ["general", "alpha"], "pop removes one entry");
                                        jeq(ids(r.forwardStack), ["gamma"], "pop records forward history");
                                        done();
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testReset(done) {
        configure([route("general", "pages/General.qml"), route("alpha", "pages/Alpha.qml"),
                   route("beta", "pages/Beta.qml")], "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("alpha", { marker: "a" });
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha", function () {
                r.push("beta", { marker: "b" });
                waitFor(function () { return Probe.hasEvent("created", "beta"); }, "beta", function () {
                    r.setSearchQuery("reset");
                    eq(r.reset(), true, "reset() uses home");
                    waitFor(function () { return r.currentId === "general"; }, "reset home", function () {
                        jeq(ids(r.stack), ["general"], "reset makes one entry");
                        eq(r.routeProps && Object.keys(r.routeProps).length, 0, "reset() clears props");
                        eq(r.forwardStack.length, 0, "reset clears forward history");
                        eq(r.searchQuery, "", "reset clears search");

                        r.push("alpha", { marker: "a" });
                        waitFor(function () { return r.currentId === "alpha"; }, "alpha again", function () {
                            eq(r.reset("", { marker: "h" }), true, "reset(\"\") uses home");
                            waitFor(function () { return r.currentId === "general"; }, "reset empty id", function () {
                                jeq(ids(r.stack), ["general"], "reset(\"\") makes one entry");
                                eq(r.routeProps.marker, "h", "reset(\"\") keeps supplied props");

                                r.push("alpha", { marker: "a" });
                                waitFor(function () { return r.currentId === "alpha"; }, "alpha third", function () {
                                    eq(r.reset(null, { marker: "hn" }), true, "reset(null) uses home");
                                    waitFor(function () { return r.currentId === "general"; }, "reset null", function () {
                                        eq(r.routeProps.marker, "hn", "reset(null) keeps supplied props");

                                        r.push("alpha", { marker: "a" });
                                        waitFor(function () { return r.currentId === "alpha"; }, "alpha fourth", function () {
                                            var before = ids(r.stack);
                                            r.setSearchQuery("keep-invalid");
                                            eq(r.reset("not-a-route"), false, "invalid reset fails");
                                            jeq(ids(r.stack), before, "invalid reset leaves the stack");
                                            eq(r.searchQuery, "keep-invalid", "invalid reset leaves the query");
                                            r.closeSearch();
                                            done();
                                        });
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testSearch(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.setSearchQuery("  ");
            eq(r.searchQuery, "  ", "setSearchQuery(whitespace) stores the raw query");
            r.setSearchQuery("x");
            eq(r.searchQuery, "x", "setSearchQuery stores the query");
            r.setSearchQuery(" x ");
            eq(r.searchQuery, " x ", "setSearchQuery does not trim the stored text");
            r.setSearchQuery(null);
            eq(r.searchQuery, "", "setSearchQuery(null) is empty");
            r.setSearchQuery(undefined);
            eq(r.searchQuery, "", "setSearchQuery(undefined) is empty");
            r.setSearchQuery(0);
            eq(r.searchQuery, "0", "setSearchQuery(stringifies 0)");
            r.closeSearch();
            eq(r.searchQuery, "", "closeSearch clears the query");

            r.setSearchQuery("success");
            eq(r.push("alpha", { marker: "a" }), true, "navigation push");
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha", function () {
                eq(r.searchQuery, "", "successful push clears the query");
                r.setSearchQuery("refresh");
                r.push("alpha", { marker: "a2" });
                waitFor(function () { return r.routeProps.marker === "a2"; }, "refresh", function () {
                    eq(r.searchQuery, "", "same-route refresh clears search");
                    r.setSearchQuery("back");
                    eq(r.back(), true, "back");
                    waitFor(function () { return r.currentId === "general"; }, "back home", function () {
                        eq(r.searchQuery, "", "successful back clears search");
                        r.setSearchQuery("forward");
                        eq(r.forward(), true, "forward");
                        waitFor(function () { return r.currentId === "alpha"; }, "forward alpha", function () {
                            eq(r.searchQuery, "", "successful forward clears search");
                            r.setSearchQuery("reset");
                            eq(r.reset(), true, "reset");
                            waitFor(function () { return r.currentId === "general"; }, "reset home", function () {
                                eq(r.searchQuery, "", "successful reset clears search");

                                r.setSearchQuery("keep");
                                eq(r.push("not-a-route", {}), false, "invalid push");
                                eq(r.searchQuery, "keep", "failed push keeps the query");
                                eq(r.reset("not-a-route"), false, "invalid reset");
                                eq(r.searchQuery, "keep", "failed reset keeps the query");
                                eq(r.back(), false, "root back");
                                eq(r.searchQuery, "keep", "root back keeps the query");
                                eq(r.forward(), false, "empty forward");
                                eq(r.searchQuery, "keep", "empty forward keeps the query");
                                r.closeSearch();

                                r.setSearchQuery("active");
                                r.active = false;
                                waitMs(80, function () {
                                    eq(r.searchQuery, "active", "deactivation keeps the query");
                                    r.active = true;
                                    waitFor(function () { return Probe.liveItems === 1; }, "reactivated", function () {
                                        eq(r.searchQuery, "active", "reload keeps the query");
                                        r.closeSearch();
                                        done();
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testSearchIndependent(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            var beforeStack = JSON.stringify(ids(r.stack));
            var beforeCreated = Probe.countEvent("created");
            var beforeLive = Probe.liveItems;
            r.setSearchQuery("independent");
            waitMs(60, function () {
                eq(JSON.stringify(ids(r.stack)), beforeStack, "setSearchQuery does not change the stack");
                eq(Probe.countEvent("created"), beforeCreated, "setSearchQuery does not reload");
                eq(Probe.liveItems, beforeLive, "setSearchQuery keeps one item");
                r.closeSearch();
                waitMs(40, function () {
                    eq(JSON.stringify(ids(r.stack)), beforeStack, "closeSearch does not change the stack");
                    eq(Probe.countEvent("created"), beforeCreated, "closeSearch does not reload");
                    eq(Probe.liveItems, beforeLive, "closeSearch keeps one item");
                    done();
                });
            });
        });
    }

    function testLoaderIdentity(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("shared1", { marker: "s1" });
            waitFor(function () { return Probe.hasEvent("created", "shared1"); }, "shared1", function () {
                var first = Probe.lastEvent("created").iid;
                var created = Probe.countEvent("created");
                var destroyed = Probe.countEvent("destroyed");
                r.push("shared2", { marker: "s2" });
                waitFor(function () {
                    return Probe.countEvent("created") === created
                        && Probe.lastEvent("props") && Probe.lastEvent("props").route === "shared2"
                        && r.routeProps.marker === "s2";
                }, "same-source update", function () {
                    eq(Probe.countEvent("created"), created, "same-source routes reuse the item");
                    eq(Probe.liveItems, 1, "one item remains live");
                    eq(Probe.lastEvent("created").iid, first, "the reused item keeps its instance id");
                    eq(r.currentId, "shared2", "the reused item gets the new route");
                    eq(r.routeProps.marker, "s2", "the reused item gets the new props");
                    eq(Probe.countEvent("destroyed"), destroyed, "same-source navigation destroys nothing");

                    r.push("beta", { marker: "b" });
                    waitFor(function () { return Probe.countEventFor("created", "beta") >= 1; }, "beta", function () {
                        var second = Probe.lastEvent("created").iid;
                        check(second !== first, "a different source creates a new instance");
                        eq(Probe.liveItems, 1, "the old item is destroyed before the new one remains");
                        eq(Probe.countEvent("destroyed"), destroyed + 1, "the old instance was destroyed");
                        eq(r.pageSource, "pages/Beta.qml", "the new source is loaded");

                        r.push("shared1", { marker: "s3" });
                        waitFor(function () { return Probe.countEventFor("created", "shared1") >= 2; }, "shared1 again", function () {
                            var third = Probe.lastEvent("created").iid;
                            check(third !== first, "returning to a page creates a new instance");
                            eq(Probe.liveItems, 1, "still one live item");
                            eq(Probe.countEvent("created"), created + 2, "each source change created one page");
                            done();
                        });
                    });
                });
            });
        });
    }

    function testActivation(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            var first = Probe.lastEvent("created").iid;
            var created = Probe.countEvent("created");
            r.active = false;
            waitFor(function () { return Probe.liveItems === 0; }, "unload", function () {
                jeq(ids(r.stack), ["general"], "deactivation keeps the stack");
                eq(r.currentId, "general", "deactivation keeps the current route");
                eq(r.pageSource, "pages/General.qml", "deactivation keeps the source identity");
                eq(r.loadError, "", "deactivation is not an error");
                eq(r.loading, false, "deactivation is not loading");
                r.active = true;
                waitFor(function () { return Probe.liveItems === 1; }, "reload", function () {
                    var second = Probe.lastEvent("created").iid;
                    check(second !== first, "activation creates a new item");
                    eq(Probe.countEvent("created"), created + 1, "activation loads the route once");
                    jeq(ids(r.stack), ["general"], "activation keeps the stack");

                    r.active = false;
                    waitFor(function () { return Probe.liveItems === 0; }, "unload two", function () {
                        r.active = true;
                        waitFor(function () { return Probe.liveItems === 1; }, "reload two", function () {
                            eq(Probe.liveItems, 1, "repeated toggles leave one item");
                            eq(r.currentId, "general", "repeated toggles keep the route");
                            eq(r.forwardStack.length, 0, "repeated toggles do not create history");

                            var createdBeforeCtx = Probe.countEvent("created");
                            var iidBeforeCtx = Probe.lastEvent("created").iid;
                            r.ctx = ctxB;
                            waitFor(function () {
                                return Probe.lastEvent("ctx") && Probe.lastEvent("ctx").extra.indexOf("B") >= 0;
                            }, "ctx update", function () {
                                eq(Probe.countEvent("created"), createdBeforeCtx, "replacing ctx reuses the item");
                                eq(Probe.lastEvent("created").iid, iidBeforeCtx, "replacing ctx keeps the instance");
                                eq(Probe.liveItems, 1, "replacing ctx keeps one item");

                                r.ctx = null;
                                waitFor(function () { return Probe.liveItems === 0; }, "ctx unload", function () {
                                    jeq(ids(r.stack), ["general"], "null ctx keeps the stack");
                                    eq(r.currentId, "general", "null ctx keeps the route");
                                    r.ctx = ctxA;
                                    waitFor(function () { return Probe.liveItems === 1; }, "ctx restore", function () {
                                        eq(Probe.countEvent("created"), createdBeforeCtx + 1, "restoring ctx reloads");
                                        check(Probe.lastEvent("created").extra.indexOf("A|general") === 0, "restored page gets ctx A and the current route");
                                        done();
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testInitialProperties(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            eq(Probe.lastEvent("created").extra, "A|general|-", "page bindings see ctx, route and props before completion");
            r.push("alpha", { marker: "m" });
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha", function () {
                eq(Probe.lastEvent("created").extra, "A|alpha|m", "initial properties reach the new page before its bindings");
                done();
            });
        });
    }

    function testRaceSupersession(done) {
        configure([route("general", "pages/General.qml"), route("alpha", "pages/Alpha.qml"),
                   route("beta", "pages/Beta.qml")], "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("alpha", { marker: "a" });
            r.push("beta", { marker: "b" });
            waitFor(function () { return Probe.hasEvent("created", "beta"); }, "beta wins", function () {
                waitMs(80, function () {
                    eq(r.currentId, "beta", "the last navigation wins");
                    eq(r.pageSource, "pages/Beta.qml", "the final source is loaded");
                    eq(Probe.hasEvent("created", "alpha"), false, "the superseded source was never created");
                    eq(Probe.liveItems, 1, "supersession leaves one item");
                    eq(r.loadError, "", "supersession is not an error");

                    r.destroy();
                    currentRouter = null;
                    configure([route("general", "pages/General.qml"), route("alpha", "pages/Alpha.qml")], "general");
                    var fresh = createRouter({});
                    waitFor(function () { return Probe.hasEvent("created", "general"); }, "fresh home", function () {
                        fresh.push("alpha", { marker: "cancel" });
                        fresh.active = false;
                        waitMs(100, function () {
                            eq(Probe.hasEvent("created", "alpha"), false, "deactivation cancels a scheduled load");
                            eq(Probe.liveItems, 0, "cancelled load creates no item");
                            eq(fresh.currentId, "alpha", "cancelled load keeps the route");
                            fresh.active = true;
                            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "cancelled load retried", function () {
                                eq(fresh.currentId, "alpha", "activation reloads the cancelled route");
                                eq(Probe.liveItems, 1, "activation creates exactly one item");
                                done();
                            });
                        });
                    });
                });
            });
        });
    }

    function testErrorRetry(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            var created = Probe.countEvent("created");
            r.retry();
            waitMs(80, function () {
                eq(r.loadError, "", "retry without an error is a no-op");
                eq(Probe.countEvent("created"), created, "retry without an error does not reload");
                eq(r.currentId, "general", "retry without an error keeps the route");

                r.push("broken", {});
                waitFor(function () { return r.loadError !== ""; }, "broken load", function () {
                    eq(r.currentId, "broken", "a failed load keeps the route");
                    jeq(ids(r.stack), ["general", "broken"], "a failed load keeps the stack");
                    eq(r.pageSource, "pages/Broken.qml", "a failed load keeps the source");
                    check(r.loadError.indexOf("pages/Broken.qml") >= 0, "the error names the page source");
                    eq(Probe.liveItems, 0, "a failed load has no item");
                    eq(r.loading, false, "a failed load is not loading");

                    eq(r.retry(), undefined, "retry returns nothing");
                    eq(r.loadError, "", "retry clears the error synchronously");
                    waitFor(function () { return r.loadError !== ""; }, "retry fails again", function () {
                        eq(r.currentId, "broken", "retry keeps the route");
                        jeq(ids(r.stack), ["general", "broken"], "retry keeps the stack");
                        check(r.loadError.indexOf("pages/Broken.qml") >= 0, "retry retried the same source");

                        r.push("alpha", { marker: "away" });
                        waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "away", function () {
                            r.back();
                            waitFor(function () { return r.loadError !== ""; }, "automatic retry", function () {
                                eq(r.currentId, "broken", "back returns to the failed route");
                                check(r.loadError.indexOf("pages/Broken.qml") >= 0, "re-entering retries the source");

                                r.push("alpha", { marker: "fixed" });
                                waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "away two", function () {
                                    var fixed = [];
                                    var old = baseRoutes();
                                    for (var i = 0; i < old.length; i++) {
                                        fixed.push(old[i].id === "broken"
                                            ? route("broken", "pages/Alpha.qml")
                                            : old[i]);
                                    }
                                    configure(fixed, "general");
                                    r.back();
                                    waitFor(function () { return Probe.hasEvent("created", "broken"); }, "fixed page", function () {
                                        eq(r.currentId, "broken", "fixed route is current");
                                        eq(r.loadError, "", "a successful re-entry clears the error");
                                        eq(r.pageSource, "pages/Alpha.qml", "the fixed source loads");
                                        eq(Probe.liveItems, 1, "the fixed page has one item");
                                        done();
                                    });
                                });
                            });
                        });
                    });
                });
            });
        });
    }

    function testEmptySource(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("emptygroup", {});
            waitMs(120, function () {
                jeq(ids(r.stack), ["general", "emptygroup"], "a childless group is still a stack entry");
                eq(r.currentId, "emptygroup", "the childless group is current");
                eq(r.pageSource, "", "a childless group has no source");
                eq(r.loadError, "", "a childless group is not a load error");
                eq(r.loading, false, "a childless group is not loading");
                eq(Probe.liveItems, 0, "a childless group creates no page");

                r.stack = [{ id: "ghost", props: {} }];
                waitMs(100, function () {
                    jeq(ids(r.stack), ["ghost"], "an unknown stack entry is kept");
                    eq(r.currentId, "ghost", "the unknown entry is current");
                    eq(r.pageSource, "", "an unknown id has no source");
                    eq(r.loadError, "", "an unknown id is not a load error");
                    eq(r.loading, false, "an unknown id is not loading");
                    eq(Probe.liveItems, 0, "an unknown id creates no page");
                    done();
                });
            });
        });
    }

    function testGroup(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            r.push("group", {});
            waitFor(function () { return Probe.countEvent("groupchild") >= 2; }, "group children", function () {
                eq(r.pageSource, "pages/GroupPage.qml", "a group route loads GroupPage.qml");
                eq(r.currentId, "group", "the group is current");
                jeq(ids(r.stack), ["general", "group"], "the group is pushed");
                eq(Probe.countEvent("groupchild"), 2, "the group page renders its children");
                var groupIid = Probe.lastEvent("created").iid;

                r.push("child1", { marker: "c" });
                waitFor(function () { return Probe.countEventFor("created", "child1") >= 1; }, "child", function () {
                    jeq(ids(r.stack), ["general", "group", "child1"], "a child push keeps the group beneath it");
                    eq(r.pageSource, "pages/Alpha.qml", "the child loads its component");
                    eq(Probe.liveItems, 1, "the group item is replaced by the child item");
                    eq(r.pop(), true, "pop returns from the child");
                    waitFor(function () { return Probe.countEventFor("created", "group") >= 2; }, "group again", function () {
                        jeq(ids(r.stack), ["general", "group"], "pop returns to the group");
                        eq(r.currentId, "group", "the group is current after pop");
                        eq(r.pageSource, "pages/GroupPage.qml", "the group source reloads");
                        eq(Probe.liveItems, 1, "one group item is live");
                        check(Probe.lastEvent("created").iid !== groupIid, "returning to the group creates a new GroupPage instance");
                        done();
                    });
                });
            });
        });
    }

    function testNoSideEffects(done) {
        configure(baseRoutes(), "general");
        var r = createRouter({});
        waitFor(function () { return Probe.hasEvent("created", "general"); }, "home", function () {
            var props = { marker: "keep" };
            r.push("alpha", props);
            eq(r.stack[1].props.marker, "keep", "push stores the supplied props");
            eq(r.routeProps.marker, "keep", "routeProps exposes the current props");
            jeq(Object.keys(r.stack[0]).sort(), ["id", "props"], "stack entries have exactly id and props");
            waitFor(function () { return Probe.hasEvent("created", "alpha"); }, "alpha", function () {
                Registry.calls = [];
                r.push("beta", { marker: "b" });
                r.back();
                r.forward();
                r.reset();
                waitMs(120, function () {
                    var created = Probe.countEvent("created");
                    r.push("not-a-route", {});
                    r.reset("not-a-route");
                    waitMs(100, function () {
                        eq(Probe.countEvent("created"), created, "invalid navigation loads no page");
                        for (var i = 0; i < Registry.calls.length; i++) {
                            var name = Registry.calls[i].name;
                            check(name === "home" || name === "find" || name === "sourceFor",
                                "router calls only home/find/sourceFor, saw " + name);
                        }
                        done();
                    });
                });
            });
        });
    }
}
