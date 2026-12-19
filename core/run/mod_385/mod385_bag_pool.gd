## MOD-385：背包候选筛选与抽取后的随机状态。对照 [method BagPool.candidates] / [method BagPool.pick]（[method MapRng.pick_index]）：
## 逐行列原表序与剔除理由，按候选顺序列加权后的累计区间，独立算命中哪一行、掷了几次、抽完后的随机状态与下一个随机值。
## 只用传进来的本地随机源（不碰全局随机流），不改掉率、不改包池。
class_name Mod385BagPool
extends RefCounted

const WHY_NULL := "null_entry"      # 表里这一行是空的
const WHY_NO_ITEMS := "no_items"    # 没给道具库
const WHY_WEIGHT := "weight"        # 权重 ≤ 0（含 NaN 以外的负数）
const WHY_MISSING := "missing_def"  # 道具库里查不到（改名表也查不到）
const WHY_NOT_BAG := "not_bag"      # 查得到，但不是包
const WHY_RARITY := "rarity"        # 稀有度高于上限

const MODE_EMPTY := "empty"         # 没有候选：不掷
const MODE_ZERO := "zero"           # 加权后合计 ≤ 0：照样掷一次，取第一件
const MODE_ROLL := "roll"           # 正常按区间


## 逐行筛：{index, bag, weight, rarity, is_bag, kept, why}；判断顺序与原实现一致（空行 / 权重 / 没道具库 → 查定义 → 是包 → 稀有度）
static func screen(entries: Array, items: ItemDatabase, rarity_cap: int = -1) -> Array:
	var out: Array = []
	for i in entries.size():
		var e := entries[i] as BagPoolEntry
		var row := {"index": i, "bag": &"" if e == null else e.bag, "weight": 0.0 if e == null else e.weight, "rarity": -1, "is_bag": false, "kept": false, "why": ""}
		if e == null:
			row.why = WHY_NULL
		elif e.weight <= 0.0:
			row.why = WHY_WEIGHT
		elif items == null:
			row.why = WHY_NO_ITEMS
		else:
			var d := items.get_def(e.bag)
			if d == null:
				row.why = WHY_MISSING
			else:
				row.rarity = d.rarity
				row.is_bag = d.is_bag
				if not d.is_bag:
					row.why = WHY_NOT_BAG
				elif rarity_cap >= 0 and d.rarity > rarity_cap:
					row.why = WHY_RARITY
				else:
					row.kept = true
		out.append(row)
	return out


## 留下来的那几行（按原表序），与 [method BagPool.candidates] 对照用
static func kept(entries: Array, rows: Array) -> Array[BagPoolEntry]:
	var out: Array[BagPoolEntry] = []
	for r in rows:
		if r.kept:
			out.append(entries[r.index])
	return out


## 加权后的累计区间：{rows: [{bag, weight, boosted, eff, lo, hi}], total}；命中规则 = 第一个累计 hi ≥ 掷点的行
static func intervals(cands: Array[BagPoolEntry], boost: Array = [], mult: float = 1.0) -> Dictionary:
	var rows: Array = []
	var acc := 0.0
	for e in cands:
		var boosted := boost.has(e.bag)
		var eff := e.weight * (mult if boosted else 1.0)
		rows.append({"bag": e.bag, "weight": e.weight, "boosted": boosted, "eff": eff, "lo": acc, "hi": acc + eff})
		acc += eff
	return {"rows": rows, "total": acc}


## 掷点落在哪一行：第一个累计 hi ≥ 掷点的；都不到（浮点误差）落最后一行。区间是左开右闭，所以掷点恰为 0 时落在第一行，哪怕它加权后是 0
static func hit_at(iv: Dictionary, roll: float) -> int:
	var rows: Array = iv.rows
	for i in rows.size():
		if float(rows[i].hi) >= roll:
			return i
	return rows.size() - 1


## 抽一次（独立算，不调 pick）：{mode, rolls（掷了几次）, u（这次的 randf）, roll（u × 合计）, index, bag, state, next（下一次 randf 会是多少）}
static func draw(cands: Array[BagPoolEntry], rng: RandomNumberGenerator, boost: Array = [], mult: float = 1.0) -> Dictionary:
	var iv := intervals(cands, boost, mult)
	var out := {"mode": MODE_EMPTY, "rolls": 0, "u": -1.0, "roll": -1.0, "index": -1, "bag": &"", "total": iv.total, "state": 0, "next": 0.0}
	if cands.is_empty():
		pass
	elif float(iv.total) <= 0.0:
		out.mode = MODE_ZERO
		out.rolls = 1
		out.u = rng.randf()
		out.index = 0
		out.bag = cands[0].bag
	else:
		out.mode = MODE_ROLL
		out.rolls = 1
		out.u = rng.randf()
		out.roll = out.u * float(iv.total)
		out.index = hit_at(iv, out.roll)
		out.bag = cands[out.index].bag
	out.state = rng.state
	out.next = peek(rng)
	return out


## 不动 [param rng]，看下一次 randf 是多少
static func peek(rng: RandomNumberGenerator) -> float:
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c.randf()


## 同一种子各抽 [param n] 次：原 pick 与独立 draw 逐次比命中包与抽完后的状态
static func compare(cands: Array[BagPoolEntry], seed_: int, n: int, boost: Array = [], mult: float = 1.0) -> Dictionary:
	var a := RandomNumberGenerator.new()
	a.seed = seed_
	var b := RandomNumberGenerator.new()
	b.seed = seed_
	var steps: Array = []
	var same := true
	for i in n:
		var got := BagPool.pick(cands, a, boost, mult)
		var mine := draw(cands, b, boost, mult)
		var ok: bool = got == mine.bag and a.state == b.state
		same = same and ok
		steps.append({"step": i, "pick": got, "draw": mine.bag, "state_a": a.state, "state_b": b.state, "ok": ok})
	return {"same": same, "steps": steps}


## 连续抽 [param n] 次 vs 抽到第 [param cut] 次后只记下种子与状态、换一个新随机源接着抽：两串一致才算能断点重放
static func replay(cands: Array[BagPoolEntry], seed_: int, n: int, cut: int, boost: Array = [], mult: float = 1.0) -> Dictionary:
	var a := RandomNumberGenerator.new()
	a.seed = seed_
	var whole: Array = []
	for i in n:
		whole.append(BagPool.pick(cands, a, boost, mult))
	var b := RandomNumberGenerator.new()
	b.seed = seed_
	var parts: Array = []
	for i in cut:
		parts.append(BagPool.pick(cands, b, boost, mult))
	var saved := {"seed": b.seed, "state": b.state}
	var c := RandomNumberGenerator.new()
	c.seed = saved.seed
	c.state = saved.state
	for i in n - cut:
		parts.append(BagPool.pick(cands, c, boost, mult))
	return {"same": whole == parts and a.state == c.state, "whole": whole, "parts": parts, "saved": saved}
