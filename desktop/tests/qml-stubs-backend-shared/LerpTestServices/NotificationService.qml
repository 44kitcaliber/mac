pragma Singleton
// Recording notification sink.
import QtQml

QtObject {
    property var posts: []

    function post(title, body) {
        var next = posts.slice();
        next.push({ title: String(title), body: String(body) });
        posts = next;
    }
}
