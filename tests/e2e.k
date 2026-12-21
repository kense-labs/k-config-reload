import std;
import config_reload from "..";
import os;
fn main() {
    let file = str("reload-", random_seed());
    let base = [config_reload::Entry { key: "app.name", value: "base", .. }];
    var state = config_reload::Snapshot { .. };
    var err = config_reload::Problem { .. };
    assert(!config_reload::snapshot_has(state, "app.name") && config_reload::snapshot_get(state, "app.name") == "");
    assert(config_reload::reload_text("app.name=mem", base[..], 1, state, err) == 0 && config_reload::snapshot_get(state, "app.name") == "mem");
    config_reload::snapshot_reset(state);
    assert(state.version == 0 && !config_reload::snapshot_has(state, "app.name"));

    assert(write_file_atomic(file, "") && config_reload::reload_if_changed(file, base[..], 1, state, err) == 0 && state.rows[0].value[..] == "base");
    let src = "# test\r\napp.name = x\r\nport=80\n";
    assert(write_file_atomic(file, src) && config_reload::reload_if_changed(file, base[..], 1, state, err) == 0 && state.version == 2 && state.rows[0].layer == 1 && state.rows[0].line == 2 && state.rows[0].value[..] == "x");
    assert(config_reload::snapshot_has(state, "port") && config_reload::snapshot_get(state, "port") == "80");
    assert(config_reload::reload_diagnostic(config_reload::reload_if_changed(file, base[..], 1, state, err)) == "unchanged");
    assert(write_file_atomic(file, "app.name=y\napp.name=z") && config_reload::reload_if_changed(file, base[..], 1, state, err) == 2 && err.line == 2 && err.key[..] == "app.name" && state.version == 2 && state.rows.len == 2);
    assert(delete_file(file) && config_reload::reload_if_changed(file, base[..], 1, state, err) == 4 && state.rows[0].value[..] == "x");
    assert(write_file_atomic(file, src) && config_reload::reload_if_changed(file, base[..], 1, state, err) == 5);
    assert(write_file_atomic(file, "") && config_reload::reload_if_changed(file, base[..], 1, state, err) == 0 && state.version == 3 && state.rows.len == 1 && state.rows[0].layer == 0 && delete_file(file));
    print("E2E OK");
}
