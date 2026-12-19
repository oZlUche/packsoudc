## MOD-362：短战斗场景的筛选依据与重放 —— 沿 [method FeelScenarios.catalog]、[method FeelScenarios._search]、[method FeelScenarios.facts_of]
## 按候选顺序（我方配装 → 敌人 → 种子）再走一遍，每一场都记下：种子、落选还是选中、落在哪一条条件上、实测值和临界值。
## 选中那一场留原始输入（诊断包），离线重跑两遍对上才记「可复现」。只用普通无调用关系的固定样例（[member CompiledItem.calls] 全为 0），
## 不碰诊断包的调用关系；不改 FeelScenarios，不推断真人感受。
class_name Mod362ScenarioWalk
extends RefCounted

## 本卡核的场景（目录里的普通场景）；另加一条「无命中」固定样例（目录里没有）
const IDS: Array[String] = ["crush_win", "close_call", "stamina_short"]
const NO_HIT := "no_hit"

## 每场的去向
const HIT := "hit"
const MISS := "miss"           # 打了，条件没过
const NO_SPEC := "no_spec"     # 我方或对方编不出来
const NO_DEF := "no_def"       # 敌人定义没有（整行跳过，不打）
const CALLS := "calls"         # 有调用关系（本卡不收）


## 目录里按 id 取一行；[constant NO_HIT] 返回本卡的固定样例（同目录一行的格式）
static func row_of(id: String) -> Array:
	if id == NO_HIT:
		return [NO_HIT, "无命中：我方只带药膏，一下伤害都没打出", "standard_ruins", [[["salve"], 100.0]], [["raider", 0], ["ragpicker", 0]],
			func(m: Dictionary) -> bool: return (m["top_damage"][0] as Array).is_empty()]
	for row in FeelScenarios.catalog():
		if row[0] == id:
			return row
	return []


## 和目录里那条 Callable 一条一条对应的条件：{name, value, op, limit, ok}；目录改了这里要跟着改（测试逐场核两边一致）
static func clauses(id: String, m: Dictionary) -> Array:
	var hp0: Variant = m["hp_end"][0]
	var dur := float(m["duration"])
	match id:
		"crush_win":
			return [_c("胜负", m["outcome"], "==", BattleMetrics.WIN), _c("我方余血", hp0, ">=", 0.8), _c("时长", dur, "<=", 6.0)]
		"close_call":
			return [_c("胜负", m["outcome"], "==", BattleMetrics.WIN), _c("我方余血", hp0, ">", 0.0), _c("我方余血", hp0, "<=", 0.15)]
		"stamina_short":
			var se: Variant = m["stamina_empty_at"][0]
			return [_c("我方耐力见底", se, "!=", null), _c("见底时刻", se, "<=", dur / 2.0), _c("时长", dur, ">", 5.0)]
		NO_HIT:
			return [_c("我方打出伤害的件数", (m["top_damage"][0] as Array).size(), "==", 0)]
	return []


static func _c(name: String, value: Variant, op: String, limit: Variant) -> Dictionary:
	var ok := false
	if op == "==":
		ok = value == limit
	elif op == "!=":
		ok = value != limit
	elif value != null and limit != null:
		var a := float(value)
		var b := float(limit)
		ok = (op == ">=" and a >= b) or (op == "<=" and a <= b) or (op == ">" and a > b) or (op == "<" and a < b)
	return {"name": name, "value": value, "op": op, "limit": limit, "ok": ok}


## 第一条没过的条件；全过返回空
static func first_fail(cl: Array) -> Dictionary:
	for c in cl:
		if not bool(c["ok"]):
			return c
	return {}


## 有没有调用关系（[member CompiledItem.calls] / [member CompiledItem.stopped]）
static func plain(spec: CombatantSpec) -> bool:
	for it in spec.items:
		var c := it as CompiledItem
		if c.calls != 0 or c.stopped:
			return false
	return true


