## CHARM-ID-01 未鉴定的护符（设计稿 docs/plans/2026-12-24-unidentified-charms.md）。
##
## 蒙尘的看得见稀有度和形状，看不见效果。鉴定后随机出一到三条，每条指着护符的一条边，只管贴着那条边的东西；护符转了，边跟着转。
## 两种鉴定：带在包里用出来（第一条的类别由用法定，[OldCharmRun]），或者在集市付钱开两枚留一枚。
##
## 形状、种子、开出来的几条都记在 [member ItemInstance.state] 的 [constant KEY] 里，定义只管稀有度、重量、价钱。
## 开出什么只看这一枚的种子和走哪条路：读档重来一样
class_name OldCharm
extends RefCounted

const KEY := "old_charm"
const DUSTY: Array[StringName] = [&"dusty_charm_1", &"dusty_charm_2", &"dusty_charm_3"]
const FOUND: Array[StringName] = [&"old_charm_1", &"old_charm_2", &"old_charm_3", &"old_charm_4"]
const FLAT := &"flat_def"

const ATTACK := "attack"
const GUARD := "guard"
const KEEP := "keep"
const GROUPS: Array[String] = [ATTACK, GUARD, KEEP]

## 占哪几格、多大权重
const SHAPES: Array[Dictionary] = [
	{"cells": [Vector2i(0, 0)], "weight": 40},
	{"cells": [Vector2i(0, 0), Vector2i(0, 1)], "weight": 35},
	{"cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "weight": 15},
	{"cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], "weight": 10},
]
## 效果：类别、管哪种东西（空 = 自身）、改哪项、怎么改、小中大各多少
const EFFECTS := {
	"damage": {"group": ATTACK, "tag": &"weapon", "stat": &"damage", "mult": true, "steps": [4.0, 6.0, 9.0]},
	"crit_chance": {"group": ATTACK, "tag": &"weapon", "stat": &"crit_chance", "mult": false, "steps": [0.03, 0.05, 0.08]},
	"crit_damage": {"group": ATTACK, "tag": &"weapon", "stat": &"crit_damage", "mult": false, "steps": [0.10, 0.16, 0.25]},
	"haste": {"group": ATTACK, "tag": &"weapon", "stat": &"haste", "mult": true, "steps": [5.0, 8.0, 12.0]},
	"block": {"group": GUARD, "tag": &"shield", "stat": &"block", "mult": false, "steps": [1.0, 2.0, 3.0]},
	"armor": {"group": GUARD, "tag": &"armor", "stat": &"max_armor", "mult": false, "steps": [8.0, 14.0, 22.0]},
	"hp": {"group": GUARD, "tag": &"", "stat": &"max_hp", "mult": false, "steps": [10.0, 18.0, 30.0]},
	"cost": {"group": KEEP, "tag": &"weapon", "stat": &"stamina_cost", "mult": true, "steps": [-4.0, -7.0, -10.0]},
	"stamina": {"group": KEEP, "tag": &"", "stat": &"max_stamina", "mult": false, "steps": [6.0, 10.0, 16.0]},
}
const STEP_WEIGHTS: Array[int] = [50, 35, 15]
## 鉴定后稀有度高零、一、二档的权重；到传说为止
const RISE_WEIGHTS: Array[int] = [75, 20, 5]
## 稀有度 → 几条 [下, 上]
const COUNTS := {1: [1, 1], 2: [2, 2], 3: [2, 3], 4: [3, 3]}
## 用出来：命中多少次、挡下多少
const NEED := {ATTACK: 40, GUARD: 150}
## 集市鉴定一枚多少金
const FEES := {1: 40, 2: 90, 3: 180}
const OFFERS := 2
const STALL := "stall"

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const ARROWS: Array[String] = ["↑", "→", "↓", "←"]


#region 这一枚
static func is_dusty(def: ItemDef) -> bool:
	return def != null and DUSTY.has(def.id)


static func is_found(def: ItemDef) -> bool:
	return def != null and FOUND.has(def.id)


static func data(inst: ItemInstance) -> Dictionary:
	return inst.state.get(KEY, {}) if inst != null and inst.state.get(KEY) is Dictionary else {}


static func rolls(inst: ItemInstance) -> Array:
	return data(inst).get("rolls", []) if inst != null and is_found(inst.def) else []


static func count(inst: ItemInstance, group: String) -> int:
	return int(data(inst).get(group, 0))


## 刚捡到：记下种子。[param shaped] = 顺便定形状（占格会变，手上得没有棋盘占着它）
static func seed_it(inst: ItemInstance, p_seed: int, shaped: bool) -> void:
	if inst == null or not is_dusty(inst.def) or data(inst).has("seed"):
		return
	var rng := _rng([p_seed, "shape"])
	var d := data(inst).duplicate()
	d["seed"] = p_seed & 0x7fffffff     # JSON 的数存不住更大的
	d["shape"] = _pick(rng, SHAPES.map(func(s: Dictionary) -> int: return s["weight"])) if shaped else 0
	inst.state[KEY] = d
	inst.def = shaped_def(inst.def, int(d["shape"]))


## 多记 [param n]；够了返回 true
static func add(inst: ItemInstance, group: String, n: int) -> bool:
	if n > 0:
		var d := data(inst).duplicate()
		d[group] = mini(int(NEED[group]), int(d.get(group, 0)) + n)
		inst.state[KEY] = d
	return count(inst, group) >= int(NEED[group])


static func shaped_def(def: ItemDef, shape: int) -> ItemDef:
	var flat: ItemDef = def.get_meta(FLAT) if def.has_meta(FLAT) else def
	if shape <= 0 or shape >= SHAPES.size():
		return flat
	var out := flat.duplicate() as ItemDef
	out.shape = ItemShape.new()
	out.shape.cells.assign(SHAPES[shape]["cells"])
	out.set_meta(FLAT, flat)
	return out


## 读档：数还原成整数，形状装回去。读不懂的当刚捡到、没开出东西
static func restore(inst: ItemInstance) -> void:
	if not is_dusty(inst.def) and not is_found(inst.def):
		inst.state.erase(KEY)
		return
	if not inst.state.has(KEY):
		return
	var raw: Variant = inst.state[KEY]
	if not raw is Dictionary:
		inst.state.erase(KEY)
		return
	var d := {}
	for k: String in ["seed", "shape", ATTACK, GUARD]:
		var n: Variant = raw.get(k)
		if (n is int or n is float) and int(n) >= 0:
			d[k] = int(n)
	if raw.get("paid") is bool and raw["paid"]:
		d["paid"] = true
	d["shape"] = clampi(int(d.get("shape", 0)), 0, SHAPES.size() - 1)
	if raw.get("rolls") is Array:
		var list: Array = []
		for r: Variant in raw["rolls"]:
			if r is Dictionary and EFFECTS.has(r.get("id")) and (r.get("step") is int or r.get("step") is float) and (r.get("side") is int or r.get("side") is float):
				list.append({"id": r["id"], "step": clampi(int(r["step"]), 0, 2), "side": posmod(int(r["side"]), 4)})
		d["rolls"] = list
	inst.state[KEY] = d
	inst.def = shaped_def(inst.def, d["shape"])
#endregion


#region 鉴定
## 开出来的是什么：{"rarity", "rolls"}。[param path] = 哪条路（用法的类别，或集市第几枚）；[param first] 非空 = 第一条必是这一类
static func result(inst: ItemInstance, path: String, first: String = "") -> Dictionary:
	var rng := _rng([int(data(inst).get("seed", inst.uid)), path])
	var rarity := mini(4, inst.def.rarity + _pick(rng, RISE_WEIGHTS))
	var span: Array = COUNTS[rarity]
	var out: Array = []
	var used := {}
	for i in rng.randi_range(span[0], span[1]):
		var group := first if i == 0 and first != "" else GROUPS[rng.randi_range(0, GROUPS.size() - 1)]
		var pool := EFFECTS.keys().filter(func(e: String) -> bool: return EFFECTS[e]["group"] == group and not used.has(e))
		if pool.is_empty():     # 那一类抽完了：从剩下的里抽
			pool = EFFECTS.keys().filter(func(e: String) -> bool: return not used.has(e))
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		used[id] = true
		out.append({"id": id, "step": _pick(rng, STEP_WEIGHTS), "side": rng.randi_range(0, 3)})
	return {"rarity": rarity, "rolls": out}


## 集市开出来的第 [param i] 枚
static func offer(inst: ItemInstance, i: int) -> Dictionary:
	return result(inst, "%s%d" % [STALL, i])


## 用出来的是哪一类：命中、挡下，两样都满算命中的；没满 = ""
static func used_as(inst: ItemInstance) -> String:
	for group: String in [ATTACK, GUARD]:
		if count(inst, group) >= int(NEED[group]):
			return group
	return ""


## 一样一件：开出来的 [param got] 和包里哪一件同名，得等那件离开才鉴定（没有 = null）
static func waits_for(board: GridInventory, inst: ItemInstance, got: Dictionary) -> ItemInstance:
	if board == null or board.vow == null or not board.vow.on(BoardVow.EACH_ONCE):
		return null
	for it: ItemInstance in board.items():
		if it.uid != inst.uid and it.def.id == FOUND[int(got["rarity"]) - 1]:
			return it
	return null


## 变成鉴定好的：形状、朝向、位置、编号都不动。[param board] = 它在的那块棋盘（没有就空着）。
## 包里已经有同名的（[method waits_for]）就先不变，返回 false
static func identify(board: GridInventory, inst: ItemInstance, got: Dictionary, db: ItemDatabase) -> bool:
	if waits_for(board, inst, got) != null:
		return false
	var shape := int(data(inst).get("shape", 0))
	var to := shaped_def(db.get_def(FOUND[int(got["rarity"]) - 1]), shape)
	var next := {"shape": shape, "rolls": (got["rolls"] as Array).duplicate(true)}
	if board == null or not board.has_item(inst.uid):
		inst.def = to
		inst.state[KEY] = next
		return true
	var order := board.order_snapshot()
	var home := inst.container_id
	var at := inst.origin
	board.begin_batch()
	board.remove(inst.uid)
	inst.container_id = home     # 原地变，不算重新放进来
	inst.def = to
	inst.state[KEY] = next
	board.place(inst, at, inst.rotation)
	board.restore_order(order)
	board.end_batch()
	return true


static func _rng(parts: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(parts)
	return rng


static func _pick(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0
	for w: int in weights:
		total += w
	var roll := rng.randi_range(1, total)
	for i in weights.size():
		roll -= int(weights[i])
		if roll <= 0:
			return i
	return weights.size() - 1
#endregion


#region 战斗
## 贴着没转时的第 [param side] 条边的东西，按编号
static func at_side(board: GridInventory, inst: ItemInstance, side: int) -> Array[int]:
	var out: Array[int] = []
	var own := {}
	for c in inst.cells():
		own[inst.origin + c] = true
	var way := SIDES[posmod(side + inst.rotation, 4)]
	for at: Vector2i in own:
		var uid := board.cell_uid(at + way) if not own.has(at + way) else GridInventory.EMPTY_UID
		if uid != GridInventory.EMPTY_UID and not out.has(uid):
			out.append(uid)
	out.sort()
	return out


## 这一条现在管着哪几件
static func targets(board: GridInventory, inst: ItemInstance, roll: Dictionary) -> Array[int]:
	var tag: StringName = EFFECTS[roll["id"]]["tag"]
	if tag == &"":
		return [inst.uid] as Array[int]
	var out: Array[int] = []
	for uid in at_side(board, inst, roll["side"]):
		var it := board.get_item(uid)
		if it != null and it.def.has_tag(tag):
			out.append(uid)
	return out


static func apply(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	if board == null:
		return
	for uid in fighters:
		var inst := board.get_item(uid)
		for r: Dictionary in rolls(inst):
			var e: Dictionary = EFFECTS[r["id"]]
			var mod := StatModifier.make(e["stat"], StatModifier.Mode.MULT if e["mult"] else StatModifier.Mode.ADD, e["steps"][r["step"]])
			for to in targets(board, inst, r):
				if stats.has(to):
					mod.apply_to(stats[to], 1)
#endregion


#region 说明
## 一条写成一行：管别人的前面画箭头，箭头跟着护符转
static func roll_text(r: Dictionary, rotation: int = 0) -> String:
	var e: Dictionary = EFFECTS[r["id"]]
	var n := float(e["steps"][r["step"]])
	var pct: bool = e["mult"] or BattleStats.PERCENT_DISPLAY.has(e["stat"])
	var shown := roundi(n * (100.0 if pct and not e["mult"] else 1.0))
	var line := "%s %s%d%s" % [Glossary.stat_name(e["stat"]), "+" if shown > 0 else "−", absi(shown), "%" if pct else ""]
	if e["tag"] == &"":
		return line
	return "%s %s" % [ARROWS[posmod(int(r["side"]) + rotation, 4)], UiText.t("old_charm.on_" + String(e["tag"])) % line]


static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null:
		return out
	var grid := board as GridInventory
	if is_dusty(inst.def):
		out.append(UiText.t("old_charm.unknown"))
		for group: String in NEED:
			out.append("%s [color=@dim]%d / %d[/color]" % [UiText.t("old_charm.by_" + group) % int(NEED[group]), count(inst, group), int(NEED[group])])
		var group_used := used_as(inst)
		var twin := waits_for(grid, inst, result(inst, group_used, group_used)) if group_used != "" else null
		if twin != null:
			out.append(UiText.t("rule.stop_each_once") % Names.of(twin.def))     # 数满了还没鉴定：说一声为什么
		return out
	for r: Dictionary in rolls(inst):
		var on := grid == null or not grid.requires_bag or not grid.has_item(inst.uid) or not targets(grid, inst, r).is_empty()
		out.append("[color=@%s]%s[/color]" % ["grant" if on else "dim", roll_text(r, inst.rotation)])
	return out
#endregion
