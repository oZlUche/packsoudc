"""PURSE-01：头二十趟的钱和料 —— 三种人，回来买得起什么、哪种料卡住、哪趟空手。
先跑 commission_sim.gd 攒一批单趟的收获，再：
    （先用 purse_prices.gd 导出一份价钱）
    python3 tools/sim/purse_sim.py <每种人几遍> <输出 json> <价钱 json> <模拟 jsonl> [更多 jsonl…]

一趟的收获从模拟里抽一局。撤离成功 = 整包带回；失败 = 只有托付区里的一件（最值钱三件里随机），没有见识。
回来以后：材料留着，最贵的一件装备留着自己用，别的在集市卖掉；然后买科技（金币便宜的先），一趟最多两级；见识够了点最便宜的机制科技（缺的料升一级集市就能买时，先点集市）；
一样科技都没买成，就打一件没打过的；还是什么都买不起，把用不到的材料也卖了再看一遍。缺的料，集市这一级的固定摊上有货就按原价补，能炼的就炼；散货摊碰运气，不算。没算局外的声望礼和委托报酬，所以略偏穷。
"""
import glob, json, os, random, statistics, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "authoring")
PEOPLE = {"输多赢少": 0.3, "一半一半": 0.5, "多半能赢": 0.75}
TRIPS = 20


def read(kind):
    out = {}
    for f in sorted(glob.glob(os.path.join(ROOT, kind, "*.json"))):
        d = json.load(open(f))
        out[d.get("id") or os.path.basename(f)[:-5]] = d
    return out


ITEMS, TECHS, RECIPES = read("items"), read("techs"), read("smith_recipes")
PRICES = json.load(open(sys.argv[3]))
ANY_PART = {"molten_scale", "permafrost_marrow", "thunder_plume", "bonesplit_claw", "bone_dice"}
PARTS = {i for i, d in ITEMS.items() if d.get("rarity") == 3 and {"material", "beast_part"} <= set(d.get("tags", [])) and "no_random_source" not in d["tags"]}
SMELT = {r["output"]: r for r in RECIPES.values() if r.get("group") == "smelt"}


def fits(slot, iid):
    d = ITEMS.get(iid, {})
    return "material" in d.get("tags", []) and d.get("material") == slot["material"] and d.get("rarity", 0) >= slot.get("min", 0)


