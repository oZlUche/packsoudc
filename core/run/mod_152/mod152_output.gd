## MOD-152：战后两种输出（伤害统计、回放簿）分项写入的薄层（不改 GameFlow、Mod09Ledger、DamageStatsLog、RunReplays）。
##
## 接法：装上后，战斗中（还没结算，flow.result 为空）宿主对 progress.stats / progress.replay 的询问一律答「关」，
## 原 battle_finished 那段就不写这两项（宿主的事件号照样认领、回放屏照常）；本层排在宿主之后订同一信号，
## 用同一个事件号（`battle:<局>:<步>:<场次号>`），按原开关逐项调真实写点 GameFlow._record_damage / _record_replay。
## 结算时（flow.result 已有）不拦，局记录 RUN_RECORD 照原规则。
##
## 账按「存档位目录 / 局 / 场次」分条，每项四态：disabled（当时关着）、ok（写成且核过）、failed（明确失败）、
## pending（写之前先记，宿主写完核过才改 ok；中断后留着 = 结果待核）；还没轮到的记 todo。
## 账每改一次落盘到 `<存档位>/mod152/<局>.json`。续写 [method resume] 只补没写成的那项：
## pending 先核（落盘数比写前多 = 已写成，不重写），failed / todo 重写；disabled 永远不补。不重打、不重发奖励。
## 同一场次再来（重放、重发）不再写，只计次数。
class_name Mod152Output
extends RefCounted

const M := preload("res://core/run/mod_10/mod10_settle.gd")

const STATS := "stats"
const REPLAY := "replay"
const ITEMS: Array[String] = [STATS, REPLAY]
const STEP_OF := {STATS: M.DAMAGE_STATS, REPLAY: M.REPLAY}
const KEY_OF := {STATS: M.KEY_STATS, REPLAY: M.KEY_REPLAY}

const DISABLED := "disabled"
const OK := "ok"
const FAILED := "failed"
const PENDING := "pending"
const TODO := "todo"

const DIR_NAME := "mod152"

var flow: GameFlow = null
## 场次号 -> {save, run, fight, items: {stats|replay: {state, why, before, path, empty}}, again}
var book: Dictionary = {}
## 失败注入：项 -> fail（不调宿主，记失败）| crash（记待核后中断）| crash_after（宿主写完、核前中断）
var inject: Dictionary = {}
var _orig: Callable = Callable()
var _wrap: Callable = Callable()
var _hold: Dictionary = {}     # 场次号 -> {run, node, r, won, last}（只在内存：读档后没有，续写答 no_source）
var _pass := false


#region 装
func install(f: GameFlow) -> void:
	flow = f
	if flow == null or _wrap.is_valid():
		return
	_orig = flow.settle_switch
	_wrap = _switch
	flow.settle_switch = _wrap


func uninstall() -> void:
	if flow != null and _wrap.is_valid() and flow.settle_switch == _wrap:
		flow.settle_switch = _orig
	_wrap = Callable()
	detach()


## 接到当前这一局的 battle_finished（开局 / 读档之后调；排在宿主那一段之后）。读回这一局已有的账
func attach() -> void:
	if flow == null or flow.run == null or flow.run.events == null:
		return
	if not flow.run.events.battle_finished.is_connected(_on_battle):
		flow.run.events.battle_finished.connect(_on_battle)
	load_book()


func detach() -> void:
	if flow != null and flow.run != null and flow.run.events != null and flow.run.events.battle_finished.is_connected(_on_battle):
		flow.run.events.battle_finished.disconnect(_on_battle)


func _switch(key: String) -> Variant:
	if not _pass and flow != null and flow.result == null and (key == M.KEY_STATS or key == M.KEY_REPLAY):
		return false     # 战斗中这两项由本层写
	if _orig.is_valid():
		return _orig.call(key)
	flow.settle_switch = Callable()
	var v := flow.settle_on(key)
	flow.settle_switch = _wrap
	return v


## 这一项按原规则开不开（宿主的原开关，不经本层拦截）
func enabled(item: String) -> bool:
	_pass = true
	var on := flow != null and flow.settle_runs(String(STEP_OF[item]))
	_pass = false
	return on
#endregion


#region 读
func slot_dir() -> String:
	return "%s/%d" % [flow.slots.root, flow.slot] if flow != null and flow.slots != null else ""


func book_path(run_id: String = "") -> String:
	var rid := run_id if run_id != "" else (flow.run.run_id if flow != null and flow.run != null else "")
	var sd := slot_dir()
	return "" if sd == "" or rid == "" else "%s/%s/%s.json" % [sd, DIR_NAME, rid]


static func fight_id(run: RunState) -> String:
	return Mod09Ledger.battle_id(run.run_id, run.travel.history.size() if run.travel != null else 0) + ":" + str(run.events.last_battle.get("battle_id", ""))


func state_of(fight: String, item: String) -> String:
	var e: Dictionary = book.get(fight, {})
	return String(((e.get("items", {}) as Dictionary).get(item, {}) as Dictionary).get("state", ""))


## 宿主落盘数：统计文件里的条数 / 回放簿里的文件数
func landed(item: String, run_id: String = "") -> int:
	var rid := run_id if run_id != "" else flow.run.run_id
	if item == STATS:
		return (DamageStatsLog.read(DamageStatsLog.path_of(slot_dir(), rid)).get("battles", []) as Array).size()
	return RunReplays.count(RunReplays.dir_of(slot_dir(), rid))
