#!/usr/bin/env python3
"""ROLE-EVEN-01 角色升级牌强弱普查：分几份一起跑 role_sweep.gd（战斗）和 role_haul.gd（走图），汇总成表。

  量：  python3 tools/sim/role_sweep.py run 输出目录 [--jobs 4] [--roles a,b] [--cards a,b] [--decks 1] [--random 24] [--trips 24]
  看：  python3 tools/sim/role_sweep.py table 改前目录 [改后目录] > 表.md

胜率怎么来：脚本量的是「打得过生命放大到几倍的对手」（取对数）。把全部一百二十三种敌人各打一遍，同一档强度里这个数的
标准差大约是 1，所以赢面在一半上下时，对数每多 0.1，胜率多 4 个百分点。整个人的胜率按同一条正态曲线折。
"""
import argparse, collections, json, math, os, statistics as st, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
POINTS = 100 / math.sqrt(2 * math.pi)


def run(a):
    os.makedirs(a.out, exist_ok=True)
    jobs = []
    for i in range(a.jobs):
        home = os.path.join(a.out, f"home{i}")
        os.makedirs(home, exist_ok=True)
        env = dict(os.environ, HOME=home, TMPDIR=home)
        base = [os.environ.get("GODOT", "godot"), "--headless", "--path", ROOT, "--script"]
        fight = base + ["res://tools/sim/role_sweep.gd", "--", f"--shard={i}/{a.jobs}", f"--decks={a.decks}", f"--random={a.random}",
                        f"--roles={a.roles}", f"--cards={a.cards}"]
        walk = base + ["res://tools/sim/role_haul.gd", "--", f"{i}/{a.jobs}", str(a.trips), str(a.random), a.roles]
        log = os.path.join(a.out, f"%s.{i}.txt")
        steps = ([] if a.no_fight else [(fight, log % "fight")]) + ([(walk, log % "haul")] if a.trips else [])
        jobs.append((env, steps))
    for k in range(max(len(s) for _, s in jobs)):
        ps = [subprocess.Popen(s[k][0], env=e, stdin=subprocess.DEVNULL, stdout=open(s[k][1], "w"), stderr=subprocess.STDOUT) for e, s in jobs]
        for p in ps:
            p.wait()


def rows(folder, kind):
    for f in sorted(os.listdir(folder)):
        if f.endswith(".txt"):
            for line in open(os.path.join(folder, f), encoding="utf-8"):
                c = line.rstrip("\n").split("\t")
                if c[0] == kind:
                    yield c


def cards():
    return json.load(open(os.path.join(ROOT, "data/authoring/base_rules/level.json"), encoding="utf-8"))["cards"]


def name(cid):
    p = os.path.join(ROOT, "data/authoring/run_buffs", cid + ".json")
    return json.load(open(p, encoding="utf-8"))["display_name"] if os.path.exists(p) else cid


def who(role):
    return json.load(open(os.path.join(ROOT, "data/authoring/characters", role + ".json"), encoding="utf-8"))["display_name"]


def mid(v):
    """加过场的格子取中间那个：两边都打不死时（疗伤多的装备）偶尔一格会蹦得很远"""
    return st.median(v) if len(v) > 3 else st.mean(v)


def fights(folder):
    """角色 → 牌 → 装备 → [各等级、各底牌的差（百分点）]；普通牌取同一格的中间那张"""
    out = collections.defaultdict(lambda: collections.defaultdict(lambda: collections.defaultdict(list)))
    cell = collections.defaultdict(list)
    for _, role, build, lv, d, cid, x in rows(folder, "ROW"):
        x = float(x) * POINTS
        if "_" + role + "_" in cid:
            out[role][cid][build].append(x)
        else:
            cell[role, build, lv, d].append(x)
    for (role, build, _, _), v in cell.items():
        out[role][""][build].append(st.median(v))
    return out