class Camp:
    def __init__(self):
        self.funds, self.insight, self.box, self.lv, self.made = 0, 0, {}, {}, set()
        self.stuck, self.worst = {}, {}

    def opened(self, t):
        ok = lambda need, n: any(self.lv.get(x, 0) >= n for x in need.split("|"))
        return all(ok(r, 1) for r in t.get("requires", [])) and all(ok(k, n) for k, n in t.get("needs", {}).items())

    def next_tiers(self, key):
        """现在能买的下一级：[(价, 科技, 要的料)]"""
        out = []
        for tid, t in TECHS.items():
            n = self.lv.get(tid, 0)
            if n < len(t["tiers"]) and self.opened(t) and key in t["tiers"][n]:
                out.append((t["tiers"][n][key], tid, t["tiers"][n].get("items", {})))
        return sorted(out, key=lambda x: (x[0], x[1]))

    def cost(self, i):
        """现在弄到一件要多少钱（买，或者买矿来炼），弄不到是 None"""
        p, ways = PRICES[i], []
        if 0 < p["level"] <= 1 + self.lv.get("market", 0):
            ways.append(p["buy"])
        r = SMELT.get(i)
        if r and r.get("level", 1) <= 1 + self.lv.get("smithy", 0):
            parts = [(self.cost(x), n) for x, n in r["inputs"].items()]
            if all(c is not None for c, _ in parts):
                ways.append(r.get("funds", 0) + sum(c * n for c, n in parts))
        return min(ways) if ways else None

    def swapped(self, items):
        """TECH-PAY-01：要的是五种史诗兽材之一，手里不够时拿别的史诗兽材抵（便宜的先）"""
        out = dict(items)
        for i in [i for i in items if i in ANY_PART]:
            for x in sorted((x for x, n in self.box.items() if n > 0 and x != i and x in PARTS), key=lambda x: (PRICES[x]["buy"], x)):
                use = min(self.box[x] - out.get(x, 0), out[i] - self.box.get(i, 0))
                if use > 0:
                    out[i] -= use
                    out[x] = out.get(x, 0) + use
        return out

    def bill(self, items):
        """(缺的料补齐要多少钱, 补不到的)"""
        price, lack = 0, []
        for i, n in self.swapped(items).items():
            short = n - self.box.get(i, 0)
            if short > 0:
                c = self.cost(i) if i in PRICES else None
                if c is None:
                    lack.append(i)
                else:
                    price += short * c
        return price, lack

    def pay(self, funds, items):
        self.funds -= funds + self.bill(items)[0]
        for i, n in self.swapped(items).items():
            self.box[i] = max(0, self.box.get(i, 0) - n)

    def shop(self):
        got = []
        while len(got) < 2:
            can = [(p, t, need) for p, t, need in self.next_tiers("funds")
                   if not self.bill(need)[1] and p + self.bill(need)[0] <= self.funds]
            if not can:
                break
            p, t, need = can[0]
            self.pay(p, need)
            self.lv[t] = self.lv.get(t, 0) + 1
            got.append("%s %d" % (TECHS[t]["display_name"], self.lv[t]))
        lacking = set()
        for p, t, need in self.next_tiers("funds"):
            if p <= self.funds:
                lacking |= set(self.bill(need)[1])
        for i in set(self.stuck) | lacking:
            self.stuck[i] = self.stuck.get(i, 0) + 1 if i in lacking else 0
            self.worst[i] = max(self.worst.get(i, 0), self.stuck[i])
        while True:
            can = self.next_tiers("insight")
            ahead = [x for x in can if x[1] in ("bargain", "market")]
            if lacking and ahead and any(PRICES[i]["level"] > 1 + self.lv.get("market", 0) for i in lacking):
                can = ahead     # 缺的料升一级集市就有得卖：先攒那一级
            can = [x for x in can if x[0] <= self.insight]
            if not can:
                break
            self.insight -= can[0][0]
            self.lv[can[0][1]] = self.lv.get(can[0][1], 0) + 1
            got.append("%s %d" % (TECHS[can[0][1]]["display_name"], self.lv[can[0][1]]))
        if not got:
            got += self.forge()
        return got

    def sell_spare(self):
        """什么都买不起：把眼前几级科技用不到的材料也卖了"""
        keep = {i for _, _, need in self.next_tiers("funds") for i in need}
        keep |= PARTS if keep & ANY_PART else set()
        spare = [i for i, n in self.box.items() if n > 0 and i not in keep]
        for i in spare:
            self.funds += PRICES[i]["sell"] * self.box.pop(i)
        return bool(spare)

    def forge(self):
        for rid, r in sorted(RECIPES.items(), key=lambda x: x[1].get("funds", 0)):
            if rid in self.made or r.get("group") == "smelt" or r.get("level", 1) > 1 + self.lv.get("smithy", 0):
                continue
            if r.get("tech") and self.lv.get(r["tech"], 0) < r.get("tech_level", 1):
                continue
            need = dict(r.get("inputs", {}))
            left = {i: n - need.get(i, 0) for i, n in self.box.items()}
            for s in r.get("material_slots", []):
                for i in sorted(left, key=lambda i: PRICES[i]["sell"]):
                    take = min(s["count"], left[i]) if fits(s, i) else 0
                    if take >= s["count"]:
                        need[i] = need.get(i, 0) + take
                        left[i] -= take
                        break
                else:
                    need["?"] = 1
            price, lack = self.bill(need)
            if not lack and price + r.get("funds", 0) <= self.funds:
                self.pay(r.get("funds", 0), need)
                self.made.add(rid)
                return ["打：" + ITEMS.get(r["output"], {}).get("display_name", r["output"])]
        return []


