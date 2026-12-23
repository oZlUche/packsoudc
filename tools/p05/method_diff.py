"""P05 提测：逐方法对照 P04 全量（P05.md「以 P04 的 437 套件、2011 方法作覆盖对照，比较逐方法变化」）。

用法：python3 -I tools/p05/method_diff.py <P04 methods.tsv> <列名> <本次 godot_suite_stats.json> <输出 tsv>
P04 清单取 docs/reports/testing/evidence/2026-12-14-p04-third/methods.tsv 的 d69ef4011_full 列（Codex 第四次验收确认 9c76bc9a0 与之逐项一致）。
输出每个方法一行：套件、方法、P04 断言数、本次断言数、状态（相同 / 断言数变了 / 新增 / 删除）；末尾汇总。删除的方法要逐个说明。
"""
import csv
import json
import sys


def main() -> int:
    old_path, col, stats_path, out_path = sys.argv[1:5]
    old = {}
    with open(old_path, encoding="utf-8") as f:
        rows = csv.reader(f, delimiter="\t")
        head = next(rows)
        i = head.index(col)
        for r in rows:
            if len(r) > i and r[i] not in ("", "-"):
                old[(r[0], r[1])] = int(r[i])
    with open(stats_path, encoding="utf-8") as f:
        stats = json.load(f)
    new = {}
    for s in stats["suites"]:
        for m, n in s["methods"].items():
            new[(s["path"], m)] = int(n)
    keys = sorted(set(old) | set(new))
    count = {"相同": 0, "断言数变了": 0, "新增": 0, "删除": 0}
    with open(out_path, "w", encoding="utf-8") as f:
        f.write("套件\t方法\tP04\t本次\t状态\n")
        for k in keys:
            a, b = old.get(k), new.get(k)
            st = "新增" if a is None else "删除" if b is None else "相同" if a == b else "断言数变了"
            count[st] += 1
            f.write("%s\t%s\t%s\t%s\t%s\n" % (k[0], k[1], "-" if a is None else a, "-" if b is None else b, st))
        f.write("\n")
        f.write("P04 套件 / 方法\t%d / %d\n" % (len({k[0] for k in old}), len(old)))
        f.write("本次套件 / 方法\t%d / %d\n" % (len(stats["suites"]), len(new)))
        f.write("本次断言 / 失败 / 跳过 / 覆盖缺口\t%d / %d / %d / %d\n" % (stats["checks"], len(stats["failures"]), len(stats["skips"]), len(stats["gaps"])))
        for st, n in count.items():
            f.write("%s\t%d\n" % (st, n))
    print(" ".join("%s=%d" % kv for kv in count.items()), "old=%d new=%d" % (len(old), len(new)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
