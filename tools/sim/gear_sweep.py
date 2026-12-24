#!/usr/bin/env python3
"""SWEEP-01 新装备强弱普查：一条命令重跑，出一张大表。

    python3 tools/sim/gear_sweep.py --since 2026-12-20 --raw /tmp/sweep --out docs/reports/testing/<日期>-gear-sweep.md
    python3 tools/sim/gear_sweep.py --raw /tmp/sweep --only thunder_maul,wax_shield      # 改过数的几件重量一遍，别的用旧读数
    python3 tools/sim/gear_sweep.py --raw /tmp/sweep --report-only

量法见 gear_sweep.gd。这里做三件事：挑出 --since 以后加的装备和同档的老装备；分几个进程跑；折算、排队、写表。

折算：净赚 ÷ 占用。占用 = （占格 ÷ 对照的占格中位数 + 重量 ÷ 对照的重量中位数）÷ 2，和对照一样大一样重就是 1。
对照 = 同一类、同一稀有度的老装备，每套构筑各取中位数（在那套里不起作用的不算）。那一套里起作用的老装备不到三件，就连同那一档的新装备一起取。

太强 = 折算后十套以上比对照强、平均强过两成五，而且不折算也比对照强（小东西每格都划算，光看折算会冤枉）。
太弱 = 折算、不折算都没有一套比对照强，而且低过半成以上（自己就是中位数的那件，每套都不会比自己强）。
"""
import argparse, glob, json, os, statistics, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILDS = ["快刀", "流血", "下毒", "剑盾", "重锤", "大斧", "长枪", "弓", "弩", "法杖", "铁桶", "护符"]
KINDS = {"weapon": "武器", "shield": "盾", "armor": "甲", "ammo": "弹药", "flask": "瓶罐", "trinket": "饰物"}
RARITY = ["白", "绿", "蓝", "紫", "金", "红"]
PEERS = 8          # 每一档最多量几件老装备（按 id 均匀取）
BOWS = ("弓", "弩")   # 弹药只在这两套里有用


def load():
    out = {}
    for p in glob.glob(os.path.join(ROOT, "data/authoring/items/**/*.json"), recursive=True):
        out[os.path.basename(p)[:-5]] = json.load(open(p, encoding="utf-8"))
    return out


def kind_of(d):
    tags = d.get("tags", [])
    if d.get("is_bag") or "run_only" in tags or "commission" in tags:
        return None
    for k in ("weapon", "shield", "armor", "ammo"):
        if k in tags:
            return k
    if "remedy" in tags:
        return "flask"
    if "trinket" in tags:
        return "flask" if '"type": "uses"' in json.dumps(d.get("combat", {})) else "trinket"
    return None


def in_battle(id_, d, code):
    """打起来有没有用：有战斗、相邻、光环字段，或者效果写在战斗代码里（独特装备）"""
    return any(d.get(k) for k in ("combat", "adjacency", "weapon_auras", "placement_bonuses")) or '"%s"' % id_ in code


def added_since(date):
    base = subprocess.check_output(["git", "rev-list", "-1", "--before=%s 00:00" % date, "HEAD"], cwd=ROOT, text=True).strip()
    names = subprocess.check_output(["git", "diff", "--name-only", "--diff-filter=A", base, "HEAD", "--", "data/authoring/items"], cwd=ROOT, text=True)
    return {os.path.basename(p)[:-5] for p in names.split()}


def pick(items, new):
    code = "".join(open(p, encoding="utf-8").read() for p in glob.glob(os.path.join(ROOT, "core/battle/**/*.gd"), recursive=True))
    fresh, idle, peers = [], [], {}
    for i in sorted(items):
        k = kind_of(items[i])
        if k is None:
            continue
        if i in new:
            (fresh if in_battle(i, items[i], code) else idle).append(i)
        elif in_battle(i, items[i], code):
            peers.setdefault((k, items[i].get("rarity", 0)), []).append(i)
    wanted = {(kind_of(items[i]), items[i].get("rarity", 0)) for i in fresh}
    old = []
    for key in sorted(wanted):
        row = peers.get(key, [])
        old += row if len(row) <= PEERS else [row[n * len(row) // PEERS] for n in range(PEERS)]
    return fresh, old, idle


def measure(raw, ids, jobs, inside=None):
    os.makedirs(raw, exist_ok=True)

    def one(n):
        home = tempfile.mkdtemp(prefix="sweep")
        env = dict(os.environ, HOME=home, TMPDIR=home)
        got = subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--path", ROOT, "--script", "res://tools/sim/gear_sweep.gd", "--",
                              "--shard=%d/%d" % (n, len(BUILDS)), "--items=" + ",".join(ids)] + (["--inside=" + inside] if inside else []), env=env, capture_output=True, text=True)
        text = got.stdout + got.stderr
        if "SCRIPT ERROR" in text or got.returncode:
            raise SystemExit("第 %d 套没跑完：\n%s" % (n, text[-3000:]))
        path = os.path.join(raw, "%02d.tsv" % n)
        keep = {}
        for line in (open(path, encoding="utf-8").read() if os.path.exists(path) else "").splitlines() + text.splitlines():
            c = line.split("\t")
            if c[0] in ("ITEM", "ROW", "BASE"):
                keep[(c[0], c[1])] = line
        with open(path, "w", encoding="utf-8") as f:
            f.write("\n".join(keep.values()) + "\n")
        print("量完：%s" % BUILDS[n], flush=True)

    with ThreadPoolExecutor(jobs) as ex:
        list(ex.map(one, range(len(BUILDS))))