def trip(camp, rows, wins, rng):
    r = rng.choice(wins if rows is None else rows)
    took = list(zip(r["home"], r["worth"]))
    won = rows is None
    if not won:
        took = [rng.choice(sorted(took, key=lambda x: -x[1])[:3])] if took else []
    else:
        camp.funds += r["coins"]
        camp.insight += r["insight"]
    earned = r["coins"] if won else 0
    gear = [x for x in took if won and {"weapon", "armor", "shield", "trinket"} & set(ITEMS.get(x[0], {}).get("tags", []))]
    if gear:
        took.remove(max(gear, key=lambda x: x[1]))
    for i, w in took:
        d = ITEMS.get(i, {})
        if "material" in d.get("tags", []):
            camp.box[i] = camp.box.get(i, 0) + 1
        elif "bag" not in d.get("tags", []) and not i.startswith("bag_"):
            camp.funds += w
            earned += w
    return earned


def main():
    n, rows = int(sys.argv[1]), []
    for p in sys.argv[4:]:
        rows += [json.loads(x) for x in open(p)]
    wins = [r for r in rows if r["out"]]
    out = {}
    for name, p in PEOPLE.items():
        runs = []
        for k in range(n):
            rng = random.Random("%s %d" % (name, k))
            camp, log = Camp(), []
            for _ in range(TRIPS):
                won = rng.random() < p
                earned = trip(camp, None if won else rows, wins, rng)
                got = camp.shop()
                if not got and camp.sell_spare():
                    got = camp.shop()
                log.append({"won": won, "earned": earned, "got": got, "funds": camp.funds, "insight": camp.insight})
            runs.append({"log": log, "stuck": camp.worst, "unmade": sum(r.get("group") != "smelt" for r in RECIPES.values()) - len(camp.made),
                "left": sum("funds" in x and n >= camp.lv.get(i, 0) for i, t in TECHS.items() for n, x in enumerate(t["tiers"]))})
        out[name] = runs
        print("\n%s（%d 遍）" % (name, n))
        print("趟  赚到中位  手里中位  买得起一样的份额  其中科技")
        for t in range(TRIPS):
            at = [r["log"][t] for r in runs]
            print("%2d  %6d  %6d  %3d%%  %3d%%" % (t + 1, statistics.median(x["earned"] for x in at), statistics.median(x["funds"] for x in at),
                100 * sum(bool(x["got"]) for x in at) / n, 100 * sum(any(not g.startswith("打") for g in x["got"]) for x in at) / n))
        gaps = []
        for r in runs:
            g = best = 0
            for x in r["log"][5:]:
                g = 0 if x["got"] else g + 1
                best = max(best, g)
            gaps.append(best)
        print("六到二十趟里最长连着空手：中位 %d，最差 %d" % (statistics.median(gaps), max(gaps)))
        for a, b in ((0, 5), (5, 12), (12, 20)):
            kinds = {}
            for r in runs:
                for x in r["log"][a:b]:
                    for g in x["got"]:
                        kinds[g] = kinds.get(g, 0) + 1
            print("第 %d～%d 趟最常买的：" % (a + 1, b), "、".join(k for k, _ in sorted(kinds.items(), key=lambda x: -x[1])[:8]))
        print("二十趟后还剩没买的金币科技：%.1f 级；没打过的配方：%.0f 张" % (statistics.mean(r["left"] for r in runs), statistics.mean(r["unmade"] for r in runs)))
        worst = {}
        for r in runs:
            for i, v in r["stuck"].items():
                worst.setdefault(i, []).append(v)
        print("卡料（钱够、只缺它）连着几趟，中位：", {ITEMS[i]["display_name"]: statistics.median(v + [0] * (n - len(v))) for i, v in sorted(worst.items(), key=lambda x: -sum(x[1]))[:10]},
              "；超过六趟的份额：", {ITEMS[i]["display_name"]: "%d%%" % (100 * sum(x > 6 for x in v) / n) for i, v in worst.items() if any(x > 6 for x in v)})
    json.dump(out, open(sys.argv[2], "w"), ensure_ascii=False)


main()
