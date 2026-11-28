pragma Singleton
// Recording notification double for pre-launch validation failures.
import QtQml

QtObject {
    property var posts: []

    function post(title, body) {
        var next = posts.slice();
        next.push({ title: String(title), body: String(body) });
        posts = next;
    }
    function reset() { posts = []; }
}
