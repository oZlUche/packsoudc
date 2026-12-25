## FAIR-01 营地大集（docs/plans/2026-12-24-camp-fair.md）：隔 [constant GAP] 次出征，回营时门前来一次，下次出征就散。
## 六个摊子从 [constant STALLS] 里抽，每个一次一件事。
##
## 状态整份在 [member MetaState.fair]，没有的键就是没碰过：
## {"open": 开着, "n": 第几次, "due": 第几次出征回来时下一回开, "seed", "stalls": [六个], "last": [上一次的六个], "told": 告诉过玩家了, "done": {摊子: 结果},
##  "rings": {"laid": [[x, y]…]}, "lift": {"pack": 第几只, "moves", "rows": [[第几件, x, y, rot]…]},
##  "packs": {角色: {"size", "rows", "run_no"}}, "sugar": 还能甜几场, "coin": 1 贵 / -1 便宜}
## 后三样散场以后还留着。只改内存；付钱、存盘和存不上时整份退回去在 [method GameFlow.fair_step]
class_name CampFair
extends RefCounted

## 两回大集之间隔几次出征（作者 2026-12-24：原来的 10 次太少见，改成 4 到 6 次）
const GAP := Vector2i(4, 6)
## 以前的存档没记下一回：照原来的每 10 次推上一回是什么时候
const OLD_EVERY := 10
const PICKS := 6
## 至少几个是上一次没来的
const FRESH := 3
const STALLS: Array[String] = ["grind", "weigh", "seeds", "books", "portrait", "rings", "lift", "tale", "sugar", "coin"]

const WEIGH_PAY := 50
const SEEDS_IN := 3
const BOOKS_IN := 2
const RING_COST := 10
const RINGS := 3
const RING := Vector2i(2, 2)
const GROUND := Vector2i(6, 4)
const LUMPS := 8
## 地上有几件伸出圈外（怎么放都套不住）
const LONG_LUMPS := 2
const LUMP_VALUE := Vector2i(6, 40)
const LIFT_WEIGHT := 60
const LIFT_MOVES := 12
const LIFT_UID := (1 << 28) + 5000
const SUGAR_COST := 5
const SUGAR_FIGHTS := 3
const SUGAR_STAMINA := 6
const COIN_SWING := 0.1

## 纸做的东西；券另从券夹里算
const PAPER: Array[StringName] = [&"blank_book", &"full_book", &"scripture_folder_2", &"scripture_folder_3", &"scripture_folder_4", &"silk_scroll"]
## 抬重：三只包的格子；每次从 [constant PILES] 里抽一堆，三只包都装得成（tests/meta/test_fair_01.gd 逐堆验）
const PACKS: Array[Vector2i] = [Vector2i(5, 4), Vector2i(6, 3), Vector2i(7, 3)]
const PILES: Array[Array] = [
	[&"club", &"cracked_shield", &"broadsword", &"felling_axe", &"collapse_pick", &"storm_maul", &"corpse_hook", &"battle_axe", &"cabbage", &"blank_book", &"rice_sack", &"rope_coil"],
	[&"felling_axe", &"battle_axe", &"cleaver", &"bloodletter", &"chain_mail", &"copper_ingot", &"warhammer", &"rootsilver_ore", &"blank_book", &"cabbage", &"rice_sack", &"rope_coil"],
	[&"bloodletter", &"counterweight_maul", &"warhammer", &"felling_axe", &"chain_mail", &"broadsword", &"rootsilver_ore", &"copper_ingot", &"blank_book", &"cabbage", &"rope_coil", &"bandage"],
	[&"counterweight_maul", &"chain_mail", &"corpse_hook", &"felling_axe", &"gear_arm", &"lead_bob", &"warhammer", &"broadsword", &"big_pumpkin", &"bandage", &"blank_book", &"wild_scallion"],
	[&"bloodletter", &"broadsword", &"felling_axe", &"brass_plating", &"collapse_pick", &"rootsilver_ore", &"lead_bob", &"flywheel", &"blank_book", &"bandage", &"cabbage", &"rice_sack"],
	[&"corpse_hook", &"club", &"warhammer", &"cracked_shield", &"storm_maul", &"counterweight_maul", &"battle_axe", &"chain_mail", &"blank_book", &"rope_coil", &"cabbage", &"wild_scallion"],
	[&"copper_ingot", &"brass_plating", &"heavy_sack", &"ship_anchor", &"battle_axe", &"club", &"storm_maul", &"dense_basalt", &"wild_scallion", &"bandage", &"rope_coil", &"big_pumpkin"],
	[&"rootsilver_ore", &"counterweight_maul", &"club", &"ship_anchor", &"battle_axe", &"collapse_pick", &"corpse_hook", &"broadsword", &"rice_sack", &"big_pumpkin", &"rope_coil", &"wild_scallion"],
]

