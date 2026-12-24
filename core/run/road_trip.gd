## DAILY-01：正走着的那一趟【今天的路】或【这周的路】（规则在 [SameRoad]）。
## 出发时把局外换成一份全新的、单独存盘的替身：这一趟里要记的（委托、成就、走过几趟）都落在替身上，主存档一个字不动。
## 结算时只往真的局外写三样：钱、那件稀有、木牌上的一行。替身随后丢掉。
class_name RoadTrip
extends RefCounted

## 记在图上的那一格：{kind, key}。跨过零点再读档，还是出发那天的路
const KEY := "same_road"
const SUFFIX := "_road"
## 看过的指引带过去，免得每天从头教一遍
const SEEN_FLAGS: Array[String] = ["guide_", "fuse_hint"]

var kind: StringName = &""
var key := ""
## 真的那一份：局外、两条路径、要不要护着上一份、记录器
var home: MetaState = null
var _run_path := ""
var _meta_path := ""
var _guard := false
var _recorder: CalibrationRecorder = null
## 结算完的这一行（结算页、回营的弹窗看它）：[method SameRoad.score] 的各项加 {kind, key, steps, size, bag, first, gold, rare, best}
var row: Dictionary = {}


#region 进出
static func path_of(path: String) -> String:
	return "%s%s.%s" % [path.get_basename(), SUFFIX, path.get_extension()]


## 有没有走到一半的
static func saved(flow: GameFlow) -> bool:
	return flow.road == null and RunSave.exists(path_of(flow.save_path))


## 换上替身。[param chapter] 给了 = 新出发；没给 = 接着走，替身从盘上读
static func enter(flow: GameFlow, plan: Dictionary = {}) -> RoadTrip:
	var t := RoadTrip.new()
	t.home = flow.meta
	t._run_path = flow.save_path
	t._meta_path = flow.meta_path
	t._guard = flow.prev_guard
	t._recorder = flow.recorder
	t.kind = plan.get("kind", &"")
	t.key = plan.get("key", "")
	flow.save_path = path_of(t._run_path)
	flow.meta_path = path_of(t._meta_path)
	flow.prev_guard = false
	flow.recorder = null
	var kept: MetaState = MetaSave.read(flow.items, flow.meta_path, flow.meta_rules, flow.tech_defs) if plan.is_empty() and MetaSave.exists(flow.meta_path) else null
	flow.meta = kept if kept != null else t._stand_in(flow, plan)
	return t


func _stand_in(flow: GameFlow, plan: Dictionary) -> MetaState:
	var m := GameFlow.new_meta(flow.meta_rules)
	for c in flow.tutorial_chapters():
		m.grant_unlock(c.hidden_by_unlock)
	if not plan.is_empty():
		m.grant_unlock(StringName("main:" + String(plan["chapter"])))
	m.coach_seen = home.coach_seen.duplicate()
	m.coach_done = home.coach_done.duplicate()
	m.briefing_seen = home.briefing_seen.duplicate()
	for f: Variant in home.flags:
		if SEEN_FLAGS.any(func(p: String) -> bool: return String(f).begins_with(p)):
			m.flags[f] = home.flags[f]
	return m


## 换回真的那一份
func leave(flow: GameFlow) -> void:
	flow.meta = home
	flow.save_path = _run_path
	flow.meta_path = _meta_path
	flow.prev_guard = _guard
	flow.recorder = _recorder
	Commissions.active = home.commissions     # 建替身时换成了替身那本
	flow.apply_item_locks()


func stamp(run: RunState) -> void:
	run.map.layout_meta[KEY] = {"kind": String(kind), "key": key}


## 读档接上：这一趟是哪天的
func read(run: RunState) -> void:
	var at: Dictionary = run.map.layout_meta.get(KEY, {})
	kind = StringName(String(at.get("kind", "")))
	key = String(at.get("key", ""))


## 这一位的替身文件（删档、开新档时一起挪走）
static func files(run_path: String, meta_path: String) -> Array[String]:
	return [path_of(run_path), path_of(meta_path)] as Array[String]
#endregion


#region 结算
## 分数和奖励写进真的局外、落盘，再删这一趟的档。写不成就留着，下次接着结
func settle(flow: GameFlow) -> void:
	var run := flow.run
	var result := flow.result
	var clock := CountdownModule.of(run)
	row = SameRoad.score(result, clock.left() if clock != null else 0, run.vitality.current if run.vitality != null else 0)
	row.merge({"steps": result.steps, "size": [run.board.size.x, run.board.size.y], "bag": SameRoad.snapshot(run.board)})
	if result.is_extracted():
		var before := int(SameRoad.best(home, kind, key).get("total", -1))
		var first := SameRoad.record(home, kind, key, row.duplicate(true))
		row["best"] = int(row["total"]) > before
		if first:
			row["gold"] = int(SameRoad.GOLD[kind])
			home.funds += int(SameRoad.GOLD[kind])
			var rare := flow.items.get_def(StringName(String(flow.road_plan(kind, key).get("rare", ""))))
			if rare != null:
				home.grant_lossless([rare])
				row["rare"] = String(rare.id)
				flow.road_gift = rare
	row.merge({"kind": kind, "key": key})
	if not flow.writable():
		return
	if MetaSave.write(home, _meta_path, _guard) == OK:
		_guard = false
		drop_files(flow.save_path, flow.meta_path)
	else:
		push_warning("RoadTrip：局外存档写不了，这一趟的档先留着")


static func drop_files(run_path: String, meta_path: String) -> void:
	RunSave.remove(run_path)
	MetaSave.remove(meta_path)
#endregion
