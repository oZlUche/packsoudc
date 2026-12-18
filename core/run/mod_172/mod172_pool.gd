## MOD-172：危险敌人替换与基础战斗布点分开。
##
## 原版在 RunState.start 里一步完成（place_advanced → AdvancedPool.apply）。这里拆成：
## - 基础布点：用同一难度的副本（只把替换份额归零）开局，敌人、道具档位、奖励、路线照原规则生成；
## - [method plan]：在地图副本上跑原来的 AdvancedPool.apply（配额、入口保护、相邻排除、没合适敌人留原敌人全沿用），
##   只读，不动本局随机数；
## - [method commit]：核对地图版本与种子，只提交一次，把计划里的内容写回节点。
## 关闭替换就不提交：原敌人与节点类型留着，普通遭遇照常。
class_name Mod172Pool
extends RefCounted


## 不能出计划的原因；"" = 可以
static func why_not(run: RunState, d: DifficultyDef) -> String:
	if run == null or run.map == null:
		return "no_run"
	if d == null:
		return "no_difficulty"
	if run.chapter != null and run.chapter.profile != &"":
		return "profile"
	if d.advanced_share() <= 0.0:
		return "share_zero"
	if run.pool == null:
		return "no_pool"
	return ""


## 地图版本：种子、份额、入口保护，加上每个带敌人的普通战斗点（id、敌人、档位、内容种子、是否已换）
static func stamp(run: RunState, d: DifficultyDef) -> String:
	if run == null or run.map == null:
		return ""
	var parts: Array[String] = ["seed=%d" % run.run_seed]
	if d != null:
		parts.append("share=%d skip=%d" % [d.advanced_percent, d.advanced_skip_first])
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"battle" or not EnemyKit.has_enemy(n.content):
			continue
		parts.append("%d:%s:%d:%d:%s" % [id, String(n.content.get("enemy", "")), int(n.content.get("strength", 0)), n.content_seed, bool(n.content.get(AdvancedPool.KEY, false))])
	return str(hash(";".join(parts)))


## 只读预览：{"ok", "why", "stamp", "seed", "report", "rows": [{id, from, to, strength}], "contents": {id: 内容}}
static func plan(run: RunState, d: DifficultyDef) -> Dictionary:
	var out := {"ok": false, "why": why_not(run, d), "stamp": stamp(run, d), "seed": run.run_seed if run != null else 0,
		"report": {}, "rows": [], "contents": {}}
	if out["why"] != "":
		return out
	var copy := MapGraph.from_dict(run.map.to_dict())
	var rep := AdvancedPool.apply(copy, run.pool, run.enemies, run.items, d.advanced_share(), d.advanced_skip_first, run.run_seed, run.carry_rule, run.bag_pool)
	EnemyPlacer.arrange_map(copy, run.items)     # 原版在替换之后摆一次；只摆新内容，按节点内容种子
	var k := run.enemy_hp_mult()
	for id in rep.get("replaced", []):     # 原版开局最后给全图盖生命 / 耐力戳；新换上的内容补同一个戳
		var c: Dictionary = copy.get_node(int(id)).content
		EnemyKit.stamp_stamina(c, run.enemy_stamina_mult())
		if k != 1.0:
			EnemyKit.stamp_hp(c, k)
	var rows: Array = []
	var contents := {}
	for id in rep.get("replaced", []):
		var n := copy.get_node(int(id))
		rows.append({"id": int(id), "from": String(run.map.get_node(int(id)).content.get("enemy", "")),
			"to": String(n.content.get("enemy", "")), "strength": int(n.content.get("strength", 0))})
		contents[int(id)] = n.content.duplicate(true)
	out["ok"] = true
	out["report"] = rep
	out["rows"] = rows
	out["contents"] = contents
	return out


## 提交一次。[param ledger] 按局标识记已提交的计划（候选自带，随 [method Mod172Run.save_of] 存）
static func commit(run: RunState, d: DifficultyDef, p: Dictionary, ledger: Dictionary) -> Dictionary:
	if run == null or p.is_empty() or not bool(p.get("ok", false)):
		return {"ok": false, "why": "no_plan" if p.is_empty() else String(p.get("why", "no_plan"))}
	if ledger.has(run.run_id) or not run.advanced_report.is_empty():
		return {"ok": false, "why": "already"}
	for id in run.map.node_ids():
		if bool(run.map.get_node(id).content.get(AdvancedPool.KEY, false)):
			return {"ok": false, "why": "already"}
	if int(p.get("seed", -1)) != run.run_seed or String(p.get("stamp", "")) != stamp(run, d):
		return {"ok": false, "why": "stale"}
	var contents: Dictionary = p["contents"]
	for id in contents:
		run.map.get_node(int(id)).content = (contents[id] as Dictionary).duplicate(true)
	run.advanced_report = (p["report"] as Dictionary).duplicate(true)
	var ids: Array = []
	for r in p["rows"]:
		ids.append(int(r["id"]))
	ledger[run.run_id] = {"stamp": String(p["stamp"]), "replaced": ids}
	return {"ok": true, "why": ""}


## 同一难度、替换份额归零的副本：基础布点用它
static func base_of(d: DifficultyDef) -> DifficultyDef:
	if d == null:
		return null
	var b := d.duplicate() as DifficultyDef
	b.advanced_percent = 0
	return b