def read(raw):
    size, got = {}, {}
    for path in sorted(glob.glob(os.path.join(raw, "*.tsv"))):
        for line in open(path, encoding="utf-8"):
            c = line.rstrip("\n").split("\t")
            if c[0] == "ITEM":
                size[c[1]] = (int(c[2]), int(c[3]))
            elif c[0] == "ROW":
                got.setdefault(c[1], {})[c[2]] = None if c[3] == "nofit" else [float(x) for x in c[3:7]]
    return size, got


def judge(items, new, size, got):
    """每件一行：折算后哪几套比对照强、平均是对照的几倍"""
    groups = {}
    for i in got:
        groups.setdefault((kind_of(items[i]), items[i].get("rarity", 0)), []).append(i)
    rows = {}
    for key, ids in groups.items():
        old = [i for i in ids if i not in new]
        ref = old if len(old) >= 3 else ids
        cells = statistics.median(size[i][0] for i in ref)
        heavy = statistics.median(size[i][1] for i in ref)

        def net(i, b):
            return (got[i].get(b) or [0.0])[0]

        def worth(i, b):
            cost = (size[i][0] / cells + size[i][1] / heavy) / 2
            return net(i, b) / cost if net(i, b) > 0 else net(i, b)

        def middle(f, b):
            for of in (old, ids):
                live = [f(i, b) for i in of if abs(net(i, b)) > 1.0]
                if len(live) >= 3:
                    break
            return statistics.median(live) if live else 0.0

        builds = [b for b in BUILDS if key[0] != "ammo" or b in BOWS]
        base = {b: middle(worth, b) for b in builds}
        plain = {b: middle(net, b) for b in builds}
        total = sum(max(0.0, v) for v in base.values()) / len(builds)
        flat = sum(max(0.0, v) for v in plain.values()) / len(builds)
        for i in ids:
            w = {b: worth(i, b) for b in builds}
            fit = [got[i][b] for b in builds if got[i].get(b) is not None]
            rows[i] = {
                "key": key, "new": i in new, "alone": len(old) < 3, "builds": len(builds),
                "raw": (sum(net(i, b) for b in builds) / len(builds)) / flat if flat > 0 else 0.0,
                "big": [b for b in builds if net(i, b) > plain[b] and net(i, b) > 1.0],
                "strong": [b for b in builds if w[b] > base[b] and w[b] > 1.0],
                "ratio": (sum(w.values()) / len(builds)) / total if total > 0 else 0.0,
                "net": sum(r[0] for r in fit) / len(fit) if fit else 0.0,
                "wins": [sum(r[n] for r in fit) / len(fit) if fit else 0.0 for n in (1, 2, 3)],
                "size": size[i], "worth": w, "base": base,
            }
    return rows


def verdict(r):
    if r["builds"] < len(BUILDS):
        return "弹药只看两套"
    if not r["strong"] and not r["big"] and max(r["ratio"], r["raw"]) < 0.95:
        return "**太弱**"
    if len(r["strong"]) >= 10 and r["ratio"] > 1.25 and r["raw"] > 1.0:
        return "**太强**"
    return ""


def table(items, rows):
    out = []
    for key in sorted({r["key"] for r in rows.values()}, key=lambda k: (list(KINDS).index(k[0]), k[1])):
        ids = [i for i in rows if rows[i]["key"] == key]
        if not any(rows[i]["new"] for i in ids):
            continue
        note = "，老装备不到三件，对照连新装备一起取" if rows[ids[0]]["alone"] else ""
        out += ["### %s · %s（对照：老装备 %d 件%s）" % (KINDS[key[0]], RARITY[key[1]], sum(not rows[i]["new"] for i in ids), note), "",
                "| 装备 | 占格 | 重 | 30 秒净赚 | 胜率差 普通 / 精英 / 首领 | 是对照的（不折算） | 折算后是对照的 | 折算后比对照强的 | 判断 |", "|---|---|---|---|---|---|---|---|---|"]
        for i in sorted(ids, key=lambda i: (not rows[i]["new"], -rows[i]["ratio"])):
            r = rows[i]
            out.append("| %s%s `%s` | %d | %d | %+.0f | %+.0f / %+.0f / %+.0f | %.2f 倍 | %.2f 倍 | %d / %d 套 | %s |" % (
                "" if r["new"] else "（老）", items[i]["display_name"], i, *r["size"], r["net"], *r["wins"], r["raw"], r["ratio"], len(r["strong"]), r["builds"], verdict(r) if r["new"] else ""))
        out.append("")
    return "\n".join(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--since", default="2026-12-20", help="这一天以后加的算新装备")
    ap.add_argument("--raw", required=True, help="读数放哪个目录，重跑时接着用")
    ap.add_argument("--out", help="表写到哪；不给就打出来")
    ap.add_argument("--only", help="只重量这几件（逗号分开）")
    ap.add_argument("--inside", help="每套都多带这件一格的东西，量回字盾这种给邻格加成的用；读数另放一个目录")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--report-only", action="store_true")
    a = ap.parse_args()
    items = load()
    new = added_since(a.since)
    fresh, old, idle = pick(items, new)
    ids = a.only.split(",") if a.only else fresh + old
    if not a.report_only:
        print("量 %d 件（新 %d、对照 %d），%d 套" % (len(ids), len(fresh), len(old), len(BUILDS)), flush=True)
        measure(a.raw, ids, a.jobs, a.inside)
    size, got = read(a.raw)
    text = table(items, judge(items, new, size, got))
    if idle:
        text += "\n### 打起来不起作用的，不量\n\n" + "、".join("%s `%s`" % (items[i]["display_name"], i) for i in idle) + "\n"
    if a.out:
        open(a.out, "w", encoding="utf-8").write(text)
    else:
        print(text)


if __name__ == "__main__":
    main()
