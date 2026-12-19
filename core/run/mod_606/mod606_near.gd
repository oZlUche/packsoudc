## MOD-606 亲近自然：进一个点该不该加、加多少（按宿主同样的判法）、此刻攒了多少、编出来的生命上限。只读。
## 宿主：NatureCyclePerk.on_node_entered（加）、compile_into（开战编进生命上限）、settle（打完清掉）。
class_name Mod606Near
extends RefCounted

const NEAR := &"god_nature_near"
const NEAR_UP := &"god_nature_near_up"
const KEY := "nature_near"
const CALM: Array[StringName] = [&"event", &"search", &"shop", &"rest", &"random"]
const FIGHTS: Array[StringName] = [&"battle", &"elite", &"core"]

const WHY_TEXT := {
	"no_level": "没有等级模块",
	"no_node": "没有点",
	"not_first": "不是第一次进",
	"no_card": "没拿亲近自然",
	"not_calm": "名义类型不算非战斗",
	"fights": "揭开 / 改过后是战斗",
	"zero": "牌值为 0",
}


## 拿的是哪一张：none / near / near_up
static func card_of(lv: LevelModule) -> String:
	if lv == null or not lv.has_card(NEAR):
		return "none"
	return "near_up" if lv.has_card(NEAR_UP) else "near"


static func hp_of(lv: LevelModule) -> float:
	if lv == null or not lv.has_card(NEAR):
		return 0.0
	return lv.god_value(NEAR_UP if lv.has_card(NEAR_UP) else NEAR, "hp")


## 进 [param node] 这一下该加多少：{gain, why}（why 空 = 加）
static func expect(run: RunState, node: MapNode, first: bool) -> Dictionary:
	var lv := LevelModule.of(run) if run != null else null
	var why := ""
	if lv == null:
		why = "no_level"
	elif node == null:
		why = "no_node"
	elif not first:
		why = "not_first"
	elif not lv.has_card(NEAR):
		why = "no_card"
	elif not CALM.has(node.type):
		why = "not_calm"
	elif FIGHTS.has(NodeEvents.effective_type(node)):
		why = "fights"
	elif hp_of(lv) <= 0.0:
		why = "zero"
	return {"gain": hp_of(lv) if why == "" else 0.0, "why": why}


static func near(run: RunState) -> float:
	var lv := LevelModule.of(run) if run != null else null
	return float(lv.god_state.get(KEY, 0.0)) if lv != null else 0.0


static func has_key(run: RunState) -> bool:
	var lv := LevelModule.of(run) if run != null else null
	return lv != null and lv.god_state.has(KEY)


## 现在编一份玩家（战前屏的读数走的同一份编译）：生命上限
static func max_hp(run: RunState) -> int:
	var spec := run.hooks.player_spec() if run != null and run.hooks != null else null
	return spec.max_hp_int() if spec != null else -1


## 对照编译：临时拿掉攒的值编一份，马上放回（只读：god_state 前后一样）
static func max_hp_without(run: RunState) -> int:
	var lv := LevelModule.of(run)
	if lv == null or not lv.god_state.has(KEY):
		return max_hp(run)
	var keep: Variant = lv.god_state[KEY]
	lv.god_state.erase(KEY)
	var v := max_hp(run)
	lv.god_state[KEY] = keep
	return v


static func text(why: String) -> String:
	return String(WHY_TEXT.get(why, why)) if why != "" else "加"
