## MOD-358：试玩清单与整局可见物品。
##
## 原 SliceAudit.walk 只回「见过哪些 id」，不说在哪儿、靠什么动作见到的，也不说哪些点没走到。这里照原 walk / _settle 一步不差地复走，
## 多记：每个 id 第一次出现的种子、所在节点、动作（开局 / 搜索 / 事件 / 战斗 / 商店 / 拾取 / 歇着）与所在的盒子；到过的点、
## 没到的点及其静态内容（没到 = 没核，不算通过）、局怎么停的。静态那份另算每个 id 的来源（开局、预设套、哪个点的哪一栏），
## 和原 check_static 的问题行并列，分出「静态可用」与「沿途遇到」。
## 改图只在本卡副本里：章节资源复制一份、地图写进 user:// 临时文件、临时接管章节路径，用完交还原资源。不改清单、内容或宿主。
class_name Mod358Slice
extends RefCounted

const SA := preload("res://core/run/calibration/slice_audit.gd")
const TMP := "user://mod358"


static func db() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets, "recipes": RecipeDef.load_all(), "events": EventPlacer.load_all()}


# ---- 改图副本 ----

## 用 [param map] 这张图临时顶替章节 [param ch_id] 的预设图，调 [param fn]，交还原章节资源。返回 fn 的结果
static func with_map(ch_id: String, map: Dictionary, fn: Callable) -> Variant:
	var path := ContentPaths.asset_file("chapters", ch_id)
	var orig := load(path) as ChapterDef
	if orig == null:
		return null
	DirAccess.make_dir_recursive_absolute(TMP)
	var file := "%s/%s_%d.json" % [TMP, ch_id, Time.get_ticks_usec()]
	var fa := FileAccess.open(file, FileAccess.WRITE)
	fa.store_string(JSON.stringify(map))
	fa.close()
	var dup := orig.duplicate(true) as ChapterDef
	dup.map_source.preset_path = file
	dup.take_over_path(path)
	var out: Variant = fn.call()
	orig.take_over_path(path)
	DirAccess.remove_absolute(file)
	return out


static func map_of(ch_id: String) -> Dictionary:
	var ch := ContentPaths.load_asset("chapters", ch_id) as ChapterDef
	return SA._map_dict(ch).duplicate(true)


## 这张图过不过开局那道通用校验（不 push_error）：过不了的图整局走开不了局
static func map_check(map: Dictionary) -> Dictionary:
	var g := MapGraph.from_dict(map)
	var v := MapValidation.new()
	MapGenerator.validate_common(g, v)
	return {"ok": v.ok(), "text": v.to_text() if not v.ok() else ""}


# ---- 静态来源 ----

## 每个 id 的静态来源：[{at: "开局" / "预设套" / "点 N", field}]
static func sources(m: Dictionary, kit: Array = []) -> Dictionary:
	var out := {}
	var add := func(id: String, at: String, field: String) -> void:
		if not out.has(id):
			out[id] = []
		(out[id] as Array).append({"at": at, "field": field})
	var ch := ContentPaths.load_asset("chapters", String(m.get("chapter", ""))) as ChapterDef
	if ch == null:
		return out
	for id in ch.starting_items:
		add.call(String(id), "开局", "starting_items")
	for id in kit:
		add.call(String(id), "预设套", "kit")
	for n in SA._map_dict(ch).get("nodes", []):
		var c: Dictionary = n.get("content", {})
		var at := "点 %d" % int(n["id"])
		for e in c.get("items", []):
			add.call(String(e["id"]), at, "items")
		for id in c.get("guaranteed_drops", []):
			add.call(String(id), at, "guaranteed_drops")
		for r in c.get("search_finds", []):
			for id in r:
				add.call(String(id), at, "search_finds")
		for id in c.get(ShopSession.FIXED_KEY, []):
			add.call(String(id), at, ShopSession.FIXED_KEY)
		if c.get("encounter", null) is Dictionary:
			for id in SA.content_ids(c["encounter"]):
				add.call(String(id), at, "encounter")
	return out


# ---- 复走 ----

static func _boxes(s: RunState) -> Array:
	var out: Array = [["board", s.board], ["storage", s.storage], ["pending", s.pending_loot]]
	if s.events.current_search != null:
		out.append(["search", s.events.current_search.haul()])
	if s.events.current_shop != null:
		out.append(["shop", s.events.current_shop.board])
	return out


static func _see(s: RunState, st: Dictionary, action: String) -> void:
	var here := s.travel.current_id if s.travel != null else -1
	for pair in _boxes(s):
		if pair[1] == null:
			continue
		for inst in (pair[1] as ItemContainer).items():
			var id := String((inst as ItemInstance).def.id)
			st["log"][id] = true
			if not (st["first"] as Dictionary).has(id):
				st["first"][id] = {"seed": st["seed"], "node": here, "action": action, "box": pair[0], "step": st["steps"]}


## 照原 _settle 复走，每做一件事都标上动作
## [param why]：是什么让眼下这一屏出来的（start = 开局，arrive = 刚走到这个点）
static func _settle(s: RunState, st: Dictionary, why: String) -> int:
	var acted := 0
	var last := why
	for _k in SA.MAX_ACTIONS:
		if s.is_over():
			break
		_see(s, st, last)
		var ev := s.events
		if ev.current_search != null and ev.current_search.active:
			last = "search"
			if ev.current_search.can_search():
				ev.current_search.search()
			else:
				ev.pause_search()
		elif ev.pending_event() != null:
			last = "event"
			var picked := -1
			for i in ev.pending_event().options.size():
				if bool(ev.option_state(i)["ok"]):
					picked = i
					break
			if picked < 0 or not ev.choose(picked):
				st["stalls"].append({"node": s.travel.current_id, "why": "event_no_option"})
				break
		elif ev.pending_battle_node() != null:
			last = "battle"
			if not ev.start_pending_battle():
				st["stalls"].append({"node": s.travel.current_id, "why": "battle_refused"})
				break
		elif ev.current_shop != null:
			last = "shop"
			ev.current_shop.leave()
		elif s.pending_loot != null:
			last = "loot"
			s.take_all_loot()
			if s.pending_loot != null:
				s.discard_loot()
		else:
			break
		acted += 1
	_see(s, st, last)
	st["actions"] = int(st["actions"]) + acted
	return acted


