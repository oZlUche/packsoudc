#!/usr/bin/env python3
"""BOSS-TUNE-01：把 boss_sim.gd 的输出整理成 Markdown 表。

  python3 tools/sim/boss_table.py <jsonl…>

第一张表一名首领一行：三种量法的十二套平均胜率、照敌情改过以后各有几套赢七成以上 / 不到四成、超时判输占多少。
第二张表是照敌情改过以后，每套行装打每名首领的胜率。
"""
import json
import sys

NAMES = {
    "core_guardian": "核心守卫", "grand_magus": "大魔导师", "archivist": "编目的人", "great_clock": "大钟", "pendulum_foreman": "逆摆监工", "missing_hour": "少掉的一小时",
    "thunder_sovereign": "雷殿之主", "storm_matriarch": "雷羽母鹫", "echo_herald": "喊山的人", "mycelium_mother": "菌床母体",
    "counterweight_colossus": "秤砣巨像", "lamp_foreman": "提灯的监工", "white_elk": "白角鹿王", "frost_crown": "霜冠", "ice_reflection": "冰下的人", "elder_tree": "合抱老树",
    "hive_bear": "驮蜂巢的熊", "ring_counter": "数年轮的樵夫", "anchor_warden": "司锚人", "tide_lady": "涨潮夫人", "drowned_choir": "船底的合唱",
}
MAPS = {
    "free_mode": ("魔法废墟", 65, 80), "clockwork_hourglass": ("机关沙漏", 50, 65), "thunder_ridge": ("雷鸣山径", 50, 65),
    "sunken_mine": ("沉根矿井", 50, 65), "frozen_ford": ("冰封渡口", 45, 60), "tangled_wood": ("缠根林海", 45, 60),
    "stranded_hulk": ("搁浅船骸", 45, 60),
}


def rate(row):
    return 100.0 * row["wins"] / row["n"]


def main():
    rows = [json.loads(line) for path in sys.argv[1:] for line in open(path, encoding="utf8")]
    rows = [r for r in rows if "error" not in r]
    bosses = [b for b in NAMES if any(r["boss"] == b for r in rows)] + sorted({r["boss"] for r in rows} - set(NAMES))
    print("| 图 | 首领 | 不带机关 | 带机关 | 改过一次 | 目标 | 赢七成以上 | 不到四成 | 超时判输 |")
    print("|---|---|---:|---:|---:|---|---:|---:|---:|")
    for b in bosses:
        mine = [r for r in rows if r["boss"] == b]
        name, low, high = MAPS.get(mine[0]["map"], (mine[0]["map"], 0, 100))
        means = []
        for way in range(3):
            got = [rate(r) for r in mine if r["way"] == way]
            means.append("%.0f%%" % (sum(got) / len(got)) if got else "—")
        last = [r for r in mine if r["way"] == max(r["way"] for r in mine)]
        late = 100.0 * sum(r["late"] for r in last) / sum(r["n"] for r in last)
        print("| %s | %s | %s | %d%%～%d%% | %d 套 | %d 套 | %.1f%% |" % (
            name, NAMES.get(b, b), " | ".join(means), low, high,
            sum(rate(r) >= 70 for r in last), sum(rate(r) < 40 for r in last), late))
    print()
    print("| 行装 | %s |" % " | ".join(NAMES.get(b, b) for b in bosses))
    print("|---|%s" % ("---:|" * len(bosses)))
    for kit in sorted({r["kit"] for r in rows}):
        cells = []
        name = ""
        for b in bosses:
            got = [r for r in rows if r["boss"] == b and r["kit"] == kit]
            if not got:
                cells.append("—")
                continue
            row = max(got, key=lambda r: r["way"])
            name = row["name"]
            cells.append("%.0f%%" % rate(row))
        print("| %s | %s |" % (name, " | ".join(cells)))


main()