## 说书的：图鉴里还空着的那几条，每条半句（键 = [MetaState] 上记着找到过的字段）
const TALES := {
	"library_learned": {"zh": "魔法废墟的断墙上，有人刻过星星。要是哪天沿着星痕走……", "en": "Someone carved stars into the broken walls of the magic ruins. If you were to follow them one day..."},
	"loft_learned": {"zh": "机关沙漏里有一层，钟是停的。搜得仔细的人，听见过底下没有滴答声……", "en": "There is a floor in the Clockwork Hourglass where the clock has stopped. Those who search carefully have heard no ticking below..."},
	"ice_road_learned": {"zh": "冰封渡口的船夫说，冰底下也有人过河。去的时候，记得带点能烧的……", "en": "The ferryman at the Frozen Ford says some cross the river under the ice. If you go, bring something that burns..."},
	"bunkhouse_learned": {"zh": "沉根矿井越往下，越有人住过。那辆矿车一直没人推……", "en": "The deeper you go in the Sunken Mine, the more signs that someone lived there. Nobody ever pushed that last cart..."},
	"cloud_learned": {"zh": "雷鸣山径走到半山，云里有灯。有人坐着篮子下来过……", "en": "Halfway up Thunder Ridge, there is a lamp in the clouds. Someone once came down in a basket..."},
	"root_house_learned": {"zh": "缠根林海的根，别急着拔。等它老了再拔，脚底下……", "en": "Don't hurry to pull the roots of the Tangled Wood. Let them grow old, then pull, and beneath your feet..."},
	"rolling_hold_learned": {"zh": "搁浅的船总有放平的时候。那会儿要是正好站在最底下的低处……", "en": "Even a stranded hulk levels out sometimes. If you happen to be standing on the low side of the lowest deck..."},
	"fallen_thrice": {"zh": "有个人倒下一次，又倒下一次。第三次的时候……", "en": "There was a traveler who fell once, then fell again. The third time..."},
}
## 全找着了，说的是营地自己的事
const TALE_LAST := {"zh": "说来说去，都是你自己走过的路。今天就讲到这儿。", "en": "Every road I tell of, you have already walked. That's all for today."}


#region 来与散
static func state(meta: MetaState) -> Dictionary:
	return meta.fair if meta != null else {}


static func is_open(meta: MetaState) -> bool:
	return bool(state(meta).get("open", false))


static func stalls(meta: MetaState) -> Array:
	return state(meta).get("stalls", []) if is_open(meta) else []


## 一次出征结束（[method MetaState.absorb] 里 runs 加过以后）：先散掉没散的，到了那一次就开。
## 分批露面的存档还没轮到大集时不来（来了也看不见）；轮到以后头一次回营就来
static func after_run(meta: MetaState, run_id: String) -> void:
	close(meta)
	if meta == null or meta.runs <= 0 or not Pace.open(meta, "camp_fair"):
		return
	var due := due_at(meta, meta.runs - 1)
	if meta.runs < due:
		meta.fair["due"] = due
		return
	var n := int(meta.fair.get("n", 0)) + 1
	meta.fair["n"] = n
	meta.fair["open"] = true
	meta.fair["seed"] = hash("camp_fair:%d:%s" % [n, run_id])
	meta.fair["due"] = meta.runs + _gap(int(meta.fair["seed"]))
	meta.fair["stalls"] = draw(meta.fair.get("last", []), int(meta.fair["seed"]))
	meta.fair["done"] = {}


