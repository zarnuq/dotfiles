.pragma library

// Brings a count-only ListModel from oldRows to newRows with incremental
// remove/insert over the common prefix and suffix, compared by key(row). An
// array model resets the ListView on every assignment and throws it back to
// the top; a ListModel edited this way keeps every row above the change, so
// the scroll offset stays. Returns the edit, for the queue's banner.
function sync(model, oldRows, newRows, key) {
    var oldCount = oldRows.length;
    var newCount = newRows.length;
    var limit = Math.min(oldCount, newCount);
    var prefix = 0;
    while (prefix < limit && key(oldRows[prefix]) === key(newRows[prefix])) prefix++;
    var suffix = 0;
    while (suffix < limit - prefix
           && key(oldRows[oldCount - 1 - suffix]) === key(newRows[newCount - 1 - suffix]))
        suffix++;

    var removeCount = oldCount - prefix - suffix;
    var insertCount = newCount - prefix - suffix;
    if (removeCount > 0) model.remove(prefix, removeCount);
    for (var i = 0; i < insertCount; i++) {
        if (prefix + i >= model.count) model.append({ n: 0 });
        else model.insert(prefix + i, { n: 0 });
    }
    return { at: prefix, count: insertCount, removed: removeCount };
}