## 照原 walk 复走一局。返回 {log（同原 walk）, first, visited, unvisited, unvisited_items, end, extracted, stalls, steps, actions}
static func walk(m: Dictionary, p_seed: int, d: Dictionary, kit: Array[StringName] = []) -> Dictionary:
	var st := {"seed": p_seed, "log": {}, "first": {}, "stalls": [], "steps": 0, "actions": 0}
	var ch := ContentPaths.load_asset("chapters", String(m.get("chapter", ""))) as ChapterDef
	var who := ContentPaths.load_asset("characters", String(m.get("character", ""))) as CharacterDef
	var s := RunState.start(ch, p_seed, d["items"], d["enemies"], d["sets"], kit, RunBuffs.load_all(), [] as Array[StringName], who)
	if s == null:
		return {"log": {}, "first": {}, "visited": [], "unvisited": [], "unvisited_items": {}, "end": "start_failed", "extracted": false,
			"stalls": [], "steps": 0, "actions": 0}
	s.event_defs = EventPlacer.load_all()
	if s.travel.current_id < 0:
		s.pick_spawn(s.map.entry_ids[0])
	var visited := {s.travel.current_id: true}
	_settle(s, st, "start")
	var ids := s.map.node_ids()
	ids.sort()
	var exits: Array[int] = []
	var failed: Array = []
	for id in ids:
		if s.map.get_node(id).type == &"extract":
			exits.append(id)
			continue
		for step in SA._path(s.map, s.travel.current_id, id):
			if s.is_over() or not s.step_to(step):
				if not s.is_over():
					failed.append(step)
				break
			st["steps"] = int(st["steps"]) + 1
			visited[step] = true
			_settle(s, st, "arrive")
	var extracted := false
	for id in exits:
		if s.is_over():
			break
		for step in SA._path(s.map, s.travel.current_id, id):
			if s.is_over() or not s.step_to(step):
				break
			st["steps"] = int(st["steps"]) + 1
			visited[step] = true
			_settle(s, st, "arrive")
		if s.try_extract():
			extracted = true
	var end := "extracted" if extracted else ("over" if s.is_over() else "stopped")
	var unvisited: Array = []
	var un_items := {}
	for id in ids:
		if visited.has(id):
			continue
		unvisited.append(id)
		var c: Dictionary = s.map.get_node(id).content
		var got := SA.content_ids(c)
		if not got.is_empty():
			un_items[id] = got
	var outcome := String(s.end_reason) if s.is_over() else ""
	s.dispose()
	var vis := visited.keys()
	vis.sort()
	return {"log": st["log"], "first": st["first"], "visited": vis, "unvisited": unvisited, "unvisited_items": un_items, "end": end,
		"extracted": extracted, "reason": outcome, "stalls": st["stalls"], "step_failed": failed, "steps": st["steps"], "actions": st["actions"]}


## 一个开局入口一组种子：原 walk 与复走逐种子对照，清单外的 id 给第一处来源
static func audit(m: Dictionary, seeds: Array, d: Dictionary, kit: Array[StringName] = []) -> Dictionary:
	var allowed := SA._strs(m.get("allowed_item_ids", []))
	var rows: Array = []
	var seen := {}
	for sd in seeds:
		var orig := SA.walk(m, int(sd), d["items"], d["enemies"], d["sets"], kit)
		var mine := walk(m, int(sd), d, kit)
		var ok := orig.keys()
		ok.sort()
		var mk: Array = (mine["log"] as Dictionary).keys()
		mk.sort()
		var outside: Array = []
		for id in mk:
			seen[id] = true
			if not allowed.has(String(id)):
				outside.append({"id": id, "first": mine["first"][id]})
		rows.append({"seed": int(sd), "same": ok == mk, "orig": ok, "mine": mine, "outside": outside,
			"passed": outside.is_empty() and (mine["unvisited"] as Array).is_empty() and String(mine["end"]) != "start_failed"})
	var src := sources(m, kit)
	var static_ids: Array = src.keys()
	static_ids.sort()
	var seen_ids := seen.keys()
	seen_ids.sort()
	return {"rows": rows, "static_ids": static_ids, "seen_ids": seen_ids,
		"static_only": static_ids.filter(func(x: String) -> bool: return not seen.has(x)),
		"seen_only": seen_ids.filter(func(x: String) -> bool: return not src.has(x)),
		"problems": SA.check_static(m, d["items"], d["enemies"], d["recipes"], d["events"], kit)}


## 全套。开关关 / 写坏：只回原 check_static 的问题表
static func look(m: Dictionary, seeds: Array, d: Dictionary, kit: Array[StringName] = [], sw: Variant = {}) -> Dictionary:
	var why := Mod358Config.from(sw).why()
	if why != "":
		return {"why": why, "problems": SA.check_static(m, d["items"], d["enemies"], d["recipes"], d["events"], kit)}
	var a := audit(m, seeds, d, kit)
	a["why"] = ""
	a["claim"] = "未走到的点不算通过；静态可用不等于沿途遇到"
	a["reference_only"] = true
	return a
