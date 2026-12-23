#!/usr/bin/env python3
"""全量测试分份并行跑（云端用）：每份一个独立工作副本、独立 HOME（存档目录不互踩），最后汇总。

    GODOT=/usr/local/bin/godot python3 tools/test_shards.py --shards 4 --out /tmp/shards [--stats 上次的.json]

只测已提交的 HEAD。--stats 给上次的套件耗时就按耗时分配，没有就轮流分。
每份走 tools/test.sh 同一套判据（SCRIPT ERROR、非预期 ERROR）；脚本加载、内容一致、静态警告另开一份跑。
只在分份时才出现的失败，要单独跑那个套件确认。
"""
import argparse, json, os, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")


def sh(*args, cwd=ROOT):
    return subprocess.run(args, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def split(count, stats):
    suites = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "tests").rglob("test_*.gd") if p.name != "test_case.gd")
    cost = {}
    if stats:
        cost = {r["path"].replace("res://", ""): r["usec"] for r in json.loads(Path(stats).read_text())["suites"]}
    mean = sum(cost.values()) / len(cost) if cost else 1
    bins = [[0, []] for _ in range(count)]
    for s in sorted(suites, key=lambda s: (-cost.get(s, mean), s)):
        b = min(bins, key=lambda b: b[0])
        b[0] += cost.get(s, mean)
        b[1].append(s)
    return [sorted(b[1]) for b in bins]


def prepare(out, name, head):
    tree, home = out / name / "tree", out / name / "home"
    home.mkdir(parents=True, exist_ok=True)
    if tree.exists():
        sh("git", "checkout", "-q", "-f", "--detach", head, cwd=tree)
        sh("git", "clean", "-fdq", cwd=tree)
    else:
        sh("git", "worktree", "add", "-q", "--detach", str(tree), head)
        if (ROOT / ".godot").exists():
            sh("cp", "-r", str(ROOT / ".godot"), str(tree / ".godot"))
    env = dict(os.environ, HOME=str(home), TMPDIR=str(home), GODOT=GODOT, PACKSDC_DEEP="0",
               PACKSDC_TEST_STATS=str(home / "stats.json"))
    return tree, home, env


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--shards", type=int, default=4)
    ap.add_argument("--out", default="/tmp/shards")
    ap.add_argument("--stats")
    a = ap.parse_args()
    out, head = Path(a.out), sh("git", "rev-parse", "HEAD")
    jobs = []
    for i, suites in enumerate(split(a.shards, a.stats)):
        tree, home, env = prepare(out, "s%d" % i, head)
        (home / "stats.json").unlink(missing_ok=True)
        # 先导入再跑；第 0 份顺带查脚本加载与内容
        cmd = '"$GODOT" --headless --path . --import >"$HOME/import.log" 2>&1; ' \
              'timeout 3600 "$GODOT" --headless --path . --script res://tests/run_tests.gd -- "$@" >"$HOME/tests.log" 2>&1; echo $? >"$HOME/code"'
        jobs.append((home, subprocess.Popen(["bash", "-c", cmd, "shard", *suites], cwd=tree, env=env)))
    tree, home, env = prepare(out, "checks", head)
    checks = subprocess.Popen(["bash", "-c",
        '"$GODOT" --headless --path . --import >"$HOME/import.log" 2>&1; '
        '"$GODOT" --headless --path . --script res://tools/check_scripts.gd >"$HOME/scripts.log" 2>&1; echo "脚本加载 退出码 $?"; '
        '"$GODOT" --headless --path . --script res://tools/check_content.gd >"$HOME/content.log" 2>&1; echo "内容一致 退出码 $?"; '
        'bash tools/warnings.sh 2>&1 | tail -3'], cwd=tree, env=env, stdout=open(home / "checks.txt", "w"), stderr=subprocess.STDOUT)
    allowed = [re.compile(l) for l in (ROOT / "tools/expected_errors.txt").read_text().splitlines()
               if l.strip() and not l.strip().startswith("#")]
    bad, total, failed = 0, 0, []
    for home, p in jobs:
        p.wait()
        log = (home / "tests.log").read_text(errors="replace").splitlines()
        errs = [l for l in log if "SCRIPT ERROR" in l or (re.match(r"(USER )?ERROR:", l) and not any(r.search(l) for r in allowed))]
        stats = json.loads((home / "stats.json").read_text()) if (home / "stats.json").exists() else None
        if stats is None:
            errs.append("没有跑到结束摘要")
        else:
            total += stats["checks"]
            failed += stats["failures"] + ["未覆盖 " + g for g in stats["gaps"]]
        print("%s 退出码 %s  耗时 %ds  错误 %d" % (home.parent.name, (home / "code").read_text().strip(),
              stats["elapsed_ms"] // 1000 if stats else -1, len(errs)))
        for l in errs[:10]:
            print("   ", l[:300])
        bad += len(errs)
    checks.wait()
    print((home.parent.parent / "checks/home/checks.txt").read_text())
    print("合计 %d 项断言，失败 %d" % (total, len(failed)))
    for f in failed:
        print("  ✗", f[:400])
    sys.exit(1 if bad or failed else 0)


if __name__ == "__main__":
    main()
