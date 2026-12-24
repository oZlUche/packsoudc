## 342 B3：河滩垦户社的苗圃 —— 局外的几片地（[member MetaState.nursery]），后勤里播种、收获。
##
## 作者 2026-11-21 19:07：每片地是一块棋盘（[member fields]），作物照收成的形状一株一株摆进去，摆得下几株就种几株；
## 每种作物自己的成熟局数（[constant CROPS] 的 runs），每株各长各的（[member growth]）。田里还能摆水缸、蜂箱这些摆件（[FieldGear]）。
##
## - 一次有实际探索的正式出征结算推进一格（胜败都算，[method advance]，和这一局的其他结果同一次并入，按局号防重复）；
##   重载、没走出起点的空跑、教程局、试玩切片不推进。
## - 播种一次种一株（[method sow]），种苗按株扣（苦叶草一株一束干草药，别的垦户社给）。
## - 熟了留在地里；收获（[method harvest]）一次收这一片熟了的全部：仓库放得下才收，放不下整体退回，不多给也不吞。
## - 作物是初值：苦叶草一株收两束干草药，别的一株收一件收成（食材作物偶尔多收一件优良的）
## - 作者 11-28：只有几种**默认作物**（"seed" 空：绳麻、酸麦、野葱、野莓，每栏一种）不用持有就能种，一株收一件；
##   别的要一件带【可播种】的种苗（就是收成本身，从仓库或食材仓库扣），一株收两件 —— 拖进地里也行，落在哪就长在哪。
##   种下的动不了（[member GridInventory.lock_all]），只能收获
class_name Nursery
extends RefCounted

## 几片：389 起按垦户社到了几个 `nursery_plot` 节点（10 / 50 / 100，[method plots_for]）。老档读回来至少一片
const PLOTS := 1
const MAX_PLOTS := 3
## 每片地多大（作者 12-24 从 4×4 改成 8×8，老存档读回来把地放大，作物留在原位）
const FIELD := Vector2i(8, 8)
## 地的格子盘编号（第 i 片 = FIELD_ID + i）
const FIELD_ID := 110
## 作物 → {"product": 收什么（也是摆在地里的形状）, "yield": 一株收几件, "runs": 几局成熟, "seed": {道具 id: 一株扣几件}（播种时从仓库扣）}；
## "fee"：一株的种苗钱。比净得的那几件直接卖掉多 1 金，偶尔多收的也算进去，所以种来自己用划算，种来卖不赚（tests/meta/test_nursery_fee.gd 逐种验）；
## 355：食材作物另带 "food": 类别（灰灯食堂开了才能种），"bonus": {"id": 少量额外收成, "chance": 一株多收一件的概率}
const CROPS := {
	&"bitter_leaf": {"product": &"dried_herbs", "yield": 2, "runs": 2, "fee": 3, "seed": {&"dried_herbs": 1}},
	&"rope_hemp": {"product": &"rope_coil", "yield": 1, "runs": 3, "fee": 3, "seed": {}},
	&"datura_flower": {"product": &"datura_flower", "yield": 2, "runs": 4, "fee": 16, "seed": {&"datura_flower": 1}},
	&"sour_wheat": {"product": &"sour_wheat", "yield": 1, "runs": 2, "fee": 4, "seed": {}, "food": &"staple", "bonus": {"id": &"golden_wheat", "chance": 0.15}},
	&"black_bean": {"product": &"black_bean", "yield": 2, "runs": 3, "fee": 3, "seed": {&"black_bean": 1}, "food": &"staple"},
	&"mountain_yam": {"product": &"mountain_yam", "yield": 2, "runs": 3, "fee": 7, "seed": {&"mountain_yam": 1}, "food": &"staple", "bonus": {"id": &"jade_yam", "chance": 0.15}},
	&"rice_sack": {"product": &"rice_sack", "yield": 2, "runs": 4, "fee": 6, "seed": {&"rice_sack": 1}, "food": &"staple"},
	&"big_pumpkin": {"product": &"big_pumpkin", "yield": 2, "runs": 5, "fee": 11, "seed": {&"big_pumpkin": 1}, "food": &"staple"},
	&"coarse_wheat_bundle": {"product": &"coarse_wheat_bundle", "yield": 2, "runs": 4, "fee": 14, "seed": {&"coarse_wheat_bundle": 1}, "food": &"staple", "bonus": {"id": &"golden_wheat", "chance": 0.25}},
	&"wild_scallion": {"product": &"wild_scallion", "yield": 1, "runs": 2, "fee": 3, "seed": {}, "food": &"veg"},
	&"fragrant_root": {"product": &"fragrant_root", "yield": 2, "runs": 2, "fee": 6, "seed": {&"fragrant_root": 1}, "food": &"veg"},
	&"long_scallion": {"product": &"long_scallion", "yield": 2, "runs": 3, "fee": 8, "seed": {&"long_scallion": 1}, "food": &"veg"},
	&"turnip": {"product": &"turnip", "yield": 2, "runs": 4, "fee": 11, "seed": {&"turnip": 1}, "food": &"veg"},
	&"bitter_endive": {"product": &"bitter_endive", "yield": 2, "runs": 2, "fee": 6, "seed": {&"bitter_endive": 1}, "food": &"veg"},
	&"cabbage": {"product": &"cabbage", "yield": 2, "runs": 5, "fee": 11, "seed": {&"cabbage": 1}, "food": &"veg"},
	&"mint_bundle": {"product": &"mint_bundle", "yield": 2, "runs": 3, "fee": 3, "seed": {&"mint_bundle": 1}, "food": &"veg"},
	&"wild_berry": {"product": &"wild_berry", "yield": 1, "runs": 2, "fee": 3, "seed": {}, "food": &"fruit"},
	&"mountain_pear": {"product": &"mountain_pear", "yield": 2, "runs": 3, "fee": 6, "seed": {&"mountain_pear": 1}, "food": &"fruit"},
	&"honeydew": {"product": &"honeydew", "yield": 2, "runs": 5, "fee": 11, "seed": {&"honeydew": 1}, "food": &"fruit"},
	&"red_berry_cluster": {"product": &"red_berry_cluster", "yield": 2, "runs": 3, "fee": 6, "seed": {&"red_berry_cluster": 1}, "food": &"fruit"},
	&"honey_pomelo": {"product": &"honey_pomelo", "yield": 2, "runs": 6, "fee": 11, "seed": {&"honey_pomelo": 1}, "food": &"fruit"},
}
const ORDER: Array[StringName] = [&"rope_hemp", &"bitter_leaf", &"datura_flower",
	&"sour_wheat", &"black_bean", &"mountain_yam", &"rice_sack", &"big_pumpkin", &"coarse_wheat_bundle",
	&"wild_scallion", &"fragrant_root", &"long_scallion", &"turnip", &"bitter_endive", &"cabbage", &"mint_bundle",
	&"wild_berry", &"mountain_pear", &"honeydew", &"red_berry_cluster", &"honey_pomelo"]
