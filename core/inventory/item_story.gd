## ITEM-STORY-01「三道刻痕」：一件装备自己的经历 —— 在哪里得到、最出彩的一场、怎么带回来的。
## 只有武器、盾、防具、饰物记；跟着那一件的 [member ItemInstance.state] 走（同名两件各记各的），不改价值与属性。
## 每一项都只在有可靠来源时才写，没有的不补、不猜：
##   from  怎么来的（见 [constant FROM_RUN] / [constant FROM_CAMP]）
##   map   在哪张图得到（章节 id；营地得到的没有）
##   best  [哪种数, 多少, 对手 id]
##   back  上一次怎么回来的（见 [constant BACK]）
class_name ItemStory
extends RefCounted

const KEY := "story"

const FORGE := "forge"
const MARKET := "market"
const SHOP := "shop"
const CHEST := "chest"
const DIG := "dig"
const EVENT := "event"
## 来历记在 [StoryLedger] 自己账上的几种
const LEDGER: Array[String] = [CHEST, DIG, EVENT]
const FROM_RUN: Array[String] = ["search", "loot", SHOP, "craft", "bet", CHEST, DIG, EVENT]
const FROM_CAMP: Array[String] = [FORGE, MARKET]

const DAMAGE := "damage"
const BLOCK := "block"
const ARMOR := "armor"

const EXTRACTED := "extracted"
const ENTRUSTED := "entrusted"
const SACRIFICED := "sacrificed"
const TUCKED := "tucked"     # TECH-NEW-01：夹层带回来的
const BACK: Array[String] = [EXTRACTED, ENTRUSTED, SACRIFICED]


static func tracks(def: ItemDef) -> bool:
	if def == null or def.is_bag or def.is_token() or def.is_ticket():
		return false
	return def.tags.has(&"weapon") or def.tags.has(&"shield") or def.tags.has(&"armor") or def.tags.has(&"trinket")


## 这一件拿哪种数比高低；空 = 没有（饰物）
static func measure(def: ItemDef) -> String:
	if not tracks(def):
		return ""
	if def.tags.has(&"weapon"):
		return DAMAGE
	if def.tags.has(&"shield"):
		return BLOCK
	return ARMOR if def.tags.has(&"armor") else ""


static func of(inst: ItemInstance) -> Dictionary:
	if inst == null or not (inst.state.get(KEY, null) is Dictionary):
		return {}
	return inst.state[KEY]


## 新得的一件：从头记
static func begin(inst: ItemInstance, from: String, map: String = "") -> void:
	if inst == null or not tracks(inst.def):
		return
	var story := {"from": from}
	if map != "":
		story["map"] = map
	inst.state[KEY] = story


## 这一场的数比记着的高才换
static func offer_best(inst: ItemInstance, best: Array) -> void:
	if inst == null or best.size() != 3 or String(best[0]) != measure(inst.def) or String(best[0]) == "" or int(best[1]) <= 0:
		return
	var story := of(inst)
	if not higher(story.get("best", []), best):
		return
	story["best"] = best.duplicate()
	inst.state[KEY] = story


static func higher(old: Array, new: Array) -> bool:
	return old.size() != 3 or int(new[1]) > int(old[1])


## 这一趟怎么回来的；空 = 没回来（留在外面），旧的那句不能再写着
static func set_back(inst: ItemInstance, how: String) -> void:
	if inst == null or not tracks(inst.def):
		return
	var story := of(inst)
	if how != "":
		story["back"] = how
		inst.state[KEY] = story
	elif story.has("back"):
		story.erase("back")
		if story.is_empty():
			inst.state.erase(KEY)


static func forget(inst: ItemInstance) -> void:
	if inst != null:
		inst.state.erase(KEY)


## 除了经历还有没有别的状态（带货预案、快速出发拿「有没有状态」判断是不是一件普通的东西）
static func is_plain(state: Dictionary) -> bool:
	return state.is_empty() or (state.size() == 1 and state.has(KEY))


## 存档读回来：数字还原成整数；读不懂的整份或那一项拿掉
static func normalize_state(state: Dictionary) -> void:
	if not state.has(KEY):
		return
	var raw: Variant = state[KEY]
	var story := {}
	if raw is Dictionary:
		var from := String((raw as Dictionary).get("from", "")) if (raw as Dictionary).get("from", "") is String else ""
		if FROM_RUN.has(from) or FROM_CAMP.has(from):
			story["from"] = from
			if (raw as Dictionary).get("map", null) is String:
				story["map"] = raw["map"]
		var best := clean_best((raw as Dictionary).get("best", null))
		if not best.is_empty():
			story["best"] = best
		if (raw as Dictionary).get("back", null) is String and BACK.has(raw["back"]):
			story["back"] = raw["back"]
	if story.is_empty():
		state.erase(KEY)
	else:
		state[KEY] = story


static func clean_best(raw: Variant) -> Array:
	if not (raw is Array) or (raw as Array).size() != 3 or not (raw[0] is String) or not (raw[1] is int or raw[1] is float) or not (raw[2] is String):
		return []
	if not [DAMAGE, BLOCK, ARMOR].has(raw[0]) or int(raw[1]) <= 0:
		return []
	return [raw[0], int(raw[1]), raw[2]]
