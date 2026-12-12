import std;
import kv_cas from "..";
import os;
fn fixture() -> u8[>..] {
    let path = str("kv-", random_seed()); var log = str(""); var ops = str("");
    assert(cas_log::add_op(ops, "ns/b", "old", false) == 0);
    assert(cas_log::add_op(ops, "ns/a", "", false) == 0);
    assert(cas_log::add_op(ops, "ns2/x", "other", false) == 0);
    assert(cas_log::commit_file(path, log, 0, 2, ops) == 0);
    let before = str(log); ops.clear();
    assert(cas_log::add_op(ops, "ns/b", "new", false) == 0);
    assert(cas_log::add_op(ops, "ns/a", "", true) == 0);
    let valid = str(ops); assert(cas_log::add_op(ops, "ns/a", "again", false) == 0);
    assert(cas_log::commit_file(path, log, 2, 5, ops) == 6 && log[..] == before[..]);
    var disk = str(""); assert(read_file(path, disk) && disk[..] == before[..]);
    assert(cas_log::commit_file(path, log, 2, 5, valid) == 0);
    var rows: cas_log::Row[>..] = []; assert(cas_log::range_at(log, 2, "ns/", "ns0", rows) == 0 && rows.len == 2);
    assert(log[rows[0].key..rows[0].value] == "ns/a" && rows[0].end == rows[0].value && log[rows[1].value..rows[1].end] == "old");
    assert(cas_log::range_at(log, 5, "ns/", "ns0", rows) == 0 && rows.len == 1 && log[rows[0].value..rows[0].end] == "new");
    assert(cas_log::range_at(log, 5, "z", "", rows) == 0 && rows.len == 0);
    assert(write_file(path, log[..log.len - 1])); disk.clear(); assert(read_file(path, disk) && delete_file(path));
    var state = cas_log::Recovery { .. }; assert(cas_log::replay(disk, rows, state) == 0 && state.torn && state.latest == 2 && rows.len == 3 && state.valid == before.len);
    assert(cas_log::commit_batch(disk, 2, 5, valid) == 4);
    var recovered = str(disk[..state.valid]); assert(cas_log::commit_batch(recovered, 2, 5, valid) == 0 && recovered[..] == log[..]); return recovered;
}
fn main() {
    var log = fixture(); var result = kv_cas::Result { .. };
    assert(kv_cas::compare_swap(log, "ns/a", 0, false, "", 6, "", false, result) == 8);
    assert(kv_cas::compare_swap(log, "ns/a", 5, false, "", 6, "", false, result) == 0 && !result.existed);
    assert(kv_cas::compare_swap(log, "ns/a", 6, true, "", 7, "", true, result) == 0 && result.existed);
    assert(kv_cas::compare_swap(log, "ns/a", 7, false, "", 8, "", false, result) == 0);
    let saved = str(log);
    assert(kv_cas::compare_swap(log, "ns/a", 6, true, "", 9, "stale", false, result) == 8 && log[..] == saved[..] && result.revision == 8);
    var ops = str(""); assert(cas_log::add_op(ops, "ns/a", "a", false) == 0 && cas_log::add_op(ops, "ns/b", "b", false) == 0);
    assert(kv_cas::compare_batch(log, [8, 2], 9, ops) == 8 && log[..] == saved[..]);
    assert(kv_cas::compare_batch(log, [8, 5], 9, ops) == 0);
    var rows: cas_log::Row[>..] = []; assert(cas_log::range_at(log, 9, "ns/", "ns0", rows) == 0 && rows.len == 2);
    assert(rows[0].revision == 9 && rows[1].revision == 9 && log[rows[0].value..rows[0].end] == "a" && log[rows[1].value..rows[1].end] == "b");
    assert(kv_cas::cas_diagnostic(8) == "key revision changed"); print("E2E OK");
}
