import std;
import config_reload from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
import os;
fn main() {
    let file = str("model-", random_seed());
    let base = [config_reload::Entry { key: "a", value: "default", .. }];
    let lines = ["", "a=x", "a=y", "a=x\na=y", "bad", "1=invalid"];
    let values = ["default", "x", "y"];
    var k = 0;
    var state = config_reload::Snapshot { .. };
    var e = config_reload::Problem { .. };
    for first in 3 { for next in 6 { for layer in 1..5 {
        config_reload::snapshot_reset(state);
        assert(write_file_atomic(file, lines[first]));
        let start = config_reload::reload_if_changed(file, base[..], layer, state, e);
        assert(write_file_atomic(file, lines[next]));
        let rc = config_reload::reload_if_changed(file, base[..], layer, state, e);
        let want = next < 3;
        let index = if want { next } else { first };
        let changed = want && first != next;
        let expected = if want { if changed { 0 } else { 5 } } else { if next == 3 { 2 } else { 1 } };
        var ok = start == 0
            && rc == expected
            && state.version == (if changed { 2 } else { 1 })
            && state.rows.len == 1
            && config_reload::snapshot_has(state, "a")
            && config_reload::snapshot_get(state, "a") == values[index]
            && state.rows[0].layer == (if index == 0 { 0 } else { layer });
        if !want && e.line != (if next == 3 { 2 } else { 1 }) { ok = false; }
        law(k, want, rc == 0 || rc == 5, ok);
        k += 1;
    } } }
    assert(delete_file(file));
}