static func _gap(p_seed: int) -> int:
	return _rng(p_seed, "gap").randi_range(GAP.x, GAP.y)


## 下一回开在第几次出征回来（[param runs] = 已经出征过几次）
static func due_at(meta: MetaState, runs: int) -> int:
	var fair := state(meta)
	if fair.has("due"):
		return int(fair["due"])
	if Pace.paced(meta) and not fair.has("n"):
		return runs + 1
	@warning_ignore("integer_division")
	var was := runs / OLD_EVERY * OLD_EVERY
	return was + _gap(was)


## 再出征几次，下一回大集来
static func runs_left(meta: MetaState) -> int:
	return maxi(1, due_at(meta, meta.runs) - meta.runs)


## 抽六个：至少 [constant FRESH] 个不在 [param last] 里
static func draw(last: Array, p_seed: int) -> Array:
	var rng := _rng(p_seed, "stalls")
	var fresh := STALLS.filter(func(s: String) -> bool: return not last.has(s))
	_shuffle(fresh, rng)
	var out: Array = fresh.slice(0, FRESH)
	var rest := STALLS.filter(func(s: String) -> bool: return not out.has(s))
	_shuffle(rest, rng)
	out.append_array(rest.slice(0, PICKS - out.size()))
	return STALLS.filter(func(s: String) -> bool: return out.has(s))     # 摆出来照固定的次序，不让人猜哪个是新的


## 散场：这一次的东西都收走，留下 "n"、"due"、"last" 和带得走的几样
static func close(meta: MetaState) -> void:
	if not is_open(meta):
		return
	meta.fair["last"] = meta.fair.get("stalls", [])
	for key in ["open", "seed", "stalls", "told", "done", "rings", "lift"]:
		meta.fair.erase(key)


## 出发这一刻带进局里的（[member RunState.fair]）：甜几场、第一家店贵还是便宜。拿走就从局外清掉；什么也没有是空的
static func take_input(meta: MetaState) -> Dictionary:
	var out := {}
	for key in ["sugar", "coin"]:
		if meta.fair.has(key):
			out[key] = int(meta.fair[key])
			meta.fair.erase(key)
	return out


## 这个摊子现在能不能做；空串 = 能
static func why_not(meta: MetaState, stall: String) -> String:
	if not stalls(meta).has(stall):
		return UiText.t("fair.gone")
	if done(meta, stall):
		return UiText.t("fair.once")
	return ""


static func done(meta: MetaState, stall: String) -> bool:
	return (state(meta).get("done", {}) as Dictionary).has(stall)


## 这个摊子的结果（没做过是空的）
static func result(meta: MetaState, stall: String) -> Dictionary:
	return (state(meta).get("done", {}) as Dictionary).get(stall, {})


static func _finish(meta: MetaState, stall: String, res: Dictionary = {}) -> void:
	(meta.fair.get_or_add("done", {}) as Dictionary)[stall] = res


static func _rng(p_seed: int, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [p_seed, what])
	return rng


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = a[i]
		a[i] = a[j]
		a[j] = x


static func _seed_of(meta: MetaState) -> int:
	return int(state(meta).get("seed", 0))


## 给一件：进仓库（包进包架），放不下的进待入库
static func _give(meta: MetaState, def: ItemDef) -> void:
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	if BagRack.holds(def):
		meta.rack.insert(inst)
	elif not meta.stash_item(inst):
		meta.reward_pending.append(inst)
	meta.light_codex(def)


