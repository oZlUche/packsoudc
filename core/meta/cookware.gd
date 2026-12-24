## POT-01（docs/plans/2026-12-24-field-and-pot.md 第二节）：锅里的锅具 —— 蒸屉、铁板、长柄勺。
##
## - 灰灯互助会 50 声望（`cookware` 节点）开放，食堂页买，同一种最多 [constant MAX_EACH] 件。买一次一直能用，不进仓库，不能带走，不能卖。
## - 摆在锅里占格子，用完还在；随时能搬、能收起来，都不花钱。只有共一条边的才算挨着，斜着不算。
## - 一件食材挨着几件锅具，只取加得最多的那一个。加的是食材给的数值，饱腹和器官的特性不加。
##
## 买过的都记在 [member Canteen.wares]，这份名单不会少；此刻在锅里的就是摆着的，不在的就是收着的
class_name Cookware
extends RefCounted

const FACTION := &"greylamp"
const EFFECT := &"cookware"
## 锅具的定义只在这里造，不进道具库：图鉴、随机池、仓库都碰不到它
const TAG := &"cookware"
const MAX_EACH := 2

const STEAMER := &"pot_steamer"
const GRIDDLE := &"pot_griddle"
const LADLE := &"pot_ladle"
const ORDER: Array[StringName] = [STEAMER, GRIDDLE, LADLE]
## `boost` = 挨着的 `of` 那几类多百分之几；`satiety` = 四类都有时多几点饱腹
const SPECS := {
	STEAMER: {"shape": ["1", "1"], "price": 60, "boost": 25, "of": [CanteenRules.STAPLE, CanteenRules.VEG]},
	GRIDDLE: {"shape": ["11", "11"], "price": 80, "boost": 50, "of": [CanteenRules.MEAT]},
	LADLE: {"shape": ["1", "1", "1"], "price": 50, "satiety": 2},
}
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## 多出来的那部分向下取整：耐力回复本来就是小数，取到两位；别的取整数
const STEP := 1.0
const STEP_REGEN := 0.01

const WHY_LOCKED := "locked"
const WHY_MAX := "max"
const WHY_POOR := "poor"
const WHY_NONE := "none"
const WHY_ROOM := "room"
const WHY_EATEN := "eaten"
const WHY_SAVE := "save"

static var _defs := {}


static func open(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT)


static func price(id: StringName) -> int:
	return int((SPECS.get(id, {}) as Dictionary).get("price", 0))


## 锅具的外形和名字
static func def(id: StringName) -> ItemDef:
	if not SPECS.has(id):
		return null
	if not _defs.has(id):
		var d := ItemDef.new()
		d.id = id
		var names: Dictionary = UiText.TEXT["ware.%s" % id]
		d.display_name = String(names["zh"])
		d.display_names = {"en": String(names["en"])}
		d.shape = ItemShape.from_ascii(SPECS[id]["shape"])
		d.tags = [TAG] as Array[StringName]
		_defs[id] = d
	return _defs[id]


static func is_ware(d: ItemDef) -> bool:
	return d != null and d.tags.has(TAG)


## 有什么用，一句
static func does(id: StringName) -> String:
	var spec: Dictionary = SPECS.get(id, {})
	return UiText.t("ware.%s_does" % id) % int(spec.get("boost", spec.get("satiety", 0)))


#region 买、摆、收
static func owned(c: Canteen, id: StringName) -> int:
	return c.wares.filter(func(it: ItemInstance) -> bool: return it.def.id == id).size()


## 收着的那几件
static func spare(c: Canteen, id: StringName) -> Array[ItemInstance]:
	return c.wares.filter(func(it: ItemInstance) -> bool: return it.def.id == id and not c.pot.has_item(it.uid))


static func why_not_buy(meta: MetaState, id: StringName) -> String:
	if not SPECS.has(id) or not open(meta):
		return WHY_LOCKED
	if owned(meta.canteen, id) >= MAX_EACH:
		return WHY_MAX
	return "" if meta.funds >= price(id) else WHY_POOR


static func buy(meta: MetaState, id: StringName) -> String:
	var why := why_not_buy(meta, id)
	if why == "" and meta.spend_funds(price(id)):
		var inst := ItemInstance.create(def(id), 0)
		inst.uid = meta.allocate_uid()
		meta.canteen.wares.append(inst)
	return why


## 从收着的里拿一件摆进锅里第一个空处
static func put(c: Canteen, id: StringName) -> String:
	if c.eaten:
		return WHY_EATEN
	var left := spare(c, id)
	if left.is_empty():
		return WHY_NONE
	return "" if c.pot.try_add(left[0], true) else WHY_ROOM


static func stow(c: Canteen, uid: int) -> String:
	if c.eaten:
		return WHY_EATEN
	var it := c.pot.get_item(uid)
	if it == null or not is_ware(it.def):
		return WHY_NONE
	c.pot.remove(uid)
	return ""
#endregion


