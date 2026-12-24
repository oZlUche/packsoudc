#!/usr/bin/env python3
"""BAG-EVEN-01 背包普查：分几份一起跑 bag_even.gd，汇总成表。

    python3 tools/sim/bag_even.py run 输出文件夹 包,包,… [--jobs 4] [-- 其余参数原样交给 bag_even.gd]
    python3 tools/sim/bag_even.py table 改前 [改后]

表里的数是胜率百分点：对手生命倍数的对数每 0.1 约 4 个点。放不进东西的算 0。
"""
import glob
import json
import math
import os
import subprocess
import sys
import tempfile

BUILDS = ["快刀", "流血", "下毒", "剑盾", "重锤", "大斧", "长枪", "弓", "弩", "法杖", "铁桶", "护符"]
RARE = ["白", "绿", "蓝", "紫", "金"]


def run(out, bags, jobs, more):
    os.makedirs(out, exist_ok=True)
    kids = []
    for i in range(jobs):
        env = dict(os.environ, HOME=tempfile.mkdtemp())
        f = open(os.path.join(out, f"{i}.txt"), "w")
        kids.append(subprocess.Popen(["godot", "--headless", "--path", ".", "--script", "res://tools/sim/bag_even.gd", "--",
                                      f"--shard={i}/{jobs}", f"--bags={bags}", *more], stdout=f, stderr=subprocess.STDOUT, env=env))
    for k in kids:
        k.wait()


def read(folder):
    got = {}
    for name in sorted(glob.glob(os.path.join(folder, "*.txt"))):
        for line in open(name, errors="ignore"):
            c = line.rstrip("\n").split("\t")
            if c[0] == "ROW":
                v = float(c[3])
                got.setdefault(c[1], {})[c[2]] = 0.0 if math.isnan(v) else max(0.0, v * 40)
    return got


def defs():
    out = {}
    for f in glob.glob("data/authoring/items/**/*.json", recursive=True):
        d = json.load(open(f))
        if d.get("is_bag"):
            out[d["id"]] = d
    return out


def table(before, after):
    info = defs()
    print("| 包 | 档 | " + " | ".join(BUILDS) + " | 平均 | 用得上 |\n|---" * 1 + "|---" * (len(BUILDS) + 3) + "|")
    for bag in sorted(before, key=lambda b: (info[b].get("rarity", 0), b)):
        for label, got in (("", before), ("改后 ", after)):
            row = got.get(bag)
            if not row:
                continue
            v = [row.get(b) for b in BUILDS]
            have = [x for x in v if x is not None]
            print(f"| {label}{info[bag]['display_name']} | {RARE[info[bag].get('rarity', 0)]} | " + " | ".join("" if x is None else f"{x:.1f}" for x in v)
                  + f" | {sum(have) / len(have):.1f} | {sum(x >= 1.5 for x in have)} |")


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["run"]:
        more = a[a.index("--") + 1:] if "--" in a else []
        jobs = int(a[a.index("--jobs") + 1]) if "--jobs" in a else 4
        run(a[1], a[2], jobs, more)
    elif a[:1] == ["table"]:
        table(read(a[1]), read(a[2]) if len(a) > 2 else {})
    else:
        print(__doc__)
