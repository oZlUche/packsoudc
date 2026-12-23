#!/usr/bin/env python3
"""全量测试分份并行跑（云端用）：每个并行位一个独立工作副本，每份独立 HOME（存档目录不互踩），最后汇总。

    GODOT=/usr/local/bin/godot python3 tools/test_shards.py --out /tmp/shards [--stats 上次的.json]

只测已提交的 HEAD。--stats 给上次的套件耗时就按耗时分配，没有就轮流分。
每份走 tools/test.sh 同一套判据（SCRIPT ERROR、非预期 ERROR）；脚本加载、内容一致、静态警告另开一份跑。
只在分份时才出现的失败，要单独跑那个套件确认。
"""
import argparse, json, os, queue, re, shutil, subprocess, sys, threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")


def sh(*args, cwd=ROOT):
    return subprocess.run(args, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def split(count, stats, only=None):
    suites = sorted(str(p.relative_to(ROOT)) for p in (ROOT / "tests").rglob("test_*.gd") if p.name != "test_case.gd")
    if only:
        suites = [s for s in suites if s in only]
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


prepare_lock = threading.Lock()


def prepare(out, name, head):
    tree = out / name
    with prepare_lock:     # git worktree 同时只能加一个
        if tree.exists():
            sh("git", "checkout", "-q", "-f", "--detach", head, cwd=tree)
            sh("git", "clean", "-fdq", cwd=tree)
        else:
            sh("git", "worktree", "add", "-q", "--detach", str(tree), head)
            if (ROOT / ".godot").exists():
                sh("cp", "-r", str(ROOT / ".godot"), str(tree / ".godot"))
    home = out / (name + "-import")
    home.mkdir(parents=True, exist_ok=True)
    r = subprocess.run([GODOT, "--headless", "--path", ".", "--import"], cwd=tree, env=dict(os.environ, HOME=str(home)),
                       capture_output=True, text=True)
    if r.returncode or re.search("SCRIPT ERROR|Failed to load script|Parse Error", r.stdout + r.stderr):
        raise SystemExit("导入失败 " + (r.stdout + r.stderr)[-1500:])
    return tree


RUN = ('timeout 3600 "$GODOT" --headless --path . --script res://tests/run_tests.gd -- "$@" >"$HOME/tests.log" 2>&1; '
       'echo $? >"$HOME/code"')
CHECKS = ('"$GODOT" --headless --path . --script res://tools/check_scripts.gd >"$HOME/scripts.log" 2>&1; echo "脚本加载 退出码 $?"; '
          '"$GODOT" --headless --path . --script res://tools/check_content.gd >"$HOME/content.log" 2>&1; echo "内容一致 退出码 $?"; '
          'bash tools/warnings.sh; echo "静态警告 退出码 $?"')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--shards", type=int, default=16, help="分成几份；份越小，单个进程占的内存越少")
    ap.add_argument("--jobs", type=int, default=3, help="同时跑几份（一份约占 1 核，跑久了能吃到 2～3 GB）")
    ap.add_argument("--out", default="/tmp/shards")
    ap.add_argument("--stats", help="上次的 godot_suite_stats.json 或本脚本写的 all.json，按耗时分配")
    ap.add_argument("--only", nargs="*", help="只跑这些套件路径")
    a = ap.parse_args()
    out, head = Path(a.out), sh("git", "rev-parse", "HEAD")
    allowed = [re.compile(l) for l in (ROOT / "tools/expected_errors.txt").read_text().splitlines()
               if l.strip() and not l.strip().startswith("#")]
    work = queue.Queue()
    for i, suites in enumerate(split(a.shards, a.stats, a.only)):
        if suites:
            work.put(("t%02d" % i, suites))
    if not a.only:
        work.put(("checks", None))
    bad, all_stats, lock = [], {"checks": 0, "suites": [], "failures": [], "gaps": []}, threading.Lock()

    def worker(n):
        tree = prepare(out, "w%d" % n, head)
        while True:
            try:
                name, suites = work.get_nowait()
            except queue.Empty:
                return
            home = out / name
            shutil.rmtree(home, ignore_errors=True)
            home.mkdir(parents=True)
            env = dict(os.environ, HOME=str(home), TMPDIR=str(home), GODOT=GODOT, PACKSDC_DEEP="0",
                       PACKSDC_TEST_STATS=str(home / "stats.json"))
            if suites is None:
                r = subprocess.run(["bash", "-c", CHECKS], cwd=tree, env=env, capture_output=True, text=True)
                with lock:
                    print(r.stdout[-1500:], flush=True)
                    bad.extend(l for l in r.stdout.splitlines() if re.search(r"退出码 [1-9]", l))
                continue
            subprocess.run(["bash", "-c", RUN, name, *suites], cwd=tree, env=env, stderr=subprocess.DEVNULL)
            log = (home / "tests.log").read_text(errors="replace").splitlines()
            errs = [l for l in log if "SCRIPT ERROR" in l
                    or (re.match(r"(USER )?ERROR:", l) and not any(r.search(l) for r in allowed))]
            code = (home / "code").read_text().strip()
            stats = json.loads((home / "stats.json").read_text()) if (home / "stats.json").exists() else None
            with lock:
                if stats is None:
                    errs.append("没有跑到结束摘要（退出码 %s），这份套件：%s" % (code, " ".join(suites)))
                else:
                    all_stats["checks"] += stats["checks"]
                    for k in ("suites", "failures", "gaps"):
                        all_stats[k] += stats[k]
                print("%s 退出码 %s  套件 %d  耗时 %ds  失败 %d  错误 %d" % (name, code, len(suites),
                      stats["elapsed_ms"] // 1000 if stats else -1, len(stats["failures"]) if stats else -1, len(errs)), flush=True)
                for l in errs[:10]:
                    print("   ", l[:300], flush=True)
                bad.extend(errs)

    pool = [threading.Thread(target=worker, args=(n,)) for n in range(a.jobs)]
    for t in pool:
        t.start()
    for t in pool:
        t.join()
    (out / "all.json").write_text(json.dumps(all_stats, ensure_ascii=False))
    print("合计 %d 个套件，%d 项断言，失败 %d，未覆盖 %d，错误 %d" % (len(all_stats["suites"]), all_stats["checks"],
          len(all_stats["failures"]), len(all_stats["gaps"]), len(bad)))
    for f in all_stats["failures"] + all_stats["gaps"]:
        print("  ✗", f[:400])
    sys.exit(1 if bad or all_stats["failures"] else 0)


if __name__ == "__main__":
    main()