## 作者 11-28：隐藏标签【可播种】—— 带它的道具（药材、食材）能当种苗，从仓库拖进地里就种上（[method plant_dropped]）。
## 它种出哪种作物看 [constant CROPS] 里谁的 "seed" 写着它；种苗就是收成本身（一件种下，熟了收两件）
const PLANTABLE := &"plantable"
## 355：作物分几栏（后勤页一栏一排纸条）：药材（原来那两种）、主食、蔬菜、水果
const GROUP_HERB := &"herb"
const GROUPS: Array[StringName] = [&"herb", &"staple", &"veg", &"fruit"]
## 种不了 / 收不了的原因（字表键 `nursery.why_<原因>`）
const WHY_ROOM := "room"
const WHY_SEED := "seed"
const WHY_UNRIPE := "unripe"
const WHY_FULL := "full"
const WHY_UNKNOWN := "unknown"
## 355：食材作物要灰灯食堂开了才种
const WHY_CANTEEN := "canteen"
## 付不起种苗钱
const WHY_POOR := "gear_poor"

## 每片地一块棋盘：种下的每一株是一件收成道具（照它的形状占格）
var fields: Array[GridInventory] = []
## 每株长到哪：uid → {"crop": 作物, "left": 还差几局}
var growth: Dictionary = {}
## 最后推进过的那一局（[member RunResult.run_id]），同一局不推进两次
var last_run := ""
## 播种、收获的流水号（委托的去重键、额外收成的随机数用）
var seq := 0
## FACTION-03：留种、轮作的状态（[NurseryPerks]）。空的不写进存档
var perks: Dictionary = {}
## FIELD-01：摆着的、收着的田里摆件（[FieldGear]）。没买过就是空的，不写进存档
var gear: Dictionary = {}
var shed: Array[Dictionary] = []
## FAIR-01：种过的作物（String → true），换种子的只给没种过的。老存档从正种着的算起
var sown: Dictionary = {}
## 老档（一畦一种）读回来还没摆进棋盘的：[{"field", "crop", "left"}]，[method adopt_legacy] 摆
var _legacy: Array[Dictionary] = []


