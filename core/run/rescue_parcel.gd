## SCENE-01 救援短链（P09 第四节、Q39）：求援处拿一件占两格的包裹，带到安全点交掉，换一件普通材料。
## 只在魔法废墟的正式新局里、别的特殊目标都没中时占掉普通商队那个位置（12%）；不接、绕开都没有代价。
## 账在 [member RunState.scene]：{"kind": "rescue", "from", "to", "item", "state": open / carried / done, "uid": 包裹编号}。
## 交货只认棋盘上那一件原物；弄丢了不补发，也没有别的罚
class_name RescueParcel
extends RefCounted

const KIND := "rescue"
const PARCEL := &"rescue_parcel"
const CHANCE := 12

const OPEN := "open"
const CARRIED := "carried"
const DONE := "done"

const TEXT := {
	"from": {"zh": "求援 · 包裹占两格，送到安全点换%s", "en": "Call for help · 2-cell parcel, deliver it for %s"},
	"to": {"zh": "安全点 · 收救援包裹", "en": "Safe point · Takes the parcel"},
	"to_now": {"zh": "包裹送到这里 · 换%s", "en": "Deliver the parcel here · Get %s"},
	"take": {"zh": "带上包裹（占两格）", "en": "Take the parcel (2 cells)"},
	"give": {"zh": "交出包裹，换%s", "en": "Hand over the parcel for %s"},
	"took": {"zh": "带上了救援包裹，送到标着的安全点", "en": "Parcel taken. Bring it to the marked safe point"},
	"x_room": {"zh": "背包里没有连着的两格", "en": "No two adjacent cells free in the pack"},
	"x_board": {"zh": "包裹要放在背包里才能交", "en": "The parcel must be in your pack to hand it over"},
	"x_lost": {"zh": "包裹不在了", "en": "The parcel is gone"},
	"x_here": {"zh": "现在做不了", "en": "Can't do that now"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key]) if TEXT.has(key) else key


static func on(run: RunState) -> bool:
	return run != null and String(run.scene.get("kind", "")) == KIND


