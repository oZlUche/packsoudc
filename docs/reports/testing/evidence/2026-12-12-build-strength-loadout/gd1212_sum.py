#!/usr/bin/env python3
"""汇总 gd1212 的日志。用法：python3 gd1212_sum.py levels.log kits.log"""
import sys
from collections import defaultdict
from statistics import mean, median

KIND = {"normal": "普通", "elite": "精英", "boss": "首领"}
DIFF = {"normal": "A0", "ascension_8": "A8"}


def levels(path):
    cell = defaultdict(lambda: [0, 0, [], []])
    sets = []
    for line in open(path, encoding="utf-8"):
        if line.startswith("P1212 LSET|"):
            sets.append(line.strip())
        if not line.startswith("P1212 L|"):
            continue
        p = line.strip().split("|")
        name, cap, tier, k, d, kind, i, wl, dur, hp = p[1:11]
        c = cell[(name, int(cap), int(tier), d, kind)]
        c[1] += 1
        c[2].append(float(dur))
        if wl == "W":
            c[0] += 1
            c[3].append(float(hp))
    print("## 测试一\n")
    for name in ["sun_eternal", "brute"]:
        for tier in [-1, 0]:
            print(f"\n### {name} {'空包' if tier < 0 else '普通装'}\n")
            print("| 等级 | " + " | ".join(f"{DIFF[d]} {KIND[k]}" for d in DIFF for k in KIND) + " | 合计 | 用时 |")
            print("|---" * 9 + "|")
            for cap in [1, 6, 12, 18, 30]:
                row = []
                tw = tn = 0
                durs = []
                for d in DIFF:
                    for k in KIND:
                        c = cell.get((name, cap, tier, d, k))
                        if not c:
                            row.append("-")
                            continue
                        row.append(f"{100 * c[0] / c[1]:.0f}%")
                        tw += c[0]; tn += c[1]; durs += c[2]
                if tn:
                    print(f"| {cap} | " + " | ".join(row) + f" | {100 * tw / tn:.0f}% | {mean(durs):.1f} 秒 |")
    print("\n### 每格拿到的牌（种子 0）\n")
    for s in sets:
        p = s.split("|")
        if p[4] == "0":
            print("- " + "|".join(p[1:]))


def fmt(p):
    w, n, hp, dur = int(p[0]), int(p[1]), float(p[2]), float(p[3])
    return w, n, hp, dur


