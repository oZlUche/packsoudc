## MOD-157：搜索额外背包与新词条各自投放（候选，不改宿主、不改搜索 / 掉落 / 词条规则）。
##
## 原链路（[RunState] 接 [signal NodeEvents.search_opened]）：
## - 额外包候选：构筑小样新局 + 普通搜索（不是宝箱 / 发掘 / 资源点）+ `items.extra_bags` 开 → 会话 `extra_ids` = 孤王行囊、铆钉挎包；
## - 旧版随机流续抽：[member NodeEvents.resume_search_rng] = 构筑小样（读档按存档的版本），点上记着的 `search_rng` / 赐福流接着抽；
##   不看 `items.extra_bags`（关投放只停新候选，不改随机流）；
## - 新词条：每次普通搜索翻出的 `last_new` 先记来源 `search`（关词条也记），再按 `items.affix_new` 用
##   [method ItemAffixes.seed_of]（局种子、来源、节点、第几次搜、序号）各抽一次；序号按原位置（行、列）和定义排，不看编号。
##   宝箱、发掘不算普通搜索：不记 `search` 来源、不打词条；尸体战利品另走 `loot`（不在本卡）。
## 这里在外面加：
## - [method eligibility]：一次搜索的三项资格逐项给原因（只读，不碰任何随机流）；
## - [method plan]：本次新增件按原顺序排、给序号、种子与将得的词条（[method ItemAffixes.roll] 是纯函数，不耗随机数）；
## - [method process]：正式接线用的一次加工 —— 记来源、走原 `_stamp_new` 一次，核结果 = 计划；只处理本次新增件，已带词条的不重抽；
## - [method check]：原自动链路跑完后核实际 = 计划（候选期用它对照宿主）。
class_name Mod157Roll
extends RefCounted

const WHY_NOT_SAMPLE := "not_sample"
const WHY_NOT_SEARCH := "not_search"
const WHY_DETACHED := "detached"
const WHY_RESOURCE := "resource"
const WHY_OFF := "off"
const WHY_BAD := "bad_request"
const WHY_CHECK := "check"
const SOURCE := "search"


## 一次搜索的投放资格。session 可空（还没开会话时按点推断：宝箱点 = 宝箱，资源点 = 普通搜索但不放额外包）
static func eligibility(run: RunState, node: MapNode, session: SearchSession = null) -> Dictionary:
	if run == null or node == null:
		return {"why": WHY_BAD}
	var kind := String(session.kind) if session != null else (String(SearchSession.KIND_CHEST) if NodeEvents.effective_type(node) == &"chest" else String(SearchSession.KIND_SEARCH))
	var detached := session != null and session.detached
	var sample := run.build_sample
	var bags := {"on": false, "why": "", "ids": []}
	if not sample:
		bags["why"] = WHY_NOT_SAMPLE
	elif kind != String(SearchSession.KIND_SEARCH):
		bags["why"] = WHY_NOT_SEARCH
	elif detached:
		bags["why"] = WHY_DETACHED
	elif ResourceNodes.is_resource(node):
		bags["why"] = WHY_RESOURCE
	elif not run.item_on(Mod08ItemKeys.EXTRA_BAGS):
		bags["why"] = Mod08ItemKeys.why(run.mod08, Mod08ItemKeys.EXTRA_BAGS)
	else:
		bags["on"] = true
		var ids: Array = []
		for id in ItemAffixes.search_bags():
			ids.append(String(id))
		bags["ids"] = ids
	var resume := run.events != null and run.events.resume_search_rng
	var rng := {"on": resume, "why": "" if resume else WHY_NOT_SAMPLE, "kept": node.content.has(SearchSession.RNG_KEY)}
	var affix := {"on": false, "why": "", "record_source": kind == String(SearchSession.KIND_SEARCH)}
	if not sample:
		affix["why"] = WHY_NOT_SAMPLE
	elif kind != String(SearchSession.KIND_SEARCH):
		affix["why"] = WHY_NOT_SEARCH
	elif not run.item_on(Mod08ItemKeys.AFFIX_NEW):
		affix["why"] = Mod08ItemKeys.why(run.mod08, Mod08ItemKeys.AFFIX_NEW)
	else:
		affix["on"] = true
	return {"why": "", "kind": kind, "version": run.build_sample_version, "extra_bags": bags, "resume_rng": rng, "affix_new": affix}


