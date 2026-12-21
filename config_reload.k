namespace config_reload;
import std;
import os;

struct Entry { key: u8[..127] = "", value: u8[..1023] = "", layer: i64 = 0, line: i64 = 0 }
struct Problem { key: u8[..127] = "", line: i64 = 0, layer: i64 = 0 }
struct Snapshot { version: i64 = 0, rows: Entry[>..] = [] }

inline fn problem(err: Problem&, key: const u8[:], line: i64, layer: i64, code: i64) -> i64 {
    err.key = key[0..(if key.len > 127 { 127 } else { key.len })];
    err.line = line;
    err.layer = layer;
    return code;
}

inline fn valid_key(key: const u8[:]) -> bool {
    if key.len == 0 || key.len > 127 { return false; }
    var first = true;
    for c in key {
        if c == 46 { if first { return false; } first = true; continue; }
        if c != 95 && !ascii::is_alpha(c) && (first || (c != 45 && !ascii::is_digit(c))) { return false; }
        first = false;
    }
    return !first;
}

inline fn lookup(rows: const Entry[:], key: const u8[:]) -> i64 {
    for i in rows.len {
        if rows[i].key[..] == key { return i; }
    }
    return -1;
}

inline fn snapshot_reset(state: Snapshot&) {
    state.version = 0;
    state.rows.clear();
}

inline fn snapshot_has(state: const Snapshot&, key: const u8[:]) -> bool {
    return lookup(state.rows[..], key) >= 0;
}

inline fn snapshot_get(state: const Snapshot&, key: const u8[:]) -> const u8[:] {
    let i = lookup(state.rows[..], key);
    return if i < 0 { "" } else { state.rows[i].value[..] };
}

inline fn check_rows(rows: const Entry[:], err: Problem&) -> i64 {
    for i in rows.len {
        if rows[i].layer < 0 || rows[i].line < 0 || !valid_key(rows[i].key[..]) || contains(rows[i].value[..], 0) {
            return problem(err, rows[i].key[..], rows[i].line, rows[i].layer, 1);
        }
        if lookup(rows[0..i], rows[i].key[..]) >= 0 {
            return problem(err, rows[i].key[..], rows[i].line, rows[i].layer, 2);
        }
    }
    return 0;
}

inline fn reload_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "loaded"; }
    if rc == 1 { return "invalid field"; }
    if rc == 2 { return "duplicate key"; }
    if rc == 3 { return "invalid layer or version"; }
    if rc == 4 { return "unreadable file"; }
    return "unchanged";
}

fn reload_text(data: const u8[:], base: const Entry[:], layer: i64, state: Snapshot&, err: Problem&) -> i64 {
    let rc = check_rows(base, err);
    if rc != 0 { return rc; }
    if layer < 0 { return problem(err, "", 0, layer, 3); }
    var next: Entry[>..] = [];
    for i in base.len {
        if base[i].layer >= layer { return problem(err, base[i].key[..], base[i].line, layer, 3); }
        next.push(base[i]);
    }
    var line = 0;
    var pos = 0;
    let dn = data.len;
    while pos <= dn {
        var end = pos;
        while end < dn && data[end] != 10 { end += 1; }
        let raw = data[pos..end];
        line += 1;
        let text = trim(raw);
        if text.len > 0 && text[0] != 35 {
            var eq = -1;
            for q in text.len {
                if text[q] == 61 { eq = q; break; }
            }
            let found = eq >= 0;
            let name = if found { trim(text[..eq]) } else { text };
            let value = if found { trim(text[(eq + 1)..]) } else { text[0..0] };
            if !found || !valid_key(name) || value.len > 1023 || contains(value, 0) {
                return problem(err, name, line, layer, 1);
            }
            let id = lookup(next, name);
            let entry = Entry { key: name, value: value, layer: layer, line: line };
            if id < 0 {
                next.push(entry);
            } else {
                if next[id].layer == layer { return problem(err, name, line, layer, 2); }
                next[id] = entry;
            }
        }
        if end == dn { break; }
        pos = end + 1;
    }
    var same = state.version > 0 && state.rows.len == next.len;
    if same {
        for i in next.len {
            if state.rows[i].key[..] != next[i].key[..]
                || state.rows[i].value[..] != next[i].value[..]
                || state.rows[i].line != next[i].line
                || state.rows[i].layer != next[i].layer
            {
                same = false;
                break;
            }
        }
    }
    if same { return 5; }
    if state.version < 0 || state.version == 9223372036854775807 { return problem(err, "", 0, layer, 3); }
    state.rows.clear();
    state.rows.append(next);
    state.version += 1;
    return 0;
}

fn reload_if_changed(path: const u8[:], base: const Entry[:], layer: i64, state: Snapshot&, err: Problem&) -> i64 {
    let rc = check_rows(base, err);
    if rc != 0 { return rc; }
    if layer < 0 { return problem(err, "", 0, layer, 3); }
    for i in base.len {
        if base[i].layer >= layer { return problem(err, base[i].key[..], base[i].line, layer, 3); }
    }
    if contains(path, 0) || stat_kind(path, false) != 1 || stat_size(path, false) > 1048576 {
        return problem(err, "", 0, layer, 4);
    }
    var data = str("");
    if !read_file(path, data) || data.len > 1048576 {
        return problem(err, "", 0, layer, 4);
    }
    return reload_text(data[..], base, layer, state, err);
}