#region 挨着
## 锅里现在每件食材多百分之几 {uid: 百分数}（没多的不列）
static func boosts_in(pot: GridInventory) -> Dictionary:
	var items := pot.items()
	var by_index := boosts(items, spots_of(items), Canteen.load_rules())
	var out := {}
	for i in by_index:
		out[(items[i] as ItemInstance).uid] = by_index[i]
	return out


## 一件件现在的位置，格式同 [method Canteen.layout_of]
static func spots_of(items: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in items:
		var it := raw as ItemInstance
		out.append({"x": it.origin.x, "y": it.origin.y, "rot": it.rotation})
	return out


## [param items] 照 [param spots]（一一对应）摆着时，第几件食材多百分之几
static func boosts(items: Array, spots: Array, rules: CanteenRules) -> Dictionary:
	var edge := {}     # 格子 → 贴着它的锅具
	for i in mini(items.size(), spots.size()):
		var it := items[i] as ItemInstance
		if is_ware(it.def) and SPECS[it.def.id].has("boost"):
			for c in _cells(it.def, spots[i]):
				for step in SIDES:
					if not edge.has(c + step):
						edge[c + step] = {}
					edge[c + step][it.def.id] = true
	var out := {}
	if edge.is_empty():
		return out
	for i in mini(items.size(), spots.size()):
		var it := items[i] as ItemInstance
		if not Canteen.is_ingredient(it.def) or OrganTraits.is_organ(it.def):
			continue
		var kind := StringName(String(Canteen.table_entry(it.def, rules).get("category", "")))
		var best := 0
		for c in _cells(it.def, spots[i]):
			for id in edge.get(c, {}):
				if (SPECS[id]["of"] as Array).has(kind):
					best = maxi(best, int(SPECS[id]["boost"]))
		if best > 0:
			out[i] = best
	return out


## 这一锅因为锅具多出来的 {"flat": {属性: 数}, "pct": {…}, "satiety": 点}
static func extra(items: Array, spots: Array, rules: CanteenRules) -> Dictionary:
	var out := {"flat": {}, "pct": {}, "satiety": 0}
	var by_index := boosts(items, spots, rules)
	for i in by_index:
		var e := Canteen.entry_of((items[i] as ItemInstance).def, rules)
		for line in ["flat", "pct"]:
			if e.has(line):
				var key := String(e["stat"])
				out[line][key] = float(out[line].get(key, 0.0)) + float(e[line]) * float(by_index[i]) / 100.0
	for line in ["flat", "pct"]:
		for key in out[line]:
			var step := STEP_REGEN if key == String(BattleStats.REGEN_STAMINA) else STEP
			out[line][key] = floorf(float(out[line][key]) / step + 0.0001) * step
	var kinds := {}
	for raw in items:
		var d := (raw as ItemInstance).def
		if is_ware(d):
			out["satiety"] = maxi(int(out["satiety"]), int(SPECS[d.id].get("satiety", 0)))     # 摆两把也只算一次
		elif Canteen.is_ingredient(d):
			kinds[String(Canteen.table_entry(d, rules).get("category", ""))] = true
	if not CanteenRules.CATEGORIES.all(func(k: StringName) -> bool: return kinds.has(String(k))):
		out["satiety"] = 0
	return out


static func _cells(d: ItemDef, spot: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in d.cells_rotated(int(spot.get("rot", 0))):
		out.append(c + Vector2i(int(spot.get("x", 0)), int(spot.get("y", 0))))
	return out
#endregion


#region 存档
## 买过的每件一条：{"id", "uid"}，摆在锅里的多记 "x"、"y"、"rot"
static func to_list(c: Canteen) -> Array:
	return c.wares.map(func(it: ItemInstance) -> Dictionary:
		var e := {"id": String(it.def.id), "uid": it.uid}
		if c.pot.has_item(it.uid):
			e.merge({"x": it.origin.x, "y": it.origin.y, "rot": it.rotation})
		return e)


## 食材已经在锅里了才调。摆不回去的收着，不丢
static func read(c: Canteen, raw: Variant) -> void:
	for e in raw if raw is Array else []:
		if not (e is Dictionary) or def(StringName(String(e.get("id", "")))) == null or int(e.get("uid", 0)) <= 0:
			continue
		var inst := ItemInstance.create(def(StringName(String(e["id"]))), 0)
		inst.uid = int(e["uid"])
		c.wares.append(inst)
		if e.has("x"):
			var seq := c.pot.place_seq
			c.pot.place(inst, Vector2i(int(e["x"]), int(e.get("y", 0))), posmod(int(e.get("rot", 0)), 4))
			c.pot.place_seq = seq     # 读档不算又摆了一次
#endregion


## 缺的那几样写给玩家看的一句（没缺 = 空串）
static func missing_text(ids: Array) -> String:
	var names: Array[String] = []
	for id in ids:
		var n := Names.of(def(StringName(String(id))))
		if not names.has(n):
			names.append(n)
	return UiText.t("ware.missing") % UiText.t("tip.list_sep").join(names) if not names.is_empty() else ""