## 按 _search 的次序走到第一个满足条件的为止。返回 {id, found, tried: [逐场], hit: {…}, agree: 条件拆分与目录 Callable 逐场一致}
## 逐场：{n, mine, hp, enemy, tier, k, seed, status, fail, clauses, facts 的要点}
static func walk(row: Array, ctx: Dictionary) -> Dictionary:
	var items: ItemDatabase = ctx["items"]
	var enemies: EnemyDatabase = ctx["enemies"]
	var out := {"id": row[0], "found": false, "tried": [], "hit": {}, "agree": true}
	var pool := ContentPaths.load_asset("enemy_pools", String(row[2])) as EnemyPool
	if pool == null:
		out["why"] = "没有敌人池"
		return out
	var pred: Callable = row[5]
	var tried: Array = out["tried"]
	for mine in row[3]:
		for foe_row in row[4]:
			var def := enemies.enemy(StringName(foe_row[0]))
			var at := {"mine": mine[0], "hp": mine[1], "enemy": foe_row[0], "tier": foe_row[1]}
			if def == null:
				tried.append(_entry(tried.size(), at, -1, 0, NO_DEF))
				continue
			for k in FeelScenarios.SEED_TRIES:
				var s := hash("%s:%s:%d" % [row[0], foe_row[0], k])
				var me := FeelScenarios.player(mine[0], float(mine[1]), items)
				var erng := RandomNumberGenerator.new()
				erng.seed = s
				var content: Dictionary = EnemyPlacer.build_content(def, pool, items, int(foe_row[1]), erng).get("content", {})
				var foe := EnemyKit.spec_of(content, enemies, pool, items)
				if me == null or foe == null:
					tried.append(_entry(tried.size(), at, k, s, NO_SPEC))
					continue
				var rng := RandomNumberGenerator.new()
				rng.seed = s
				var pack := BattleDiagPack.capture(me, foe, rng, FeelScenarios.LIMIT, null, {"source": ExperimentManifest.SYNTHETIC})
				var result := BattleSim.run(me, foe, rng, FeelScenarios.LIMIT, null)
				var facts := FeelScenarios.facts_of(result, [me, foe])
				var cl := clauses(String(row[0]), facts)
				var ok := bool(pred.call(facts))
				if ok != first_fail(cl).is_empty():
					out["agree"] = false
				var e := _entry(tried.size(), at, k, s, HIT if ok else MISS)
				e["clauses"] = cl
				e["fail"] = first_fail(cl)
				e["facts"] = brief(facts)
				e["facts"]["stamina_low"] = stamina_low(result, 0)
				if ok and not (plain(me) and plain(foe)):
					e["status"] = CALLS     # 照 _search 这一场就是选中的；本卡不收有调用关系的，记下就停
				tried.append(e)
				if ok:
					pack.expected = BattleDiagPack.summary(result)
					out["found"] = e["status"] == HIT
					out["hit"] = e.duplicate()
					out["hit"]["pack"] = pack
					out["hit"]["facts_full"] = facts
					out["hit"]["content"] = content
					return out
	out["why"] = "候选里没有满足条件的"
	return out


static func _entry(n: int, at: Dictionary, k: int, s: int, status: String) -> Dictionary:
	var e := at.duplicate(true)
	e.merge({"n": n, "k": k, "seed": s, "status": status, "fail": {}, "clauses": [], "facts": {}})
	return e


## 事实要点：胜负、胜方、时长、双方余血、耐力见底、决定性窗口、第一次打出伤害、出手次数
static func brief(f: Dictionary) -> Dictionary:
	return {"outcome": f["outcome"], "duration": f["duration"], "hp_end": f["hp_end"], "stamina_empty_at": f["stamina_empty_at"],
		"decisive_window": f["decisive_window"], "first_interaction": f["first_interaction"], "fires": f["fires"]}


## 我方（[param side]）这一场耐力最低到多少（当前 / 上限）；没有耐力变化返回 null。「耐力见底」那条只认打到 0，这里看差多少
static func stamina_low(result: BattleResult, side: int) -> Variant:
	var low: Variant = null
	for e in result.log:
		if e.side == side and e.name == BattleEvent.RESOURCE_CHANGED and String(e.payload.get("key", "")) == String(BattleStats.RES_STAMINA):
			var mx := float(e.payload.get("max", 0))
			if mx > 0.0:
				var r := float(e.payload.get("current", 0)) / mx
				low = r if low == null else minf(float(low), r)
	return low


## 落选汇总：按「第一条没过的条件」计数 {条件名 op 临界值: 场数}；另记各去向场数
static func tally(tried: Array) -> Dictionary:
	var by_fail := {}
	var by_status := {}
	for e in tried:
		by_status[e["status"]] = int(by_status.get(e["status"], 0)) + 1
		var f: Dictionary = e["fail"]
		if not f.is_empty():
			var key := "%s %s %s" % [f["name"], f["op"], str(f["limit"])]
			by_fail[key] = int(by_fail.get(key, 0)) + 1
	return {"status": by_status, "fail": by_fail}


## 选中那一场的重放：诊断包离线重跑一遍（和当时的摘要逐条比）、解出原始输入再新跑一遍，两遍事实都和当时一致才算可复现
static func replay(hit: Dictionary) -> Dictionary:
	var pack: BattleDiagPack = hit["pack"]
	var want: Dictionary = hit["facts_full"]
	var a := pack.rerun()
	var diff := BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(a))
	var specs := pack.specs()
	var rng := RandomNumberGenerator.new()
	rng.seed = pack.rng_seed
	rng.state = pack.rng_state
	var b := BattleSim.run(specs[0], specs[1], rng, pack.time_limit, pack.overtime)
	var fa := FeelScenarios.facts_of(a, specs)
	var fb := FeelScenarios.facts_of(b, specs)
	var same_a := JSON.stringify(JSON.from_native(fa), "", true) == JSON.stringify(JSON.from_native(want), "", true)
	var same_b := JSON.stringify(JSON.from_native(fb), "", true) == JSON.stringify(JSON.from_native(want), "", true)
	return {"problems": pack.problems(), "diff": diff, "same_rerun": same_a, "same_fresh": same_b, "winner": a.winner,
		"plain": plain(specs[0]) and plain(specs[1]),
		"reproducible": pack.problems().is_empty() and diff.is_empty() and same_a and same_b,
		"digest": String(pack.expected.get("digest", ""))}