static func _loose(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and not inst.is_locked_by_player() and not AffixRefresh.held(inst)
#endregion


#region 磨刀的
## 这件的第 [param slot] 条能不能换；空串 = 能
static func why_not_grind(meta: MetaState, uid: int, slot: int, items: ItemDatabase) -> String:
	var why := why_not(meta, "grind")
	if why != "":
		return why
	if not ItemAffixes.process_open(AffixRefresh.KIND):
		return UiText.t("process.closed")
	var inst := meta.warehouse.get_item(uid)
	why = AffixRefresh.item_why(meta, inst, items)
	if why != "":
		return why
	if AffixRefresh.held(inst):
		return UiText.t("refresh.pending")
	var data := ItemAffixes.of(inst)
	var rolls: Array = data["rolls"]
	if slot < 0 or slot >= rolls.size():
		return UiText.t("refresh.bad_slot")
	var lock := AffixRefresh.lock_of(inst)
	if lock >= 0 and lock != slot:
		return UiText.t("refresh.locked_other") % (lock + 1)
	if not (ItemAffixes.pool(inst.def, ItemAffixes.POOL_PROCESS, items)["ok"] as Array).has(StringName(String((rolls[slot] as Dictionary).get("id", "")))):
		return UiText.t("refresh.special")
	if AffixRefresh.drawable(AffixRefresh.candidates(inst.def, data, slot, items)) == 0:
		return UiText.t("refresh.empty")
	return ""


static func grind(meta: MetaState, uid: int, slot: int, items: ItemDatabase) -> String:
	var why := why_not_grind(meta, uid, slot, items)
	if why != "":
		return why
	var inst := meta.warehouse.get_item(uid)
	var data := ItemAffixes.of(inst)
	var old: Dictionary = (data["rolls"][slot] as Dictionary).duplicate(true)
	var id := AffixRefresh.draw(AffixRefresh.candidates(inst.def, data, slot, items), hash("%d:grind:%d:%d" % [_seed_of(meta), uid, slot]))
	var stat := ItemAffixes.stat_for(inst.def, String(data.get("src", "")))
	data["rolls"][slot] = {"id": String(id), "value": ItemAffixes.value_of(id, inst.def, ItemAffixes.rules(), stat), "src": AffixRefresh.ROLL_SRC}
	_finish(meta, "grind", {"def": String(inst.def.id), "src": String(data.get("src", "")), "old": old, "new": (data["rolls"][slot] as Dictionary).duplicate(true)})
	return ""
#endregion


#region 称重的
## 仓库里有重量的东西，一种一行（按编号排，看不出轻重）
static func weigh_kinds(meta: MetaState) -> Array[ItemDef]:
	var kinds := {}
	for inst: ItemInstance in meta.warehouse.items():
		if inst.def != null and not BagRack.holds(inst.def) and ItemWeight.of(inst.def) > 0:
			kinds[String(inst.def.id)] = inst.def
	var ids := kinds.keys()
	ids.sort()
	var out: Array[ItemDef] = []
	for id in ids:
		out.append(kinds[id])
	return out


## [param picks] = 从最重排起的三种。一样重的谁先谁后都算对
static func weigh(meta: MetaState, picks: Array) -> String:
	var why := why_not(meta, "weigh")
	if why != "":
		return why
	var kinds := weigh_kinds(meta)
	if kinds.size() < 3:
		return UiText.t("fair.weigh_few")
	var by_id := {}
	for def in kinds:
		by_id[String(def.id)] = ItemWeight.of(def)
	if picks.size() != 3 or picks[0] == picks[1] or picks[1] == picks[2] or picks[0] == picks[2] or not picks.all(func(id: Variant) -> bool: return by_id.has(String(id))):
		return UiText.t("fair.pick_n") % 3
	kinds.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return ItemWeight.of(a) > ItemWeight.of(b))
	var right := true
	var top: Array = []
	for i in 3:
		right = right and int(by_id[String(picks[i])]) == ItemWeight.of(kinds[i])
		top.append([String(kinds[i].id), ItemWeight.of(kinds[i])])
	if right:
		meta.funds += WEIGH_PAY
	_finish(meta, "weigh", {"ok": right, "top": top})
	return ""
#endregion