def table(a):
    deck = cards()
    sets = [fights(f) for f in a.folders]
    for role in sets[0]:
        print(f"\n### {who(role)}\n")
        names = list(sets[0][role][""])
        head = [f"{b}{t}" for b in names for t in (["前", "后"] if len(sets) > 1 else [""])]
        print("| 牌 | 质变 | " + " | ".join(head) + " |\n|---|---|" + "---:|" * len(head))
        for cid in [""] + [c for c in sets[0][role] if c]:
            vals = []
            for b in names:
                for s in sets:
                    v = s[role][cid][b] if cid in s[role] else []
                    vals.append(f"{mid(v):+.1f}" if v else "没改" if s is not sets[0] else "—")
            print(f"| {name(cid) if cid else '（普通牌，中间那张）'} | {'是' if cid and deck[cid].get('qual') else ''} | " + " | ".join(vals) + " |")
    walk = [h for h in map(hauls, a.folders) if h] or [{}]
    print("\n### 走一趟带出多少\n\n| 角色 | 牌 | " + " | ".join(["价值", "误差", "经验"] * len(walk)) + " |\n|---|---|" + "---:|" * (3 * len(walk)))
    for role, cid in walk[0]:
        cols = [("%+.1f%% | ±%.1f | %+.1f" % w[role, cid]) if (role, cid) in w else "没改 | | " for w in walk]
        print(f"| {who(role)} | {name(cid)} | " + " | ".join(cols) + " |")
    print("\n### 整个人\n\n| 角色 | " + " | ".join(["胜率", "带出价值"] * len(sets)) + " |\n|---|" + "---:|" * (2 * len(sets)))
    whole = [people(f) for f in a.folders]
    for role in whole[0]:
        cells = [f"{w[role][0]:.0f}% | " + (f"{w[role][1]:.0f}" if w[role][1] else "没量") if role in w else "没改 | " for w in whole]
        print(f"| {who(role)} | " + " | ".join(cells) + " |")


def hauls(folder):
    """(角色, 牌) → 比不拿这张牌多带出百分之几、这个数的误差、多得的经验；同一组种子一对一减"""
    got = collections.defaultdict(dict)
    for _, role, i, cid, value, xp, _steps in rows(folder, "HAUL"):
        got[role, cid][i] = (float(value), float(xp))
    out = {}
    for (role, cid), mine in got.items():
        if cid == "" or cid[0] == "-":
            continue
        base = got.get((role, "-" + cid)) or got[role, ""]
        both = [i for i in mine if i in base]
        mean = st.mean(base[i][0] for i in both)
        diff = [100 * (mine[i][0] - base[i][0]) / mean for i in both]
        out[role, cid] = (st.mean(diff), st.stdev(diff) / math.sqrt(len(diff)) if len(diff) > 1 else 0, st.mean(mine[i][1] - base[i][1] for i in both))
    return dict(sorted(out.items()))


def people(folder):
    mine, gear, haul = (collections.defaultdict(dict) for _ in range(3))
    for c in rows(folder, "DECK"):
        mine[c[1]][c[3]] = float(c[4])
    for c in rows(folder, "GEAR"):
        gear[c[1]][c[3]] = float(c[4])
    for c in rows(folder, "WHOLE"):
        haul[c[1]][c[2]] = float(c[3])
    ahead = {r: [mine[r][n] - gear[r][n] for n in mine[r] if n in gear[r]] for r in mine}
    zero = st.mean(st.mean(v) for v in ahead.values()) if ahead else 0
    cdf = lambda x: 50 * (1 + math.erf(x / math.sqrt(2)))
    return {r: (st.mean(cdf(x - zero) for x in v), st.mean(haul[r].values()) if haul[r] else 0) for r, v in ahead.items()}


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="what", required=True)
    r = sub.add_parser("run")
    r.add_argument("out")
    for k, v in (("jobs", 4), ("decks", 1), ("random", 24), ("trips", 24)):
        r.add_argument("--" + k, type=int, default=v)
    r.add_argument("--roles", default="")
    r.add_argument("--cards", default="")
    r.add_argument("--no-fight", action="store_true")
    t = sub.add_parser("table")
    t.add_argument("folders", nargs="+")
    a = ap.parse_args()
    run(a) if a.what == "run" else table(a)
