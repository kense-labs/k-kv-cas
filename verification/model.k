import std;
import kv_cas from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var k = 0;
    for state in 4 {
        var log = str(""); var ops = str("");
        assert(cas_log::add_op(ops, "other", "z", false) == 0);
        if state != 0 { assert(cas_log::add_op(ops, "k", if state == 1 { "v" } else { "" }, state == 3) == 0); }
        assert(cas_log::commit_batch(log, 0, 2, ops) == 0);
        let exists = state == 1 || state == 2; let old = if state == 0 { 0 } else { 2 };
        for expected in 4 { for pred in 4 { for action in 3 { for rev in [2, 3] {
            var copy = str(log); var result = kv_cas::Result { 99, 88, true, true };
            let val = if action == 0 { "new" } else { "" };
            let rc = kv_cas::compare_swap(copy, "k", expected, pred != 0, if pred == 1 { "v" } else if pred == 3 { "x" } else { "" }, rev, val, action == 2, result);
            let code = if rev == 2 { 3 } else if old != expected { 8 } else if !exists && (pred != 0 || action == 2) { 9 } else if pred != 0 && pred != state { 10 } else { 0 };
            var post = copy[..] == log[..] && result.revision == 99 && result.previous == 88 && result.existed && result.deleted;
            if code == 0 {
                var rows: cas_log::Row[>..] = [];
                post = cas_log::range_at(copy, rev, "k", "l", rows) == 0 && result.previous == old && result.revision == 3 && result.existed == exists && result.deleted == (action == 2);
                post = post && (if action == 2 { rows.len == 0 } else { rows.len == 1 && copy[rows[0].value..rows[0].end] == val });
            }
            law(k, code == 0, rc == 0, rc == code && post); k += 1;
        } } } }
        for x in 4 { for y in 4 {
            var copy = str(log); var edits = str("");
            assert(cas_log::add_op(edits, "other", "1", false) == 0 && cas_log::add_op(edits, "k", "2", false) == 0);
            let rc = kv_cas::compare_batch(copy, [x, y], 3, edits);
            let want = x == 2 && y == old;
            var rows: cas_log::Row[>..] = [];
            let post = if want { cas_log::range_at(copy, 3, "", "", rows) == 0 && rows.len == 2 && rows[0].revision == 3 && rows[1].revision == 3 } else { rc == 8 && copy[..] == log[..] };
            law(k, want, rc == 0, post); k += 1;
        } }
    }
}