#endregion


#region 写
func _on_battle(node: MapNode, r: BattleResult, won: bool) -> void:
	var run := flow.run
	if run == null:
		return
	var fight := fight_id(run)
	if book.has(fight):
		book[fight]["again"] = int(book[fight].get("again", 0)) + 1     # 重放 / 重发：不再写
		save_book()
		return
	if slot_dir() == "":
		return     # 没有存档位（沙盒）：宿主原样也不写
	var items := {}
	for item in ITEMS:
		items[item] = {"state": TODO if enabled(item) else DISABLED, "why": "" if enabled(item) else "off"}
	book[fight] = {"save": slot_dir(), "run": run.run_id, "fight": fight, "items": items, "again": 0}
	_hold[fight] = {"run": run, "node": node, "r": r, "won": won, "last": run.events.last_battle.duplicate()}
	save_book()
	_work(fight)
	_patch_screen(fight)


## 续写：只补没写成的那项。返回 {fight, why, items: {项: 态}}
func resume(fight: String) -> Dictionary:
	if not book.has(fight):
		return {"fight": fight, "why": "unknown", "items": {}}
	var e: Dictionary = book[fight]
	var need := false
	for item in ITEMS:
		var st := String(e["items"][item]["state"])
		if st == TODO or st == FAILED or st == PENDING:
			need = true
	if not need:
		return {"fight": fight, "why": "nothing", "items": _states(fight)}
	if not _hold.has(fight):
		return {"fight": fight, "why": "no_source", "items": _states(fight)}
	_work(fight)
	_patch_screen(fight)
	return {"fight": fight, "why": "", "items": _states(fight)}


func _states(fight: String) -> Dictionary:
	var out := {}
	for item in ITEMS:
		out[item] = state_of(fight, item)
	return out


func _work(fight: String) -> void:
	var e: Dictionary = book[fight]
	var h: Dictionary = _hold[fight]
	for item in ITEMS:
		var row: Dictionary = e["items"][item]
		var st := String(row["state"])
		if st == DISABLED or st == OK:
			continue
		if st == PENDING:
			if landed(item, String(e["run"])) > int(row.get("before", 0)):
				row["state"] = OK     # 中断前已经写成：核过，不重写
				row["why"] = "verified"
				save_book()
				continue
		var mode := String(inject.get(item, ""))
		if mode == "fail":
			row["state"] = FAILED
			row["why"] = "injected"
			save_book()
			continue
		row["before"] = landed(item, String(e["run"]))
		row["state"] = PENDING
		row["why"] = ""
		save_book()
		if mode == "crash":
			return     # 中断：写之前就停了（这一项和后面的都留着）
		var path := _write(item, h)
		if mode == "crash_after":
			return     # 中断：宿主写完了，核之前停了
		var now := landed(item, String(e["run"]))
		var empty := (h["r"] as BattleResult) == null or (h["r"] as BattleResult).log.is_empty()
		if now > int(row["before"]) or empty:
			row["state"] = OK
			row["empty"] = empty     # 没有伤害事件：宿主原规则不写，算写成
			if item == REPLAY and path != "":
				row["path"] = path
		else:
			row["state"] = FAILED
			row["why"] = "not_landed"
		save_book()


## 调真实写点一次（宿主读 last_battle：续写时临时换回那一场的，写完还原）
func _write(item: String, h: Dictionary) -> String:
	var run: RunState = h["run"]
	var keep: Dictionary = run.events.last_battle
	run.events.last_battle = h["last"]
	var path := ""
	if item == STATS:
		flow._record_damage(run, h["node"], h["r"], bool(h["won"]))
	else:
		path = flow._record_replay(run, h["node"], h["r"], bool(h["won"]))
	run.events.last_battle = keep
	return path


## 回放屏要的路径：宿主那段推进队里的那一屏（或已经在看的那一屏）补上
func _patch_screen(fight: String) -> void:
	var path := String((book[fight]["items"][REPLAY] as Dictionary).get("path", ""))
	if path == "":
		return
	var bid := str(_hold[fight]["last"].get("battle_id", ""))
	for entry in flow._queue:
		if int(entry.get("screen", -1)) == GameFlow.Screen.BATTLE and str(entry.get("battle_id", "")) == bid and String(entry.get("replay_path", "")) == "":
			entry["replay_path"] = path
	if flow.screen == GameFlow.Screen.BATTLE and str(flow.last_payload.get("battle_id", "")) == bid and String(flow.last_payload.get("replay_path", "")) == "":
		flow.last_payload["replay_path"] = path
#endregion


#region 落盘
func save_book() -> void:
	var path := book_path()
	if path == "":
		return
	var mine := {}
	for fight in book:
		if String(book[fight]["run"]) == flow.run.run_id:
			mine[fight] = book[fight]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"version": 1, "fights": mine}, "\t", true))
		f.close()


func load_book() -> void:
	var path := book_path()
	if path == "" or not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return
	var fights: Variant = (parsed as Dictionary).get("fights", {})
	if not fights is Dictionary:
		return
	for fight in fights:
		if not book.has(fight):
			var e: Dictionary = (fights[fight] as Dictionary).duplicate(true)
			e["again"] = int(e.get("again", 0))
			for item in ITEMS:
				var row: Dictionary = e["items"][item]
				if row.has("before"):
					row["before"] = int(row["before"])
			book[fight] = e
#endregion
