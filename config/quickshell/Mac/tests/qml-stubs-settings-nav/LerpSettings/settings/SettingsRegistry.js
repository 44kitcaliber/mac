.pragma library

// Behavioural stand-in for SettingsRegistry.js used by the B5 router harness.
// The router contract uses only home(), find() and sourceFor(); the other
// functions exist so the harness can detect an implementation that reaches
// into landing/children/search/navigation.

var routes = [];
var homeRoute = null;
var calls = [];

function configure(list, homeId) {
    routes = list ? list : [];
    homeRoute = null;
    for (var i = 0; i < routes.length; i++)
        if (routes[i].id === homeId) homeRoute = routes[i];
    calls = [];
}

function logCall(name, arg) {
    calls.push({ name: name, arg: arg === undefined ? "" : String(arg) });
}

function home() {
    logCall("home");
    return homeRoute;
}

function find(id) {
    logCall("find", id);
    return findBy(routes, String(id));
}

function findBy(list, id) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === id) return list[i];
        if (list[i].children && list[i].children.length > 0) {
            var nested = findBy(list[i].children, id);
            if (nested) return nested;
        }
    }
    return null;
}

function sourceFor(route) {
    logCall("sourceFor", route ? route.id : "");
    if (!route) return "";
    if (route.component) return route.component;
    if (route.group && route.children && route.children.length > 0) return "pages/GroupPage.qml";
    return "";
}

// Not part of the router contract. Any call is a failure in the harness.
function landing(id) {
    logCall("landing", id);
    return id;
}

function children(id) {
    logCall("children", id);
    return [];
}

function search(query) {
    logCall("search", query);
    return [];
}

function navigation() {
    logCall("navigation");
    return [];
}
