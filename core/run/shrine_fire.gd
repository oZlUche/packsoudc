## SCENE-01 神坛失火（P09 第四节、Q41 特殊局面）：路上一处失火的神坛，二选一 —— 提前用掉这一趟的改信，或者救下一件材料。
## 占的是灾变前夜那一次 12%：中了之后失火 20、灾变 35 里抽一个；改不了信、路走不通、没有材料就照旧是灾变前夜。
## 账在 [member RunState.scene]：{"kind": "shrine", "at", "item", "state": open / converted / saved}
class_name ShrineFire
extends RefCounted

const KIND := "shrine"
const WEIGHT := 20
const EVE_WEIGHT := 35

const OPEN := "open"
const CONVERTED := "converted"
const SAVED := "saved"

const TEXT := {
	"tag": {"zh": "神坛失火 · 提前改信，或救下%s", "en": "Burning altar · Convert early, or save %s"},
	"tag_save": {"zh": "神坛失火 · 救下%s", "en": "Burning altar · Save %s"},
	"key": {"zh": "失火的神坛", "en": "Burning altar"},
	"title": {"zh": "失火的神坛 · 只能做一样", "en": "Burning altar · One choice only"},
	"follow": {"zh": "改奉%s", "en": "Follow %s"},
	"lose": {"zh": "%s的牌拿掉 %d 张，从新神的牌里重选同样多次", "en": "%s: lose %d card(s), redraw as many from the new god"},
	"lose_none": {"zh": "%s的牌还没选过，没有牌会拿掉", "en": "No %s cards taken yet; none are lost"},
	"used_up": {"zh": "改信每趟一次，改了就救不下%s，后面的神坛也不能再改", "en": "One conversion per run: %s burns, and later altars can't convert you again"},
	"save": {"zh": "救下%s，改信留着", "en": "Save %s and keep your conversion"},
	"cancel": {"zh": "先不动", "en": "Leave it"},
	"x_here": {"zh": "现在做不了", "en": "Can't do that now"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key]) if TEXT.has(key) else key


static func on(run: RunState) -> bool:
	return run != null and String(run.scene.get("kind", "")) == KIND


## 灾变前夜那一次中了之后问一句：这一局改成神坛失火吗。返回 true = 改了（[param stop] 商队的位置照样让出来）
static func take_over(run: RunState, stop: MapNode, exits: Array[int]) -> bool:
	if not run.store_enabled or run.chapter == null or run.chapter.id != &"free_mode" or not run.scene.is_empty() or not _can_convert(run):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("shrine-fire:%d" % run.run_seed)
	if rng.randi_range(0, WEIGHT + EVE_WEIGHT - 1) >= WEIGHT:
		return false
	var pool := InvertedLibrary._materials(run)
	var sites := RescueParcel.search_sites(run)
	var altars: Array[int] = []
	for id in run.map.node_ids():
		if NodeEvents.effective_type(run.map.get_node(id)) == &"rest":
			altars.append(id)
	if pool.is_empty() or sites.is_empty() or altars.is_empty():
		return false
	var start := run.travel.current_id
	var offset := rng.randi_range(0, sites.size() - 1)
	for i in sites.size():
		var at: int = sites[(i + offset) % sites.size()]
		var way := LockedStore._path(run, start, [at], altars)     # 先到这里，路上不经过普通神坛
		var leg := LockedStore._path(run, at, altars, [])
		if way.is_empty() or leg.is_empty():
			continue
		way.append_array(leg.slice(1))
		if LockedStore._escape(run, way, exits, []).is_empty() or LockedStore._escape(run, [start], exits, [at]).is_empty():
			continue
		stop.content.erase("caravan_until")
		run.scene = {"kind": KIND, "at": at, "item": pool[rng.randi_range(0, pool.size() - 1)], "state": OPEN}
		return true
	return false


## 这一局改得了信吗。站上出生点时神还没奉上（[method GameFlow.begin] 随后才奉），看带来的那一位 [member RunState.starting_faith]
static func _can_convert(run: RunState) -> bool:
	var altar := AltarModule.of(run)
	var lv := LevelModule.of(run)
	return altar != null and not altar.paused and lv != null and not lv.paused and run.faith_convert and not run.faith_converted \
		and run.starting_faith != &"" and run.faith_temples.any(func(g: StringName) -> bool: return g != run.starting_faith)


static func ready(run: RunState) -> bool:
	return on(run) and run.scene["state"] == OPEN and RescueParcel.idle_at(run, int(run.scene["at"]))


## 现在能改奉哪几位（途中在别处改过信了 = 空，只剩救物资）
static func gods(run: RunState) -> Array[StringName]:
	var altar := AltarModule.of(run)
	return altar.convert_targets() if altar != null and altar.convert_refusal() == "" else [] as Array[StringName]


## 提前改信：和普通神坛同一条路，用掉这一趟唯一一次；材料没了。返回空串 = 改了
static func convert_to(run: RunState, god: StringName) -> String:
	if not ready(run) or not gods(run).has(god):
		return "x_here"
	run.scene["state"] = CONVERTED     # 先记账：改信的通知发出来时，这一处已经选过了
	if AltarModule.of(run).convert_faith(god) == "":
		run.scene["state"] = OPEN
		return "x_here"
	return ""


## 救下材料：一份待拾取，改信的次数不动
static func save_goods(run: RunState) -> String:
	if not ready(run):
		return "x_here"
	var box := RescueParcel.reward_box(run, KIND)
	if box == null:
		return "x_here"
	run.scene["state"] = SAVED
	run._offer_loot(box)
	return ""


static func labels(run: RunState) -> Dictionary:
	if not on(run) or run.scene["state"] != OPEN:
		return {}
	return {int(run.scene["at"]): tx("tag_save" if run.faith_converted else "tag") % RescueParcel.item_name(run)}
