import QtQuick
import QtTest
import "../../de/.config/quickshell/music/RowSync.js" as RowSync

// The browse lists key rows by URI, and a playlist can hold the same file
// twice, so a delete must remove exactly one row and leave the rest in place.
TestCase {
    name: "RowSync"

    ListModel { id: model }

    function test_deleteKeepsTheRowsAround() {
        var uri = row => row.file;
        var before = [{ file: "a" }, { file: "b" }, { file: "a" }, { file: "c" }];
        RowSync.sync(model, [], before, uri);
        compare(model.count, 4);
        for (var i = 0; i < 4; i++) model.setProperty(i, "n", i + 1);

        var after = [{ file: "a" }, { file: "a" }, { file: "c" }];
        var edit = RowSync.sync(model, before, after, uri);
        compare(edit, { at: 1, count: 0, removed: 1 });
        compare([0, 1, 2].map(i => model.get(i).n), [1, 3, 4]);
    }
}