#region 换种子的
## 能拿去换的种子：仓库和食材仓库里没锁的
static func seed_stock(meta: MetaState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in Nursery._seed_sources(meta):
		if _loose(inst) and Nursery.crop_for_seed(inst.def) != &"":
			out.append(inst)
	return out


## 还没种过、现在种得了的作物
static func unsown(meta: MetaState) -> Array[StringName]:
	var out: Array[StringName] = []
	for crop in Nursery.ORDER:
		var row: Dictionary = Nursery.CROPS[crop]
		if not (row["seed"] as Dictionary).is_empty() and not meta.nursery.sown.has(String(crop)) and (not row.has("food") or meta.canteen_open()):
			out.append(crop)
	return out


static func swap_seeds(meta: MetaState, uids: Array, items: ItemDatabase) -> String:
	var why := why_not(meta, "seeds")
	if why != "":
		return why
	var give := _picked(seed_stock(meta), uids)
	if give.size() != SEEDS_IN or uids.size() != SEEDS_IN:
		return UiText.t("fair.pick_n") % SEEDS_IN
	var left := unsown(meta)
	if left.is_empty():
		return UiText.t("fair.seeds_all")
	var crop := left[_rng(_seed_of(meta), "seeds").randi_range(0, left.size() - 1)]
	var def := items.get_def(StringName(String((Nursery.CROPS[crop]["seed"] as Dictionary).keys()[0])))
	if def == null:
		return UiText.t("fair.gone")
	for inst in give:
		Nursery._take(meta, inst.uid)
	_give(meta, def)
	_finish(meta, "seeds", {"def": String(def.id)})
	return ""


static func _picked(stock: Array[ItemInstance], uids: Array) -> Array[ItemInstance]:
	return stock.filter(func(i: ItemInstance) -> bool: return uids.has(i.uid))
#endregion


#region 收旧书的
## 能拿去换的纸：[{"uid" 或 "ticket", "def": id}…]，仓库里没锁的和券夹里的
static func paper_stock(meta: MetaState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for inst: ItemInstance in meta.warehouse.items():
		if _loose(inst) and PAPER.has(inst.def.id):
			out.append({"uid": inst.uid, "def": String(inst.def.id)})
	var ids := meta.tickets.keys()
	ids.sort()
	for id in ids:
		for k in mini(BOOKS_IN, meta.ticket_count(StringName(String(id)))):
			out.append({"ticket": String(id), "k": k, "def": String(id)})
	return out


## 还没见过的配方：没合过、没听过，原料和成品都在册。听来的记进 [member MetaState.lore]，以后两样原料的悬浮窗上都写着
static func unknown_recipes(meta: MetaState, items: ItemDatabase) -> Array[RecipeDef]:
	var out: Array[RecipeDef] = []
	for r in RecipeDef.load_all():
		if r.adjacent and r.learned_at == &"" and r.inputs.size() == 2 and not meta.lore.knows_recipe(r.id) \
				and items.get_def(r.output) != null and r.inputs.all(func(id: StringName) -> bool: return items.get_def(id) != null and not items.get_def(id).has_faith()):
			out.append(r)
	return out


## 交两件纸，听一条「这两样合得到一起」：先挑原料里有见过的
static func swap_books(meta: MetaState, picks: Array, items: ItemDatabase) -> String:
	var why := why_not(meta, "books")
	if why != "":
		return why
	var stock := paper_stock(meta)
	if picks.size() != BOOKS_IN or picks[0] == picks[1] or not picks.all(func(p: Variant) -> bool: return stock.has(p)):
		return UiText.t("fair.pick_n") % BOOKS_IN
	var left := unknown_recipes(meta, items)
	if left.is_empty():
		return UiText.t("fair.books_all")
	var near := left.filter(func(r: RecipeDef) -> bool: return r.inputs.any(func(id: StringName) -> bool: return meta.lore.has_met(id)))
	if not near.is_empty():
		left.assign(near)
	var told := left[_rng(_seed_of(meta), "books").randi_range(0, left.size() - 1)]
	for p: Dictionary in picks:
		if p.has("ticket"):
			meta.tickets[p["ticket"]] = meta.ticket_count(StringName(String(p["ticket"]))) - 1
			if int(meta.tickets[p["ticket"]]) <= 0:
				meta.tickets.erase(p["ticket"])
		else:
			meta.warehouse.remove(int(p["uid"]))
	meta.lore.learn_recipe(told.id)
	_finish(meta, "books", {"inputs": told.inputs.map(func(id: StringName) -> String: return String(id)), "output": String(told.output)})
	return ""
#endregion


#region 画像的
## 撤离时背包的样子（[method MetaState.absorb] 给道具换编号、收包之前记）；同出征墙一种写法
static func keep_pack(meta: MetaState, res: RunResult) -> void:
	if res.character_id == &"" or res.board_size.x <= 0 or res.carried.is_empty():
		return
	var rows: Array = []
	for inst: ItemInstance in res.carried:
		rows.append([String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	(meta.fair.get_or_add("packs", {}) as Dictionary)[String(res.character_id)] = {"size": [res.board_size.x, res.board_size.y], "rows": rows, "run_no": meta.runs}


## 画得了的角色：撤离过的
static func sitters(meta: MetaState) -> Array:
	return (state(meta).get("packs", {}) as Dictionary).keys()


static func paint(meta: MetaState, who: String) -> String:
	var why := why_not(meta, "portrait")
	if why != "":
		return why
	var pack: Dictionary = (state(meta).get("packs", {}) as Dictionary).get(who, {})
	if pack.is_empty():
		return UiText.t("fair.portrait_none")
	meta.gallery.hang(who, pack)
	_finish(meta, "portrait", {"who": who})
	return ""
#endregion


#region 套圈的
## 地上那八件：[{"def": id, "at": 左上角, "rot", "cells": [占的格]}…]。只看这一次的种子
static func lumps(meta: MetaState, items: ItemDatabase) -> Array[Dictionary]:
	var rng := _rng(_seed_of(meta), "rings")
	var small: Array[ItemDef] = []
	var long: Array[ItemDef] = []
	var ids := items.ids(true)
	Ids.sort(ids)
	for id: StringName in ids:
		var def := items.get_def(id)
		if not _fair_prize(def) or ItemValue.of(def) < LUMP_VALUE.x or ItemValue.of(def) > LUMP_VALUE.y:
			continue
		var box := def.shape.size_rotated(0)
		if box.x <= RING.x and box.y <= RING.y:
			small.append(def)
		elif def.shape.cells_rotated(0).size() <= 4:
			long.append(def)
	var out: Array[Dictionary] = []
	for _try in 60:
		out.clear()
		var taken := {}
		var used := {}
		for i in LUMPS:
			var from := long if i < LONG_LUMPS else small
			var def := from[rng.randi_range(0, from.size() - 1)]
			var lump := {} if used.has(def.id) else _drop(def, taken, rng)
			if lump.is_empty():
				break
			used[def.id] = true
			for c: Vector2i in lump["cells"]:
				taken[c] = true
			out.append(lump)
		if out.size() == LUMPS:
			break
	return out


static func _drop(def: ItemDef, taken: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	for _try in 24:
		var rot := rng.randi_range(0, 3)
		var cells := def.shape.cells_rotated(rot)
		var at := Vector2i(rng.randi_range(0, GROUND.x - 1), rng.randi_range(0, GROUND.y - 1))
		var on: Array[Vector2i] = []
		for c in cells:
			on.append(c + at)
		if on.all(func(c: Vector2i) -> bool: return c.x < GROUND.x and c.y < GROUND.y and not taken.has(c)):
			return {"def": String(def.id), "at": at, "rot": rot, "cells": on}
	return {}


## 摊子给得出手的小东西：哪都找得到的那种
static func _fair_prize(def: ItemDef) -> bool:
	return def != null and def.shape != null and not def.is_bag and not def.has_faith() and def.requires_unlock == &"" \
		and not ["no_random_source", "unique", "commission", "ticket", "run_only", "lesser"].any(func(tag: String) -> bool: return def.tags.has(StringName(tag)))


static func rings_paid(meta: MetaState) -> bool:
	return state(meta).has("rings")


static func rings_laid(meta: MetaState) -> Array:
	return (state(meta).get("rings", {}) as Dictionary).get("laid", [])


static func buy_rings(meta: MetaState) -> String:
	var why := why_not(meta, "rings")
	if why != "":
		return why
	if rings_paid(meta):
		return UiText.t("fair.once")
	if meta.funds < RING_COST:
		return UiText.t("fair.poor")
	meta.funds -= RING_COST
	meta.fair["rings"] = {"laid": []}
	return ""


## 圈放在 [param at]（左上角）：整件在圈里的归玩家
static func lay_ring(meta: MetaState, at: Vector2i, items: ItemDatabase) -> String:
	var why := why_not(meta, "rings")
	if why != "":
		return why
	var laid := rings_laid(meta)
	if not rings_paid(meta) or laid.has([at.x, at.y]) or not Rect2i(Vector2i.ZERO, GROUND).encloses(Rect2i(at, RING)):
		return UiText.t("fair.ring_bad")
	var before := ringed(lumps(meta, items), laid)
	laid.append([at.x, at.y])
	var after := ringed(lumps(meta, items), laid)
	for id in after:
		if not before.has(id):
			_give(meta, items.get_def(StringName(String(id))))
	if laid.size() >= RINGS:
		_finish(meta, "rings", {"got": after})
	return ""


## 这几个圈套住了哪些（地上没有重样的，用编号就分得清）
static func ringed(on_ground: Array[Dictionary], laid: Array) -> Array:
	var out: Array = []
	for lump in on_ground:
		if laid.any(func(r: Array) -> bool: return (lump["cells"] as Array).all(func(c: Vector2i) -> bool: return Rect2i(Vector2i(r[0], r[1]), RING).has_point(c))):
			out.append(lump["def"])
	return out


## 圈碰到过、翻开看见是什么的
static func seen(on_ground: Array[Dictionary], laid: Array) -> Array:
	var out: Array = []
	for lump in on_ground:
		if laid.any(func(r: Array) -> bool: return (lump["cells"] as Array).any(func(c: Vector2i) -> bool: return Rect2i(Vector2i(r[0], r[1]), RING).has_point(c))):
			out.append(lump["def"])
	return out
#endregion


#region 抬重的
static func lift_pile(meta: MetaState) -> Array:
	return PILES[_rng(_seed_of(meta), "lift").randi_range(0, PILES.size() - 1)]


static func lift_state(meta: MetaState) -> Dictionary:
	return state(meta).get("lift", {})


static func lift_moves(meta: MetaState) -> int:
	return int(lift_state(meta).get("moves", 0))


## 选哪只包；动过手就换不了了
static func lift_choose(meta: MetaState, pack: int) -> String:
	var why := why_not(meta, "lift")
	if why != "":
		return why
	if lift_moves(meta) > 0 or pack < 0 or pack >= PACKS.size():
		return UiText.t("fair.lift_started")
	meta.fair["lift"] = {"pack": pack, "moves": 0, "rows": []}
	return ""


## 那堆样品，编号固定（现造的，和仓库无关）
static func lift_samples(meta: MetaState, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var pile := lift_pile(meta)
	for i in pile.size():
		var inst := ItemInstance.create(items.get_def(pile[i]), 0)
		inst.uid = LIFT_UID + i
		out.append(inst)
	return out


## 照记录摆好的包
static func lift_board(meta: MetaState, items: ItemDatabase) -> GridInventory:
	return lift_laid(PACKS[int(lift_state(meta).get("pack", 0))], lift_state(meta).get("rows", []), lift_samples(meta, items))


## 摆不下的那行不摆（用来验 [param rows]）
static func lift_laid(size: Vector2i, rows: Array, pool: Array[ItemInstance]) -> GridInventory:
	var board := GridInventory.new(size, 0, false)
	for row: Array in rows:
		var i := int(row[0])
		if i >= 0 and i < pool.size() and not board.has_item(pool[i].uid):
			board.place(pool[i], Vector2i(int(row[1]), int(row[2])), int(row[3]))
	return board


static func lift_rows(board: GridInventory) -> Array:
	var out: Array = []
	for inst: ItemInstance in board.items():
		out.append([inst.uid - LIFT_UID, inst.origin.x, inst.origin.y, inst.rotation])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


static func lift_weight(board: GridInventory) -> int:
	var sum := 0
	for inst: ItemInstance in board.items():
		sum += ItemWeight.of(inst.def)
	return sum


static func lift_gaps(board: GridInventory) -> int:
	var n := board.size.x * board.size.y
	for inst: ItemInstance in board.items():
		n -= inst.cells().size()
	return n


## 挪完一下，包里成了 [param rows]。每挪一下算一次；装成了给一只稀有的包，挪满了还没成就结束。原地放下的不算
static func lift_move(meta: MetaState, rows: Array, items: ItemDatabase) -> String:
	var why := why_not(meta, "lift")
	if why != "":
		return why
	var st := lift_state(meta)
	if st.is_empty():
		return UiText.t("fair.lift_pick")
	if st["rows"] == rows:
		return ""
	var board := lift_laid(PACKS[int(st["pack"])], rows, lift_samples(meta, items))
	if lift_rows(board) != rows:
		return UiText.t("fair.gone")
	st["rows"] = rows.duplicate(true)
	st["moves"] = int(st["moves"]) + 1
	if lift_gaps(board) == 0 and lift_weight(board) >= LIFT_WEIGHT:
		var pool := lift_prizes(items)
		var def := pool[_rng(_seed_of(meta), "prize").randi_range(0, pool.size() - 1)]
		_give(meta, def)
		_finish(meta, "lift", {"ok": true, "def": String(def.id)})
	elif int(st["moves"]) >= LIFT_MOVES:
		_finish(meta, "lift", {"ok": false})
	return ""


static func lift_prizes(items: ItemDatabase) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in items.ids(false):
		var def := items.get_def(id)
		if def != null and def.is_bag and def.rarity == 2 and not def.tags.has(&"no_random_source") and not def.tags.has(&"run_only"):
			out.append(def)
	return out
#endregion


#region 说书的、卖糖的、空摊子
## 还没找着的几条
static func tales_left(meta: MetaState) -> Array:
	return TALES.keys().filter(func(key: String) -> bool: return not (meta.has_achievement(StringName(key)) if key == "fallen_thrice" else bool(meta.get(key))))


static func hear(meta: MetaState) -> String:
	var why := why_not(meta, "tale")
	if why != "":
		return why
	var left := tales_left(meta)
	_finish(meta, "tale", {"tale": left[_rng(_seed_of(meta), "tale").randi_range(0, left.size() - 1)] if not left.is_empty() else ""})
	return ""


static func tale_text(meta: MetaState) -> String:
	return UiText.pick(TALES.get(String(result(meta, "tale").get("tale", "")), TALE_LAST))


static func buy_sugar(meta: MetaState) -> String:
	var why := why_not(meta, "sugar")
	if why != "":
		return why
	if meta.funds < SUGAR_COST:
		return UiText.t("fair.poor")
	meta.funds -= SUGAR_COST
	meta.fair["sugar"] = SUGAR_FIGHTS
	_finish(meta, "sugar")
	return ""


## [param take] = 拿走桌上那一枚；不然放一枚上去
static func touch_coin(meta: MetaState, take: bool) -> String:
	var why := why_not(meta, "coin")
	if why != "":
		return why
	if not take and meta.funds < 1:
		return UiText.t("fair.poor")
	meta.funds += 1 if take else -1
	meta.fair["coin"] = 1 if take else -1
	_finish(meta, "coin", {"take": take})
	return ""
#endregion


#region 局里
## 下一趟头一家店：照贵或便宜一成标在那个点上，这一趟就用掉了
static func on_shop(run: RunState, node: MapNode) -> void:
	if run == null or node == null or not run.fair.has("coin"):
		return
	node.content[ShopSession.PRICE_KEY] = float(node.content.get(ShopSession.PRICE_KEY, 1.0)) * (1.0 + COIN_SWING * int(run.fair["coin"]))
	run.fair.erase("coin")


static func on_battle(run: RunState) -> void:
	if int(run.fair.get("sugar", 0)) <= 1:
		run.fair.erase("sugar")
	else:
		run.fair["sugar"] = int(run.fair["sugar"]) - 1
#endregion


## 读档：认不得的丢掉
static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = MapGraph.normalize((raw as Dictionary).duplicate(true))
	for key in ["stalls", "last"]:
		if d.has(key):
			d[key] = (d[key] as Array).filter(func(s: Variant) -> bool: return s is String and STALLS.has(s)) if d[key] is Array else []
	for key in ["done", "packs", "rings", "lift"]:
		if d.has(key) and not d[key] is Dictionary:
			d.erase(key)
	return d