## 选点：普通商队那个休息点作安全点，另挑一个普通搜索点求援。走得到、来得及免费撤离，绕开两处也能免费撤离，才替掉商队
static func offer(run: RunState) -> void:
	if not run.scene.is_empty() or run.chapter == null or run.chapter.id != &"free_mode" \
			or not run.library.is_empty() or not run.race.is_empty() or not run.locked_store.is_empty() \
			or run.items == null or run.items.get_def(PARCEL) == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("q39-rescue:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= CHANCE:
		return
	var to := -1
	var exits: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.content.has("eve"):
			return
		if n.type == &"extract" and NodeEvents.effective_type(n) == n.type and PaidExtracts.fee_of(n) == 0:
			exits.append(id)
		if n.content.has("caravan_until"):
			if to >= 0 or not CaravanStop.ordinary(n):
				return
			to = id
	var pool := InvertedLibrary._materials(run)
	var helps := search_sites(run)
	if to < 0 or exits.is_empty() or pool.is_empty() or helps.is_empty():
		return
	var start := run.travel.current_id
	var offset := rng.randi_range(0, helps.size() - 1)
	for i in helps.size():
		var from: int = helps[(i + offset) % helps.size()]
		var way := LockedStore._path(run, start, [from], [to])
		var leg := LockedStore._path(run, from, [to], [])
		if way.is_empty() or leg.is_empty():
			continue
		way.append_array(leg.slice(1))
		if LockedStore._escape(run, way, exits, []).is_empty() or LockedStore._escape(run, [start], exits, [from, to]).is_empty():
			continue
		run.map.get_node(to).content.erase("caravan_until")
		run.scene = {"kind": KIND, "from": from, "to": to, "item": pool[rng.randi_range(0, pool.size() - 1)], "state": OPEN, "uid": -1}
		return


## 能放特殊事件的普通搜索点：不是出生、目标、守卫、站台，没踩过
static func search_sites(run: RunState) -> Array[int]:
	var out: Array[int] = []
	var guards := GuardianRack._guard_ids(run)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"search" and not n.is_visited() and InvertedLibrary._ordinary(n) and not id in run.map.entry_ids \
				and not id in run.map.goal_ids and not guards.has(id) and id != run.travel.current_id \
				and not id in [run.magus_lamp_node, run.guardian_rack_node, run.clock_vent_node, run.hourglass_station_node]:
			out.append(id)
	return out


## 人站在 [param id] 上，手头没有没了结的事
static func idle_at(run: RunState, id: int) -> bool:
	var ev := run.events
	return run.phase == RunState.Phase.ON_MAP and not run.is_over() and run.travel.current_id == id and not run.travel.is_holding() \
		and not run.has_held_after_hunter() and run.pending_loot == null and ev.pending.is_empty() and ev.held_option.is_empty() \
		and ev.pending_battle.is_empty() and ev.pending_ransom.is_empty() and ev.current_search == null and ev.current_shop == null


## 现在能做哪一样："take" / "give" / ""（只看站的地方，放不放得下按下去再说）
static func action(run: RunState) -> String:
	if not on(run):
		return ""
	if run.scene["state"] == OPEN and idle_at(run, int(run.scene["from"])):
		return "take"
	return "give" if run.scene["state"] == CARRIED and idle_at(run, int(run.scene["to"])) and not _gone(run) else ""


static func _gone(run: RunState) -> bool:
	return run.holder_of(int(run.scene["uid"])) == null


## 带上包裹：真放进棋盘。返回空串 = 拿到了；放不下什么都不变
static func take(run: RunState) -> String:
	if action(run) != "take":
		return "x_here"
	var inst := ItemInstance.create(run.items.get_def(PARCEL))
	run.board.begin_batch()     # 账先记好再放：放上去的通知发出来时，读到的已经是「带着」
	run.scene["state"] = CARRIED
	run.scene["uid"] = inst.uid
	run.record_source(inst, KIND)
	var placed := run.board.try_add(inst, true)
	if not placed:
		run.scene["state"] = OPEN
		run.scene["uid"] = -1
		run.item_sources.erase(str(inst.uid))
	run.board.end_batch()
	return "" if placed else "x_room"


## 交货：棋盘上那一件原物换一份待拾取的材料，只有一次
static func give(run: RunState) -> String:
	if action(run) != "give":
		return "x_lost" if on(run) and run.scene["state"] == CARRIED and _gone(run) else "x_here"
	var inst := run.board.get_item(int(run.scene["uid"]))
	if inst == null or inst.def.id != PARCEL:
		return "x_board"
	var box := reward_box(run, KIND)
	if box == null:
		return "x_here"
	run.board.begin_batch()
	run.scene["state"] = DONE
	run.board.remove(inst.uid)
	run._offer_loot(box)
	run.board.end_batch()
	return ""


## 一件说好的材料装进待拾取的箱子（失火的神坛救物资也用）
static func reward_box(run: RunState, source: String) -> GridInventory:
	var def := run.items.get_def(StringName(String(run.scene["item"])))
	if def == null:
		return null
	var item := ItemInstance.create(def)
	var box := GridInventory.new(Vector2i(6, 4), 0, false)
	if not box.try_add(item, true):
		return null
	run.record_source(item, source)
	return box


static func item_name(run: RunState) -> String:
	var def := run.items.get_def(StringName(String(run.scene.get("item", "")))) if run.items != null else null
	return Names.of(def) if def != null else ""


## 地图上的字：点 → 一行
static func labels(run: RunState) -> Dictionary:
	if not on(run) or run.scene["state"] == DONE:
		return {}
	var item := item_name(run)
	if run.scene["state"] == CARRIED:
		return {} if _gone(run) else {int(run.scene["to"]): tx("to_now") % item}
	return {int(run.scene["from"]): tx("from") % item, int(run.scene["to"]): tx("to")}


## 读档：两种特殊事件共用。认不出的整条丢掉（没有这件事），不碰别的东西
static func read(run: RunState, raw: Variant) -> Dictionary:
	var d: Variant = MapGraph.normalize(raw)
	if not d is Dictionary or run.map == null or run.chapter == null or run.chapter.id != &"free_mode":
		return {}
	var shrine := String(d.get("kind", "")) == ShrineFire.KIND
	if not shrine and String(d.get("kind", "")) != KIND:
		return {}
	for key in (["at"] if shrine else ["from", "to", "uid"]):
		if not d.get(key) is int or (key != "uid" and not run.map.has_node(int(d[key]))):
			return {}
	if not String(d.get("state", "")) in ([ShrineFire.OPEN, ShrineFire.CONVERTED, ShrineFire.SAVED] if shrine else [OPEN, CARRIED, DONE]):
		return {}
	if not DisasterEve.allowed(StringName(String(d.get("item", "")))):
		return {}
	return (d as Dictionary).duplicate(true)