## 本次新增件的加工计划（原顺序、序号、种子、将得的词条）。commit = 这是第几次搜（从 0 数，= searches_done − 1）
static func plan(run: RunState, fresh: Array, node_id: int, commit: int, affix_on: bool = true) -> Dictionary:
	var rows: Array = fresh.duplicate()
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.origin.y != b.origin.y:
			return a.origin.y < b.origin.y
		if a.origin.x != b.origin.x:
			return a.origin.x < b.origin.x
		return String(a.def.id) < String(b.def.id))
	var out: Array = []
	for i in rows.size():
		var inst := rows[i] as ItemInstance
		var sd := ItemAffixes.seed_of(run.run_seed, SOURCE, node_id, commit, i)
		var had := inst.state.has(ItemAffixes.KEY)
		var got := ItemAffixes.roll(inst.def, sd, SOURCE, run.items) if affix_on and not had else {}
		out.append({"uid": inst.uid, "def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "i": i, "seed": sd, "had": had,
			"affix": got})
	return {"rows": out, "node": node_id, "commit": commit, "stamp": str(hash(JSON.stringify(out)))}


## 一次加工（正式接线时替代 _search_found 的那一段）：记来源 → 原 _stamp_new 一次 → 核 = 计划
static func process(run: RunState, node: MapNode, session: SearchSession) -> Dictionary:
	if run == null or node == null or session == null:
		return {"ok": false, "why": WHY_BAD}
	var el := eligibility(run, node, session)
	if session.kind != SearchSession.KIND_SEARCH:
		return {"ok": true, "why": WHY_NOT_SEARCH, "rows": [], "eligibility": el}
	var fresh: Array = []
	for inst in session.last_new:
		fresh.append(inst)
	var commit := session.searches_done - 1
	var p := plan(run, fresh, node.id, commit, bool((el["affix_new"] as Dictionary)["on"]))
	for inst in fresh:
		run.record_source(inst as ItemInstance, SOURCE)
	run._stamp_new(fresh, SOURCE, node.id, commit)
	var res := check(run, p)
	res["eligibility"] = el
	return res


## 核实际 = 计划：每件词条、来源
static func check(run: RunState, p: Dictionary) -> Dictionary:
	var bad: Array = []
	var by := {}
	for r in p.get("rows", []):
		var uid := int(r["uid"])
		var inst := _find(run, uid)
		var src := String((run.item_sources.get(str(uid), {}) as Dictionary).get("source", ""))
		if src == "":
			bad.append({"uid": uid, "field": "source"})
		if inst == null:
			bad.append({"uid": uid, "field": "gone"})
			continue
		if not bool(r["had"]) and JSON.stringify(ItemAffixes.of(inst)) != JSON.stringify(r["affix"]):
			bad.append({"uid": uid, "field": "affix"})
		by[uid] = {"source": src, "affix": not ItemAffixes.of(inst).is_empty()}
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "rows": p.get("rows", []), "after": by, "stamp": p.get("stamp", "")}
	if not bad.is_empty():
		res["check"] = bad
	return res


static func _find(run: RunState, uid: int) -> ItemInstance:
	var s := run.events.current_search if run.events != null else null
	if s != null and s.haul_box != null and s.haul_box.has_item(uid):
		return s.haul_box.get_item(uid)
	if run.board != null and run.board.has_item(uid):
		return run.board.get_item(uid)
	if run.storage != null and run.storage.has_item(uid):
		return run.storage.get_item(uid)
	if run.pending_loot != null and run.pending_loot.has_item(uid):
		return run.pending_loot.get_item(uid)
	return null


## 随机状态（核「只读不耗随机数」用）：会话流、点上记着的流、局内随机流序号、物品编号计数
static func rand_of(run: RunState, node: MapNode, session: SearchSession = null) -> Dictionary:
	return {"session": str(session.rng.state) if session != null and session.rng != null else "",
		"kept": String(node.content.get(SearchSession.RNG_KEY, "")) if node != null else "",
		"run": run.rng.to_dict() if run != null and run.rng != null else {}, "next_uid": ItemInstance._next_uid}
