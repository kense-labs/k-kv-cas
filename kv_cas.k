namespace kv_cas;
import std;
import .internal.cas_log;
struct Result { revision: i64 = 0, previous: i64 = 0, existed: bool = false, deleted: bool = false }
fn cas_diagnostic(rc: i64) -> const u8[:] {
    if rc == 8 { return "key revision changed"; } if rc == 9 { return "key absent"; }
    if rc == 10 { return "value changed"; } return cas_log::batch_diagnostic(rc);
}
// Expected revision zero means never observed. A deleted key retains its
// tombstone revision. A value predicate also requires a present key.
fn compare_swap(log: u8[>..]&, key: const u8[:], expected: i64, check_value: bool, prior: const u8[:], rev: i64, value: const u8[:], deleted: bool, out: Result&) -> i64 {
    if expected < 0 || prior.len > 1048576 || (!check_value && prior.len != 0) { return 1; }
    var ops = str(""); let valid = cas_log::add_op(ops, key, value, deleted); if valid != 0 { return valid; }
    var rows: cas_log::Row[>..] = []; var state = cas_log::Recovery { .. };
    let rc = cas_log::replay(log, rows, state); if rc != 0 { return rc; } if state.torn { return 4; }
    if rev <= state.latest { return 3; }
    var previous = 0; var present = false; var same = false;
    for j in rows.len {
        let r = rows[rows.len - j - 1]; if log[r.key..r.value] != key { continue; }
        previous = r.revision; present = !r.deleted; same = log[r.value..r.end] == prior; break;
    }
    if expected != previous { return 8; }
    if !present && (deleted || check_value) { return 9; }
    if check_value && !same { return 10; }
    let code = cas_log::commit_batch(log, state.latest, rev, ops); if code != 0 { return code; }
    out = Result { rev, previous, present, deleted }; return 0;
}
// Each position in expected corresponds to one encoded operation.
// Compare all keys against the same snapshot before publishing any write.
fn compare_batch(log: u8[>..]&, expected: const i64[:], rev: i64, ops: const u8[:]) -> i64 {
    if expected.len == 0 || expected.len > 256 || ops.len > 4194304 { return 1; }
    var edits: cas_log::Row[>..] = []; let parse = cas_log::parse_ops(ops, 0, ops.len, rev, edits);
    if parse != 0 { return parse; } if expected.len != edits.len { return 1; }
    var rows: cas_log::Row[>..] = []; var state = cas_log::Recovery { .. };
    let rc = cas_log::replay(log, rows, state); if rc != 0 { return rc; } if state.torn { return 4; }
    if rev <= state.latest { return 3; }
    for i in edits.len {
        if expected[i] < 0 { return 1; }
        let op = edits[i]; var prev = 0; var present = false;
        for j in rows.len {
            let r = rows[rows.len - j - 1]; if log[r.key..r.value] != ops[op.key..op.value] { continue; }
            prev = r.revision; present = !r.deleted; break;
        }
        if prev != expected[i] { return 8; } if op.deleted && !present { return 9; }
    }
    return cas_log::commit_batch(log, state.latest, rev, ops);
}