func _init() -> void:
	while fields.size() < PLOTS:
		fields.append(_field(fields.size()))


static func _field(i: int) -> GridInventory:
	var g := GridInventory.new(FIELD, FIELD_ID + i, false)
	g.lock_all = true
	return g


func field(i: int) -> GridInventory:
	return fields[i] if i >= 0 and i < fields.size() else null


## 389：垦户社现在该有几片（到了几个 `nursery_plot` 节点，至少 [constant PLOTS]、最多 [constant MAX_PLOTS]）
static func plots_for(book: CommissionBook) -> int:
	var n := Commissions.reached_with(book, Commissions.faction(&"growers"), &"nursery_plot").size()
	return clampi(n, PLOTS, MAX_PLOTS)


## 355：补到 [param want] 片（只加不减）。返回加了没有
func fit(want: int) -> bool:
	var grew := false
	while fields.size() < mini(want, MAX_PLOTS):
		fields.append(_field(fields.size()))
		grew = true
	return grew


## 355：作物在哪一栏
static func group_of(crop: StringName) -> StringName:
	return StringName(String((CROPS.get(crop, {}) as Dictionary).get("food", GROUP_HERB)))


## 355：这一栏的作物（按 [constant ORDER]）
static func crops_in(group: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for c in ORDER:
		if group_of(c) == group:
			out.append(c)
	return out


#region 一株
func crop_of(uid: int) -> StringName:
	return StringName(String((growth.get(uid, {}) as Dictionary).get("crop", "")))


## 还差几局（不是地里的 = -1）
func left_of(uid: int) -> int:
	return int((growth.get(uid, {}) as Dictionary).get("left", -1))


func unit_ripe(uid: int) -> bool:
	return growth.has(uid) and left_of(uid) <= 0


## 第 [param i] 片熟了的那几株
func ripe_units(i: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := field(i)
	if g == null:
		return out
	for inst in g.items():
		if unit_ripe((inst as ItemInstance).uid):
			out.append(inst)
	return out


## 第 [param i] 片有能收的（熟了的作物、蜂箱里的蜜）
func is_ripe(i: int) -> bool:
	return not ripe_units(i).is_empty() or FieldGear.honey(self, i) > 0


## 能收的一共几份
func ripe_count() -> int:
	var n := 0
	for i in fields.size():
		n += ripe_units(i).size() + FieldGear.honey(self, i)
	return n


## 第 [param i] 片种着的那几株
func plants(i: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var g := field(i)
	if g != null:
		for inst in g.items():
			if not gear.has((inst as ItemInstance).uid):     # FIELD-01：摆件不是作物
				out.append(inst as ItemInstance)
	return out


## 第 [param i] 片一株也没种（只有摆件也算）
func is_empty(i: int) -> bool:
	return plants(i).is_empty()
#endregion


## 仓库里能当种苗的那几件（没锁的）；不够 = 空
static func seed_picks(meta: MetaState, crop: StringName) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var need: Dictionary = (CROPS.get(crop, {}) as Dictionary).get("seed", {})
	for id in need:
		var got: Array[ItemInstance] = []
		for inst in _seed_sources(meta):
			var it := inst as ItemInstance
			if it.def != null and it.def.id == StringName(id) and not it.is_locked_by_player():
				got.append(it)
		got.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return TradeKits.grafted(a) and not TradeKits.grafted(b))     # KIT-03：标过的先种
		if got.size() < int(need[id]):
			return [] as Array[ItemInstance]
		out.append_array(got.slice(0, int(need[id])))
	return out


## 仓库里能当 [param crop] 种苗的有几件（锁着的不算）
static func seed_stock(meta: MetaState, crop: StringName) -> int:
	var need: Dictionary = (CROPS.get(crop, {}) as Dictionary).get("seed", {})
	return _seed_sources(meta).filter(func(it: ItemInstance) -> bool:
		return it.def != null and need.has(it.def.id) and not it.is_locked_by_player()).size()


## 这件种苗在哪块格子里（仓库的哪一页 / 食材仓库）；没有 = null
static func seed_home(meta: MetaState, uid: int) -> GridInventory:
	var k := meta.warehouse.page_of(uid)
	if k >= 0:
		return meta.warehouse.pages[k]
	if meta.canteen != null and meta.canteen.store != null and meta.canteen.store.has_item(uid):
		return meta.canteen.store
	return null


## 种苗从哪扣：仓库，再是食材仓库（355：食堂开了食材先进那里）
static func _seed_sources(meta: MetaState) -> Array:
	var out: Array = meta.warehouse.items()
	if meta.canteen != null and meta.canteen.store != null:
		out.append_array(meta.canteen.store.items())
	return out


static func _take(meta: MetaState, uid: int) -> void:
	if meta.warehouse.has_item(uid):
		meta.warehouse.remove(uid)
	elif meta.canteen != null and meta.canteen.store != null and meta.canteen.store.has_item(uid):
		meta.canteen.store.remove(uid)


## 种一株的种苗钱
static func fee(crop: StringName) -> int:
	return int((CROPS.get(crop, {}) as Dictionary).get("fee", 0))


## 默认作物：不用种苗
static func is_default(crop: StringName) -> bool:
	return CROPS.has(crop) and ((CROPS[crop] as Dictionary).get("seed", {}) as Dictionary).is_empty()


## 这件能当哪种作物的种苗（带【可播种】、且有作物的 "seed" 写着它）；不能 = 空
static func crop_for_seed(def: ItemDef) -> StringName:
	if def == null or not def.tags.has(PLANTABLE):
		return &""
	for c in ORDER:
		if ((CROPS[c] as Dictionary).get("seed", {}) as Dictionary).has(def.id):
			return c
	return &""


## 能不能把这件拖进地里种：空串 = 能（不看摆不摆得下，那是棋盘的事）
static func why_not_seed(meta: MetaState, def: ItemDef) -> String:
	var crop := crop_for_seed(def)
	if meta == null or crop == &"":
		return WHY_UNKNOWN
	if (CROPS[crop] as Dictionary).has("food") and not meta.canteen_open():
		return WHY_CANTEEN
	return ""


## 现在能不能把这件拖进地里种下：[method why_not_seed]，再加付不付得起种苗钱
static func why_not_plant(meta: MetaState, def: ItemDef) -> String:
	var why := why_not_seed(meta, def)
	return WHY_POOR if why == "" and meta.funds < fee(crop_for_seed(def)) else why


## 拖进地里的种苗（地里有、还没记生长的那几件）就地种下：它占着的格子就是这一株。
## 认不得的（不该进来的）退回仓库。返回种下的作物，一株一项（委托记数用）
static func plant_dropped(meta: MetaState) -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null:
		return out
	var n := meta.nursery
	for g in n.fields:
		for inst in g.items():
			var it := inst as ItemInstance
			if n.growth.has(it.uid) or n.gear.has(it.uid):
				continue
			if why_not_plant(meta, it.def) != "":
				g.remove(it.uid)
				if not meta.stash_item(it):
					push_error("Nursery: 退不回仓库的种苗 %s" % String(it.def.id))
				continue
			var crop := crop_for_seed(it.def)
			meta.spend_funds(fee(crop))
			n.growth[it.uid] = _start(crop, TradeKits.grafted(it))
			n.sown[String(crop)] = true
			it.state.erase(TradeKits.GRAFTED)
			n.seq += 1
			out.append(crop)
	if not out.is_empty():
		meta.changed.emit()
	return out


## 一株摆在哪：[param at] 给了（不是 -1）就那里、那个朝向；否则第一个摆得下的地方。摆不下 = {"found": false}
static func spot(g: GridInventory, def: ItemDef, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> Dictionary:
	if g == null or def == null:
		return {"found": false}
	if at.x >= 0:
		return {"found": g.can_place_def(def, at, rot), "origin": at, "rotation": rot}
	return g.find_first_fit(def, true)


## 能不能在第 [param i] 片种一株 [param crop]（[param at] 见 [method spot]）：空串 = 能
static func why_not_sow(meta: MetaState, i: int, crop: StringName, items: ItemDatabase = null, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	if meta == null or not CROPS.has(crop):
		return WHY_UNKNOWN
	var g := meta.nursery.field(i)
	if g == null:
		return WHY_UNKNOWN
	if (CROPS[crop] as Dictionary).has("food") and not meta.canteen_open():
		return WHY_CANTEEN
	var def := _product(crop, items)
	if def == null:
		return WHY_UNKNOWN
	if not bool(spot(g, def, at, rot)["found"]):
		return WHY_ROOM
	var need: Dictionary = CROPS[crop]["seed"]
	if not need.is_empty() and not NurseryPerks.seed_for(meta.nursery, crop) and seed_picks(meta, crop).is_empty():
		return WHY_SEED
	return "" if meta.funds >= fee(crop) else WHY_POOR


static func _product(crop: StringName, items: ItemDatabase) -> ItemDef:
	var id := StringName((CROPS.get(crop, {}) as Dictionary).get("product", &""))
	if id == &"":
		return null
	if items != null:
		return items.get_def(id)
	return ContentPaths.load_asset("items", String(id)) as ItemDef


## 播种一株：扣种苗、摆进地里、记下还差几局。返回原因（空 = 种上了）
static func sow(meta: MetaState, i: int, crop: StringName, items: ItemDatabase = null, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	var why := why_not_sow(meta, i, crop, items, at, rot)
	if why != "":
		return why
	meta.spend_funds(fee(crop))
	var def := _product(crop, items)
	var g := meta.nursery.field(i)
	var where := spot(g, def, at, rot)
	var grafted := false
	if NurseryPerks.seed_for(meta.nursery, crop):     # FACTION-03：先用留着的种
		meta.nursery.perks.erase(NurseryPerks.SEED)
	else:
		for it in seed_picks(meta, crop):
			grafted = grafted or TradeKits.grafted(it)
			_take(meta, it.uid)
	var inst := ItemInstance.create(def, int(where["rotation"]))
	inst.uid = meta.allocate_uid()
	g.place(inst, where["origin"], int(where["rotation"]))
	var n := meta.nursery
	n.growth[inst.uid] = _start(crop, grafted)
	n.sown[String(crop)] = true
	n.seq += 1
	meta.changed.emit()
	return ""


## 刚种下的一株还差几局。KIT-03：接穗剪标过、真带回来的那件少等 [constant TradeKits.GRAFT_CUT] 局，最少还要等 1 局
static func _start(crop: StringName, grafted: bool) -> Dictionary:
	var runs := int(CROPS[crop]["runs"])
	if not grafted:
		return {"crop": String(crop), "left": runs}
	return {"crop": String(crop), "left": maxi(1, runs - TradeKits.GRAFT_CUT), TradeKits.GRAFTED: true}


## 一局正式探索结算完：每株还没熟的近一格。同一局（[param run_id]）只推进一次。返回这回推进了没有
static func advance(meta: MetaState, run_id: String) -> bool:
	if meta == null or run_id == "" or meta.nursery.last_run == run_id:
		return false
	var n := meta.nursery
	n.last_run = run_id
	for uid in n.growth:
		var g: Dictionary = n.growth[uid]
		if int(g["left"]) > 0:
			g["left"] = int(g["left"]) - 1
	FieldGear.advance(n)
	return true


## 收获第 [param i] 片熟了的：一株的收成都放得下才收这一株，放不下的留在地里，下次再收；一株也放不下 = full。
## 返回 {"why": 原因（空 = 收了）, "crop": 收的第一种作物, "crops": {作物: 几株}, "items": 几件, "left": 放不下留着几株}。
## [param compost]：堆肥箱这一笔（[method FieldGear.compost_ok]），空 = 不交
static func harvest(meta: MetaState, i: int, items: ItemDatabase, compost: Dictionary = {}) -> Dictionary:
	var regular: Array[ItemInstance] = []
	var got := _harvest(meta, i, items, regular, compost)
	if String(got["why"]) == "" and String(got["crop"]) != "":
		NurseryPerks.after_harvest(meta, i, items, regular, got)
	return got


## 普通收获与复种共用一个生成顺序。单独保留普通产物实物，额外收成不能用作种苗。
## [param replant]：复种 —— 每株先留下种苗（在 [param regular] 里，不进仓库），剩下的整批放得下才算，放不下整体退回
static func _harvest(meta: MetaState, i: int, items: ItemDatabase, regular: Array[ItemInstance], compost: Dictionary = {}, replant: bool = false) -> Dictionary:
	var out := {"why": "", "crop": "", "crops": {}, "items": 0, "left": 0}
	if meta == null or items == null or meta.nursery.field(i) == null:
		out["why"] = WHY_UNKNOWN
		return out
	var n := meta.nursery
	var ripe := n.ripe_units(i)
	var honey := FieldGear.honey(n, i)
	if ripe.is_empty() and honey == 0:
		out["why"] = WHY_UNRIPE
		return out
	if not compost.is_empty() and not FieldGear.compost_ok(meta, i, compost):
		out["why"] = FieldGear.WHY_COMPOST
		return out
	var rng := RandomNumberGenerator.new()     # 355：少量额外收成，按流水号定（同一档读回来收一样多）
	rng.seed = hash([n.seq, i, "bonus"])
	var added: Array[ItemInstance] = []
	var took: Array[ItemInstance] = []
	var full := {}     # 放不下的那种，后面同种的不再试
	for unit in ripe:
		var crop := n.crop_of(unit.uid)
		var spec: Dictionary = CROPS.get(crop, {})
		var bonus: Dictionary = spec.get("bonus", {})
		var bd := items.get_def(StringName(bonus.get("id", &""))) if not bonus.is_empty() else null
		var lucky := bd != null and rng.randf() < float(bonus.get("chance", 0.0)) + FieldGear.bonus_chance(n, i, unit.uid)
		if full.has(crop):
			continue
		var plain: Array[ItemInstance] = []
		for _k in int(spec.get("yield", 1)):
			plain.append(_made(meta, unit.def))
		var keep := int((spec.get("seed", {}) as Dictionary).get(unit.def.id, 0)) if replant else 0
		var store: Array[ItemInstance] = plain.slice(keep)
		if lucky:
			store.append(_made(meta, bd))
		if unit.uid == int(compost.get("to", 0)):
			store.append(_made(meta, unit.def))
		if not _stash_all(meta, store):
			full[crop] = true
			if replant:
				break
			continue
		regular.append_array(plain)
		added.append_array(store)
		took.append(unit)
	var jars: Array[ItemInstance] = []
	if not (replant and not full.is_empty()):
		for _k in honey:
			jars.append(_made(meta, items.get_def(FieldGear.HONEY)))
	var jars_in := _stash_all(meta, jars)
	if (took.is_empty() and (jars.is_empty() or not jars_in)) or (replant and (took.size() < ripe.size() or not jars_in)):
		_unstash(meta, added)
		regular.clear()
		out["why"] = WHY_FULL
		return out
	if not compost.is_empty() and took.any(func(u: ItemInstance) -> bool: return u.uid == int(compost["to"])):
		_take(meta, int(compost["give"]))
	if jars_in:
		added.append_array(jars)
		FieldGear.empty_hives(n, i)
	var g := n.field(i)
	var crops := {}
	for unit in took:
		var crop := String(n.crop_of(unit.uid))
		crops[crop] = int(crops.get(crop, 0)) + 1
		g.remove(unit.uid)
		n.growth.erase(unit.uid)
	n.seq += 1
	out["crop"] = "" if crops.is_empty() else String(crops.keys()[0])
	out["crops"] = crops
	out["items"] = added.size()
	out["left"] = ripe.size() - took.size()
	meta.changed.emit()
	return out


static func _made(meta: MetaState, def: ItemDef) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	return inst


## 全放进去才算（355：食材先进食材仓库）；有一件放不下就都拿出来
static func _stash_all(meta: MetaState, list: Array[ItemInstance]) -> bool:
	for k in list.size():
		if not meta.stash_item(list[k]):
			_unstash(meta, list.slice(0, k))
			return false
	return true


static func _unstash(meta: MetaState, list: Array[ItemInstance]) -> void:
	for it in list:
		if meta.canteen.store.has_item(it.uid):
			meta.canteen.store.remove(it.uid)
		else:
			meta.warehouse.remove(it.uid)


## 预览只读，不分配 UID，不抽额外奖励。成熟株的身份、位置及朝向构成提交凭据。
static func replant_quote(meta: MetaState, i: int, items: ItemDatabase) -> Dictionary:
	if meta == null or items == null or meta.nursery.field(i) == null:
		return {"why": WHY_UNKNOWN}
	var n := meta.nursery
	var rows: Array[Dictionary] = []
	var net := 0
	var seeds := 0
	var cost := 0
	for unit in n.ripe_units(i):
		var crop := n.crop_of(unit.uid)
		var spec: Dictionary = CROPS.get(crop, {})
		if spec.is_empty() or unit.def == null or unit.def != _product(crop, items):
			return {"why": WHY_UNKNOWN}
		if spec.has("food") and not meta.canteen_open():
			return {"why": WHY_CANTEEN}
		var need: Dictionary = spec["seed"]
		var keep := int(need.get(unit.def.id, 0))
		var amount := int(spec["yield"])
		if amount < 1 or int(spec["runs"]) < 1 or keep > amount or (not need.is_empty() and (keep < 1 or need.size() != 1)):
			return {"why": WHY_SEED}
		seeds += keep
		net += amount - keep
		cost += fee(crop)
		rows.append({"uid": unit.uid, "crop": crop, "at": unit.origin, "rot": unit.rotation, "keep": keep})
	if rows.is_empty():
		return {"why": WHY_UNRIPE}
	if meta.funds < cost:
		return {"why": WHY_POOR}
	return {"why": "", "plot": i, "seq": n.seq, "rows": rows, "net": net, "seeds": seeds, "fee": cost}


## 仅在副本上执行。每株先留种，净得的整批放得下才算；种苗钱照付，不用种苗的作物也要复种。
static func apply_replant(meta: MetaState, i: int, items: ItemDatabase, expected: Dictionary, compost: Dictionary = {}) -> Dictionary:
	var quote: Dictionary = replant_quote(meta, i, items)
	if String(quote.get("why", "")) != "" or quote != expected:
		return {"why": "stale"}
	var rows: Array = quote.get("rows", [])
	var regular: Array[ItemInstance] = []
	var got: Dictionary = _harvest(meta, i, items, regular, compost, true)
	if String(got.get("why", "")) != "":
		return got
	var cursor: int = 0
	var seeds_total: int = 0
	for row: Dictionary in rows:
		var crop: StringName = row["crop"]
		var spec: Dictionary = CROPS[crop]
		var keep: int = row["keep"]
		var yield_count := int(spec["yield"])
		if cursor + yield_count > regular.size():
			return {"why": WHY_SEED}
		var product_id: StringName = StringName(spec["product"])
		for k: int in range(cursor, cursor + yield_count):
			var produced: ItemInstance = regular[k]
			if produced == null or produced.def == null or StringName(produced.def.id) != product_id:
				return {"why": WHY_SEED}
		cursor += yield_count
		seeds_total += keep
	if cursor != regular.size():
		return {"why": WHY_SEED}
	if seeds_total != int(quote.get("seeds", -1)) or regular.size() - seeds_total != int(quote.get("net", -1)):
		return {"why": WHY_SEED}
	for entry: Dictionary in rows:
		var crop: StringName = entry["crop"]
		var def := _product(crop, items)
		var spec: Dictionary = CROPS[crop]
		var at: Vector2i = entry["at"]
		var rot: int = entry["rot"]
		var inst: ItemInstance = ItemInstance.create(def, rot)
		if inst == null:
			return {"why": WHY_SEED}
		inst.uid = meta.allocate_uid()
		if not meta.nursery.field(i).place(inst, at, rot):
			return {"why": WHY_ROOM}
		meta.nursery.growth[inst.uid] = {"crop": String(crop), "left": int(spec["runs"])}
	var gross: int = int(got.get("items", 0))
	var bonus: int = gross + seeds_total - regular.size()
	if bonus < 0:
		return {"why": WHY_SEED}
	meta.spend_funds(int(quote["fee"]))
	got["bonus"] = bonus
	got["seeds"] = seeds_total
	got["plants"] = rows.size()
	NurseryPerks.remember(meta.nursery, i, StringName(String(got["crop"])))
	return got


#region 存档
func to_dict() -> Dictionary:
	var fs: Array = []
	for g in fields:
		var row := g.to_dict()
		if not gear.is_empty():
			row["items"] = (row["items"] as Array).filter(func(e: Dictionary) -> bool: return not gear.has(int(e["uid"])))
		fs.append(row)
	var gr := {}
	for uid in growth:
		gr[str(uid)] = (growth[uid] as Dictionary).duplicate()
	var out := {"fields": fs, "growth": gr, "last_run": last_run, "seq": seq}
	if not perks.is_empty():
		out["perks"] = perks.duplicate(true)
	if not gear.is_empty():
		out["gear"] = FieldGear.placed_to_list(self)
	if not shed.is_empty():
		out["shed"] = shed.duplicate(true)
	if not sown.is_empty():
		out["sown"] = sown.keys()
	return out


## 读回来。老档（`plots`：一畦一种）记下来，等 [method adopt_legacy] 每畦摆一株进对应的那片地
static func from_dict(d: Variant, items: ItemDatabase = null) -> Nursery:
	var n := Nursery.new()
	if not (d is Dictionary):
		return n
	var src := d as Dictionary
	var raw_fields: Variant = src.get("fields", null)
	if raw_fields is Array and items != null:
		n.fields.clear()
		for k in mini((raw_fields as Array).size(), MAX_PLOTS):
			var raw_g: Variant = (raw_fields as Array)[k]
			var g := GridInventory.from_dict(raw_g as Dictionary, items, FIELD) if raw_g is Dictionary else _field(k)
			g.id = FIELD_ID + k
			g.lock_all = true
			n.fields.append(g)
		if n.fields.is_empty():
			n.fields.append(_field(0))
		var gr: Dictionary = src.get("growth", {}) if src.get("growth", null) is Dictionary else {}
		for g in n.fields:
			for inst in g.items():
				var it := inst as ItemInstance
				var e: Variant = gr.get(str(it.uid), null)
				var crop := StringName(String((e as Dictionary).get("crop", ""))) if e is Dictionary else &""
				if crop == &"" or not CROPS.has(crop):
					g.remove(it.uid)     # 认不得的作物（退役了）当空地
					continue
				n.growth[it.uid] = {"crop": String(crop), "left": maxi(0, int((e as Dictionary).get("left", 0)))}
				if bool((e as Dictionary).get(NurseryPerks.FAST, false)):
					n.growth[it.uid][NurseryPerks.FAST] = true
				if bool((e as Dictionary).get(TradeKits.GRAFTED, false)):
					n.growth[it.uid][TradeKits.GRAFTED] = true
				if bool((e as Dictionary).get(FieldGear.HELPED, false)):
					n.growth[it.uid][FieldGear.HELPED] = true
	var raw: Array = src.get("plots", []) if src.get("plots", null) is Array else []
	while n.fields.size() < mini(raw.size(), MAX_PLOTS):
		n.fields.append(_field(n.fields.size()))
	for k in mini(raw.size(), MAX_PLOTS):
		if raw[k] is Dictionary:
			var crop := String(raw[k].get("crop", ""))
			if crop != "" and CROPS.has(StringName(crop)):
				n._legacy.append({"field": k, "crop": crop, "left": maxi(0, int(raw[k].get("left", 0)))})
	n.last_run = String(src.get("last_run", ""))
	n.seq = int(src.get("seq", 0))
	if src.get("perks", null) is Dictionary:
		n.perks = MapGraph.normalize(src["perks"])
	for crop in src.get("sown", []) if src.get("sown", null) is Array else []:
		if CROPS.has(StringName(String(crop))):
			n.sown[String(crop)] = true
	for uid in n.growth:
		n.sown[String(n.growth[uid]["crop"])] = true
	FieldGear.read(n, src)
	return n


## 老档那几畦：每畦种着的摆一株进对应那片地，还差几局照旧（读档时 [MetaState] 定好 uid 起点之后调）
func adopt_legacy(meta: MetaState, items: ItemDatabase) -> void:
	for e in _legacy:
		var g := field(int(e["field"]))
		var def := _product(StringName(String(e["crop"])), items)
		var where := spot(g, def)
		if g == null or not bool(where["found"]):
			continue
		var inst := ItemInstance.create(def, int(where["rotation"]))
		inst.uid = meta.allocate_uid()
		g.place(inst, where["origin"], int(where["rotation"]))
		growth[inst.uid] = {"crop": String(e["crop"]), "left": int(e["left"])}
	_legacy.clear()


## 老档读回来还有几畦等着摆（测试用）
func legacy_count() -> int:
	return _legacy.size()
#endregion


## 保留后勤页绑定的网格、原有物品引用与信号。仅收种可改变占格和实例表。
static func publish_grid(target: GridInventory, source: GridInventory) -> void:
	for item in target.items():
		if source.has_item(item.uid):
			source._items[item.uid] = item
		else:
			item.container_id = 0
	target._items = source._items
	target._occ = source._occ
	target._bag_owner = source._bag_owner
	target.place_seq = source.place_seq
