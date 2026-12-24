## FIELD-01（docs/plans/2026-12-24-field-and-pot.md 第一节）：田里的摆件 —— 水缸、稻草人、堆肥箱、蜂箱。
##
## - 垦户社 25 声望（`field_gear` 节点）开放，苗圃页买，同一种最多 [constant MAX_EACH] 件。买一次一直能用，不进仓库，不能带走，不能卖。
## - 摆在地里就占格子（和作物同一块棋盘），随时能搬、能收起来，都不花钱。只有共一条边的才算挨着，斜着不算。
## - 一株挨着两件同样的只算一次，挨着不同的都算。
## - 水缸和催熟床不能让同一株一共少过一局：催熟过的、接穗剪少等过的（KIT-03）不再看水缸，水缸帮过的（[constant HELPED]）不再催熟。
##
## 状态在 [member Nursery.gear]（摆着的：编号 → {"id", "run", "honey"}）和 [member Nursery.shed]（收着的）。没买过就是空的，不写进存档
class_name FieldGear
extends RefCounted

const EFFECT := &"field_gear"
## 摆件的定义只在这里造，不进道具库：图鉴、随机池、仓库都碰不到它
const TAG := &"field_gear"
const MAX_EACH := 2

const JAR := &"field_jar"
const SCARECROW := &"field_scarecrow"
const COMPOST := &"field_compost"
const HIVE := &"field_hive"
const ORDER: Array[StringName] = [JAR, SCARECROW, COMPOST, HIVE]
const SPECS := {
	JAR: {"shape": ["1"], "price": 40},
	SCARECROW: {"shape": ["1", "1"], "price": 60},
	COMPOST: {"shape": ["1"], "price": 50},
	HIVE: {"shape": ["1"], "price": 80},
}
## 稻草人：「偶尔多收一件优良的」多几成
const SCARE_CHANCE := 0.15
## 蜂箱：挨着至少几种作物、几局出一罐、出什么
const HIVE_KINDS := 2
const HIVE_RUNS := 3
const HONEY := &"honey_jar"

## 水缸帮这一株少等过一局（[member Nursery.growth] 里）
const HELPED := "jar"

const WHY_LOCKED := "gear_locked"
const WHY_MAX := "gear_max"
const WHY_POOR := "gear_poor"
const WHY_NONE := "gear_none"
const WHY_COMPOST := "gear_compost"
const WHY_SAVE := "gear_save"

static var _defs := {}


static func open(meta: MetaState) -> bool:
	return NurseryPerks.has(meta, EFFECT)


static func price(id: StringName) -> int:
	return int((SPECS.get(id, {}) as Dictionary).get("price", 0))


## 摆件的外形和名字
static func def(id: StringName) -> ItemDef:
	if not SPECS.has(id):
		return null
	if not _defs.has(id):
		var d := ItemDef.new()
		d.id = id
		var names: Dictionary = UiText.TEXT["gear.%s" % id]
		d.display_name = String(names["zh"])
		d.display_names = {"en": String(names["en"])}
		d.shape = ItemShape.from_ascii(SPECS[id]["shape"])
		d.tags = [TAG] as Array[StringName]
		_defs[id] = d
	return _defs[id]


static func is_gear(d: ItemDef) -> bool:
	return d != null and d.tags.has(TAG)


#region 有几件、在哪
static func shed_count(n: Nursery, id: StringName) -> int:
	return n.shed.filter(func(e: Dictionary) -> bool: return StringName(String(e["id"])) == id).size()


static func owned(n: Nursery, id: StringName) -> int:
	var out := shed_count(n, id)
	for uid in n.gear:
		out += int(StringName(String(n.gear[uid]["id"])) == id)
	return out


## 第 [param plot] 片上摆着的（[param id] 空 = 都要）
static func placed(n: Nursery, plot: int, id: StringName = &"") -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := n.field(plot)
	for raw in g.items() if g != null else []:
		var it := raw as ItemInstance
		if is_gear(it.def) and (id == &"" or it.def.id == id):
			out.append(it)
	return out


