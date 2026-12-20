.pragma library

// The last line of a process's output, or `fallback` when there is none. Tools
// print their reason for failing last, after any progress noise.
function lastLine(text, fallback) {
    return (text || "").trim().split("\n").pop() || fallback;
}