def kits(path):
    casual = defaultdict(list)
    careful = {}
    moves = defaultdict(list)
    shuffles = defaultdict(list)
    strip = defaultdict(list)
    adj = defaultdict(list)
    decks = {}
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        p = line.split("|")
        if line.startswith("P1212 KSET|"):
            decks[(p[1], p[2])] = "|".join(p[3:])
        elif line.startswith("P1212 CASUAL|"):
            a = fmt([p[4][2:]] + p[5:8])
            b = fmt([p[8][2:]] + p[9:12])
            casual[(p[1], p[2])].append((a, b, p[12]))
        elif line.startswith("P1212 CAREFUL|"):
            a = fmt([p[3][2:]] + p[4:7])
            b = fmt([p[7][2:]] + p[8:11])
            careful[(p[1], p[2])] = (a, b, p[11])
        elif line.startswith("P1212 MOVE|"):
            moves[(p[1], p[2])].append((p[3], fmt(p[5:9])))
        elif line.startswith("P1212 SHUFFLE|"):
            shuffles[(p[1], p[2])].append(fmt(p[4:8]))
        elif line.startswith("P1212 ADJ|"):
            adj[(p[1], p[2])].append((p[3], p[4:]))
        elif line.startswith("P1212 STRIP|"):
            strip[(p[1], p[2], p[3])].append(p[4:])
    print("\n## 测试二：随手 vs 精心（首领，种子组 B）\n")
    print("| 套牌 | 等级 | 随手 平均 | 随手 最差 / 中位 / 最好 | 精心 | 精心 − 随手平均 | 精心赢时剩余生命 | 随手赢时剩余生命 |")
    print("|---|---|---|---|---|---|---|---|")
    for key in casual:
        bs = [c[1] for c in casual[key]]
        rates = sorted(100 * b[0] / b[1] for b in bs)
        avg = mean(rates)
        cf = careful.get(key)
        cr = 100 * cf[1][0] / cf[1][1] if cf else float("nan")
        chp = cf[1][2] if cf else 0
        hps = [b[2] for b in bs if b[0] > 0]
        print(f"| {key[0]} | {key[1]} | {avg:.0f}% | {rates[0]:.0f}% / {median(rates):.0f}% / {rates[-1]:.0f}% | {cr:.0f}% | {cr - avg:+.0f} | {100 * chp:.0f}% | {100 * mean(hps) if hps else 0:.0f}% |")
    print("\n精心配装：")
    for key, cf in careful.items():
        print(f"- {key[0]} {key[1]} 级：{cf[2]}")
    print("\n## 测试三：只挪一件（首领，种子组 B）\n")
    print("| 套牌 | 等级 | 精心原位 | 挪一件：次数 | 胜率变了的次数 | 最差 / 最好 | 剩余生命变了的次数 | 全部重摆：最差 / 最好 |")
    print("|---|---|---|---|---|---|---|---|")
    for key in moves:
        cf = careful[key][1]
        base = 100 * cf[0] / cf[1]
        ms = [m[1] for m in moves[key]]
        rates = [100 * m[0] / m[1] for m in ms]
        changed = sum(1 for m in ms if m[0] != cf[0])
        hpch = sum(1 for m in ms if abs(m[2] - cf[2]) > 0.0005 or abs(m[3] - cf[3]) > 0.005)
        sh = [100 * s[0] / s[1] for s in shuffles.get(key, [])]
        shs = f"{min(sh):.0f}% / {max(sh):.0f}%" if sh else "-"
        print(f"| {key[0]} | {key[1]} | {base:.0f}% | {len(ms)} | {changed} | {min(rates):.0f}% / {max(rates):.0f}% | {hpch} | {shs} |")
    print("\n### 测试三补充：加一件带增益格的配件，挨着武器 vs 不挨（30 级，首领胜率 · 赢时剩余生命）\n")
    items = sorted({a[0] for v in adj.values() for a in v})
    print("| 配件 | " + " | ".join(k[0] for k in adj) + " |")
    print("|---" * (len(adj) + 1) + "|")
    def cellf(rest):
        if "放不下" in "|".join(rest):
            return "放不下"
        near = rest[0].replace("挨着 ", "").split("|") + rest[1:4]
        far = rest[4].replace("不挨 ", "").split("|") + rest[5:8]
        nw, nn, nh = int(near[0]), int(near[1]), float(near[2])
        fw, fn, fh = int(far[0]), int(far[1]), float(far[2])
        if nw == fw and abs(nh - fh) < 0.0005:
            return "无差别"
        return f"{100*nw/nn:.0f}% · {100*nh:.0f}% / {100*fw/fn:.0f}% · {100*fh:.0f}%"
    for it in items:
        row = []
        for k in adj:
            m = [a for a in adj[k] if a[0] == it]
            row.append(cellf(m[0][1]) if m else "-")
        print(f"| {it} | " + " | ".join(row) + " |")
    print("\n## 测试四：逐件拆战具换货\n")
    for key in sorted(strip):
        print(f"\n### {key[0]} {key[1]} 级 · {key[2]}\n")
        print("| 拆到第几件 | 留下的战具 | 货 | 带回价值 | 负重 | 首领胜率 | 路线（活着 / 胜场） |")
        print("|---|---|---|---|---|---|---|")
        for r in strip[key]:
            stage, kept, goods, value, wt = r[0], r[1], r[2], r[3], r[4]
            boss = r[5:9]
            route = r[9]
            bw, bn = int(boss[0].replace("首领 ", "")), int(boss[1])
            print(f"| {stage} | {kept or '（无）'} | {goods} | {value} | {wt} | {100 * bw / bn:.0f}% | {route.replace('路线 ', '').replace('normal', 'A0').replace('ascension_8', 'A8')} |")
    print("\n## 牌组\n")
    for k, v in decks.items():
        print(f"- {k[0]} {k[1]}：{v}")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        levels(sys.argv[1])
    if len(sys.argv) > 2:
        kits(sys.argv[2])