## 和 [param uid] 共一条边的那几件（作物和摆件都算），按编号
static func beside(g: GridInventory, uid: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var me := g.get_item(uid) if g != null else null
	if me == null:
		return out
	var mine := {}
	for c in me.def.cells_rotated(me.rotation):
		mine[me.origin + c] = true
	for raw in g.items():
		var other := raw as ItemInstance
		if other.uid != uid and other.def.cells_rotated(other.rotation).any(func(c: Vector2i) -> bool:
				return [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(step: Vector2i) -> bool: return mine.has(other.origin + c + step))):
			out.append(other)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 这一株挨着 [param id] 吗
static func near(n: Nursery, plot: int, uid: int, id: StringName) -> bool:
	return not n.gear.is_empty() and beside(n.field(plot), uid).any(func(it: ItemInstance) -> bool: return it.def.id == id)
#endregion


#region 买、摆、收
static func why_not_buy(meta: MetaState, id: StringName) -> String:
	if not SPECS.has(id) or not open(meta):
		return WHY_LOCKED
	if owned(meta.nursery, id) >= MAX_EACH:
		return WHY_MAX
	return "" if meta.funds >= price(id) else WHY_POOR


static func buy(meta: MetaState, id: StringName) -> String:
	var why := why_not_buy(meta, id)
	if why == "" and meta.spend_funds(price(id)):
		meta.nursery.shed.append({"id": String(id)})
	return why


## 从收着的里拿一件摆到第 [param plot] 片（[param at] 没给 = 第一个空处）
static func put(meta: MetaState, plot: int, id: StringName, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	var n := meta.nursery
	var from := n.shed.find_custom(func(e: Dictionary) -> bool: return StringName(String(e["id"])) == id)
	if from < 0 or n.field(plot) == null:
		return WHY_NONE
	var where := Nursery.spot(n.field(plot), def(id), at, rot)
	if not bool(where["found"]):
		return Nursery.WHY_ROOM
	var inst := ItemInstance.create(def(id), int(where["rotation"]))
	inst.uid = meta.allocate_uid()
	n.gear[inst.uid] = n.shed.pop_at(from)
	n.field(plot).place(inst, where["origin"], int(where["rotation"]))
	meta.changed.emit()
	return ""


## 收起来。蜂箱里攒着的蜜跟着蜂箱走，摆回去照样能收
static func stow(meta: MetaState, uid: int) -> String:
	var n := meta.nursery
	for g in n.fields:
		if n.gear.has(uid) and g.has_item(uid):
			g.remove(uid)
			n.shed.append(n.gear[uid])
			n.gear.erase(uid)
			meta.changed.emit()
			return ""
	return WHY_NONE
#endregion


#region 水缸
## 照现在这样摆着，这一株还要几局
static func waits(n: Nursery, plot: int, uid: int) -> int:
	var left := n.left_of(uid)
	return left - 1 if left > 1 and _jar_helps(n, plot, uid) else left


static func _jar_helps(n: Nursery, plot: int, uid: int) -> bool:
	var g: Dictionary = n.growth.get(uid, {})
	return not g.has(HELPED) and not bool(g.get(TradeKits.GRAFTED, false)) and not g.has(NurseryPerks.FAST) and near(n, plot, uid, JAR)


## 一局推进完之后调：挨着水缸、还没熟的再近一局；蜂箱攒一局
static func advance(n: Nursery) -> void:
	if n.gear.is_empty():
		return
	for i in n.fields.size():
		for it in n.plants(i):
			if n.left_of(it.uid) > 0 and _jar_helps(n, i, it.uid):
				n.growth[it.uid]["left"] = n.left_of(it.uid) - 1
				n.growth[it.uid][HELPED] = true
		for hive in placed(n, i, HIVE):
			if hive_kinds(n, i, hive.uid) >= HIVE_KINDS:
				var s: Dictionary = n.gear[hive.uid]
				s["run"] = int(s.get("run", 0)) + 1
				if int(s["run"]) >= HIVE_RUNS:
					s.erase("run")
					s["honey"] = int(s.get("honey", 0)) + 1
#endregion


#region 蜂箱、稻草人、堆肥箱
## 蜂箱挨着几种作物
static func hive_kinds(n: Nursery, plot: int, uid: int) -> int:
	var kinds := {}
	for it in beside(n.field(plot), uid):
		if n.growth.has(it.uid):
			kinds[n.crop_of(it.uid)] = true
	return kinds.size()


## 第 [param plot] 片的蜂箱里有几罐能收
static func honey(n: Nursery, plot: int) -> int:
	var out := 0
	if not n.gear.is_empty():
		for hive in placed(n, plot, HIVE):
			out += int((n.gear[hive.uid] as Dictionary).get("honey", 0))
	return out


static func empty_hives(n: Nursery, plot: int) -> void:
	for hive in placed(n, plot, HIVE):
		(n.gear[hive.uid] as Dictionary).erase("honey")


## 稻草人给这一株的「偶尔多收」加几成
static func bonus_chance(n: Nursery, plot: int, uid: int) -> float:
	return SCARE_CHANCE if near(n, plot, uid, SCARECROW) else 0.0


## 挨着堆肥箱、已经熟了的那几株
static func compost_targets(n: Nursery, plot: int) -> Array[ItemInstance]:
	return n.ripe_units(plot).filter(func(it: ItemInstance) -> bool: return near(n, plot, it.uid, COMPOST))


## 能交给堆肥箱的食材：仓库和食材仓库里没锁的，便宜的在前
static func compost_feed(meta: MetaState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for raw in Nursery._seed_sources(meta):
		var it := raw as ItemInstance
		if Canteen.is_ingredient(it.def) and not it.is_locked_by_player():
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of(a.def)
		var vb := ItemValue.of(b.def)
		return va < vb if va != vb else a.uid < b.uid)
	return out


## 堆肥这一笔 `{"give": 交哪件的编号, "to": 哪一株多收}` 还作不作数
static func compost_ok(meta: MetaState, plot: int, deal: Dictionary) -> bool:
	return compost_feed(meta).any(func(it: ItemInstance) -> bool: return it.uid == int(deal.get("give", 0))) \
			and compost_targets(meta.nursery, plot).any(func(it: ItemInstance) -> bool: return it.uid == int(deal.get("to", 0)))
#endregion


#region 存档
## [method Nursery.to_dict] 用：摆着的另记一份，地里的格子盘只写作物
static func placed_to_list(n: Nursery) -> Array:
	var out := []
	for i in n.fields.size():
		for it in placed(n, i):
			var e: Dictionary = (n.gear[it.uid] as Dictionary).duplicate()
			e.merge({"uid": it.uid, "field": i, "at": [it.origin.x, it.origin.y], "rot": it.rotation})
			out.append(e)
	return out


static func read(n: Nursery, src: Dictionary) -> void:
	for raw in src.get("gear", []) if src.get("gear", null) is Array else []:
		var s := _state(raw)
		if s.is_empty():
			continue
		var at: Variant = raw.get("at", null)
		var g := n.field(int(raw.get("field", -1)))
		var inst := ItemInstance.create(def(StringName(String(s["id"]))), 0)
		inst.uid = int(raw.get("uid", 0))
		var seq := g.place_seq if g != null else 0
		if inst.uid > 0 and g != null and at is Array and (at as Array).size() == 2 \
				and g.place(inst, Vector2i(int(at[0]), int(at[1])), posmod(int(raw.get("rot", 0)), 4)):
			n.gear[inst.uid] = s
			g.place_seq = seq     # 读档不算又摆了一次
		else:
			n.shed.append(s)     # 摆不回去的收着，不丢
	for raw in src.get("shed", []) if src.get("shed", null) is Array else []:
		var s := _state(raw)
		if not s.is_empty():
			n.shed.append(s)


static func _state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not SPECS.has(StringName(String(raw.get("id", "")))):
		return {}
	var out := {"id": String(raw["id"])}
	for key in ["run", "honey"]:
		if int(raw.get(key, 0)) > 0:
			out[key] = int(raw[key])
	return out
#endregion
