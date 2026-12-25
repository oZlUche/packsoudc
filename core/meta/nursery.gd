## 342 B3：河滩垦户社的苗圃 —— 局外的几片地（[member MetaState.nursery]），后勤里播种、收获。
##
## 作者 2026-11-21 19:07：每片地是一块棋盘（[member fields]），作物照收成的形状一株一株摆进去，摆得下几株就种几株；
## 每种作物自己的成熟局数（[constant CROPS] 的 runs），每株各长各的（[member growth]）。田里还能摆水缸、蜂箱这些摆件（[FieldGear]）。
##
## - 一次有实际探索的正式出征结算推进一格（胜败都算，[method advance]，和这一局的其他结果同一次并入，按局号防重复）；
##   重载、没走出起点的空跑、教程局、试玩切片不推进。
## - 播种一次种一株（[method sow]），种苗钱或种子按株扣。
## - 熟了留在地里；收获（[method harvest]）一次收这一片熟了的全部：仓库放得下才收，放不下整体退回，不多给也不吞。
## - 作者 12-25：种什么都不用再拿一件原作物。白、绿的付种苗钱就能一直种；蓝色及以上的（带 "seed"）一株扣一颗专门的种子，
##   种子局内能搜到、商店能买到。从表里拖进地里也行，落在哪就长在哪（[method ghost]、[method plant_dropped]）。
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
## 作物 → {"product": 收什么（也是摆在地里的形状）, "yield": 一株收几件, "runs": 几局成熟}；
## "fee"：一株的种苗钱，比收成直接卖掉多一点，偶尔多收的也算进去，所以种来自己用划算，种来卖不赚（tests/meta/test_nursery_fee.gd 逐种验）；
## "seed"：蓝色及以上的才有，一株扣一颗的种子（带 [constant SEED_TAG]），买价同样高过收成的卖价，所以不另收种苗钱；
## "group"：在哪一栏（没写看 "food"，再没有就是药材）；
## 355：食材作物另带 "food": 类别（灰灯食堂开了才能种），"bonus": {"id": 少量额外收成, "chance": 一株多收一件的概率}
const CROPS := {
	&"bitter_leaf": {"product": &"dried_herbs", "yield": 2, "runs": 2, "fee": 5},
	&"bitter_root": {"product": &"bitter_root", "yield": 2, "runs": 3, "fee": 13},
	&"rope_hemp": {"product": &"rope_coil", "yield": 1, "runs": 3, "fee": 3},
	&"datura_flower": {"product": &"datura_flower", "yield": 2, "runs": 4, "fee": 0, "seed": &"datura_seed"},
	&"wooden_stick": {"product": &"wooden_stick", "yield": 2, "runs": 2, "fee": 11, "group": &"wood"},
	&"pine_resin": {"product": &"pine_resin", "yield": 2, "runs": 3, "fee": 5, "group": &"wood"},
	&"oak_log": {"product": &"oak_log", "yield": 2, "runs": 4, "fee": 15, "group": &"wood"},
	&"straight_ash_branch": {"product": &"straight_ash_branch", "yield": 2, "runs": 4, "fee": 25, "group": &"wood"},
	&"ironwood_branch": {"product": &"ironwood_branch", "yield": 2, "runs": 6, "fee": 0, "seed": &"ironwood_seed", "group": &"wood"},
	&"struck_timber": {"product": &"struck_timber", "yield": 2, "runs": 6, "fee": 0, "seed": &"struck_timber_seed", "group": &"wood"},
	&"sour_wheat": {"product": &"sour_wheat", "yield": 1, "runs": 2, "fee": 4, "food": &"staple", "bonus": {"id": &"golden_wheat", "chance": 0.15}},
	&"black_bean": {"product": &"black_bean", "yield": 2, "runs": 3, "fee": 5, "food": &"staple"},
	&"mountain_yam": {"product": &"mountain_yam", "yield": 2, "runs": 3, "fee": 12, "food": &"staple", "bonus": {"id": &"jade_yam", "chance": 0.15}},
	&"rice_sack": {"product": &"rice_sack", "yield": 2, "runs": 4, "fee": 11, "food": &"staple"},
	&"big_pumpkin": {"product": &"big_pumpkin", "yield": 2, "runs": 5, "fee": 21, "food": &"staple"},
	&"coarse_wheat_bundle": {"product": &"coarse_wheat_bundle", "yield": 2, "runs": 4, "fee": 24, "food": &"staple", "bonus": {"id": &"golden_wheat", "chance": 0.25}},
	&"golden_wheat": {"product": &"golden_wheat", "yield": 2, "runs": 4, "fee": 25, "food": &"staple"},
	&"jade_yam": {"product": &"jade_yam", "yield": 2, "runs": 4, "fee": 25, "food": &"staple"},
	&"wild_scallion": {"product": &"wild_scallion", "yield": 1, "runs": 2, "fee": 3, "food": &"veg"},
	&"fragrant_root": {"product": &"fragrant_root", "yield": 2, "runs": 2, "fee": 11, "food": &"veg"},
	&"long_scallion": {"product": &"long_scallion", "yield": 2, "runs": 3, "fee": 15, "food": &"veg"},
	&"turnip": {"product": &"turnip", "yield": 2, "runs": 4, "fee": 21, "food": &"veg"},
	&"bitter_endive": {"product": &"bitter_endive", "yield": 2, "runs": 2, "fee": 11, "food": &"veg"},
	&"cabbage": {"product": &"cabbage", "yield": 2, "runs": 5, "fee": 21, "food": &"veg"},
	&"mint_bundle": {"product": &"mint_bundle", "yield": 2, "runs": 3, "fee": 5, "food": &"veg"},
	&"wild_berry": {"product": &"wild_berry", "yield": 1, "runs": 2, "fee": 3, "food": &"fruit"},
	&"mountain_pear": {"product": &"mountain_pear", "yield": 2, "runs": 3, "fee": 11, "food": &"fruit"},
	&"honeydew": {"product": &"honeydew", "yield": 2, "runs": 5, "fee": 21, "food": &"fruit"},
	&"red_berry_cluster": {"product": &"red_berry_cluster", "yield": 2, "runs": 3, "fee": 11, "food": &"fruit"},
	&"honey_pomelo": {"product": &"honey_pomelo", "yield": 2, "runs": 6, "fee": 21, "food": &"fruit"},
}
const ORDER: Array[StringName] = [&"rope_hemp", &"bitter_leaf", &"bitter_root", &"datura_flower",
	&"wooden_stick", &"pine_resin", &"oak_log", &"straight_ash_branch", &"ironwood_branch", &"struck_timber",
	&"sour_wheat", &"black_bean", &"mountain_yam", &"rice_sack", &"big_pumpkin", &"coarse_wheat_bundle", &"golden_wheat", &"jade_yam",
	&"wild_scallion", &"fragrant_root", &"long_scallion", &"turnip", &"bitter_endive", &"cabbage", &"mint_bundle",
	&"wild_berry", &"mountain_pear", &"honeydew", &"red_berry_cluster", &"honey_pomelo"]
## 隐藏标签【可播种】：局里当作物看待的收成（园丁、接穗剪、换种子的、转换认它），见 [method crop_for_seed]
const PLANTABLE := &"plantable"
## 种子道具的标签（蓝色及以上作物的 "seed"）
const SEED_TAG := &"nursery_seed"
## 从表里拿起来、还没落地的那一株身上的记号（[method ghost]）：没种成就直接消失，不进仓库
const GHOST := "sow_ghost"
## 355：作物分几栏（后勤页一栏一排纸条）：药材、木料、主食、蔬菜、水果
const GROUP_HERB := &"herb"
const GROUP_WOOD := &"wood"
const GROUPS: Array[StringName] = [&"herb", &"wood", &"staple", &"veg", &"fruit"]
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
	var spec: Dictionary = CROPS.get(crop, {})
	return StringName(String(spec.get("group", spec.get("food", GROUP_HERB))))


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


## 这种作物要的种子（道具 id）；空 = 不用种子
static func seed_of(crop: StringName) -> StringName:
	return StringName(String((CROPS.get(crop, {}) as Dictionary).get("seed", "")))


## 仓库里能种 [param crop] 的种子（锁着的不算）
static func seed_picks(meta: MetaState, crop: StringName) -> Array[ItemInstance]:
	var id := seed_of(crop)
	return _loose(meta, func(it: ItemInstance) -> bool: return id != &"" and it.def.id == id)


## KIT-03：仓库里接穗剪标过的 [param crop]。种的时候先用它，不扣种苗钱也不扣种子；没有 = null
static func graft_pick(meta: MetaState, crop: StringName) -> ItemInstance:
	var got := _loose(meta, func(it: ItemInstance) -> bool: return TradeKits.grafted(it) and crop_of_product(it.def) == crop)
	return got[0] if not got.is_empty() else null


## 仓库、食材仓库里没锁、合 [param ok] 的
static func _loose(meta: MetaState, ok: Callable) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst in _seed_sources(meta):
		var it := inst as ItemInstance
		if it.def != null and not it.is_locked_by_player() and bool(ok.call(it)):
			out.append(it)
	return out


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


## 不用种子、付种苗钱就能一直种的
static func is_free(crop: StringName) -> bool:
	return CROPS.has(crop) and seed_of(crop) == &""


## 种出这件的是哪种作物；没有 = 空
static func crop_of_product(def: ItemDef) -> StringName:
	if def != null:
		for c in ORDER:
			if StringName(CROPS[c]["product"]) == def.id:
				return c
	return &""


## 这件【可播种】的收成是哪种作物（局里、集会上、转换都认它）；不是 = 空
static func crop_for_seed(def: ItemDef) -> StringName:
	return crop_of_product(def) if def != null and def.tags.has(PLANTABLE) else &""


## 这件【可播种】的收成，苗圃现在种不种得了那种作物：空串 = 能（不看种子、钱、地方）
static func why_not_seed(meta: MetaState, def: ItemDef) -> String:
	return why_not_grow(meta, crop_for_seed(def))


## 苗圃现在种不种得了 [param crop]：空串 = 能（不看种子、钱、地方）
static func why_not_grow(meta: MetaState, crop: StringName) -> String:
	if meta == null or not CROPS.has(crop):
		return WHY_UNKNOWN
	return WHY_CANTEEN if (CROPS[crop] as Dictionary).has("food") and not meta.canteen_open() else ""


## 再种一株 [param crop] 付不付得出：标过的、留着的种、种子、种苗钱，有一样就行。空串 = 付得出
static func why_not_pay(meta: MetaState, crop: StringName) -> String:
	if graft_pick(meta, crop) != null:
		return ""
	if seed_of(crop) != &"" and not NurseryPerks.seed_for(meta.nursery, crop) and seed_picks(meta, crop).is_empty():
		return WHY_SEED
	return "" if meta.funds >= fee(crop) else WHY_POOR


## 付一株的种苗钱和种子。返回种下的是不是接穗剪标过的那件（早熟）
static func _pay(meta: MetaState, crop: StringName) -> bool:
	var graft := graft_pick(meta, crop)
	if graft != null:
		_take(meta, graft.uid)
		return true
	meta.spend_funds(fee(crop))
	if NurseryPerks.seed_for(meta.nursery, crop):     # FACTION-03：先用留着的种
		meta.nursery.perks.erase(NurseryPerks.SEED)
	elif seed_of(crop) != &"":
		_take(meta, seed_picks(meta, crop)[0].uid)
	return false


## 从表里拿在手上的一株：落进地里才付钱、扣种子（[method plant_dropped]），没种成就消失
static func ghost(meta: MetaState, crop: StringName, items: ItemDatabase) -> ItemInstance:
	var inst := ItemInstance.create(_product(crop, items), 0)
	inst.uid = meta.allocate_uid()
	inst.state[GHOST] = true
	return inst


static func is_ghost(inst: ItemInstance) -> bool:
	return inst != null and bool(inst.state.get(GHOST, false))


## 现在能不能把这件拖进地里种下（不看摆不摆得下，那是棋盘的事）
static func why_not_plant(meta: MetaState, def: ItemDef) -> String:
	var crop := crop_of_product(def)
	var why := why_not_grow(meta, crop)
	return why if why != "" else why_not_pay(meta, crop)


## 拖进地里的（地里有、还没记生长的那几件）就地种下：它占着的格子就是这一株，付的和 [method sow] 一样。
## 种不了的：手上那一株（[method ghost]）直接消失，别的退回仓库。返回种下的作物，一株一项（委托记数用）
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
				if not is_ghost(it) and not meta.stash_item(it):
					push_error("Nursery: 退不回仓库的 %s" % String(it.def.id))
				continue
			var crop := crop_of_product(it.def)
			n.growth[it.uid] = _start(crop, _pay(meta, crop))
			n.sown[String(crop)] = true
			it.state.erase(GHOST)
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
	var closed := why_not_grow(meta, crop)
	if closed != "":
		return closed
	var def := _product(crop, items)
	if def == null:
		return WHY_UNKNOWN
	if not bool(spot(g, def, at, rot)["found"]):
		return WHY_ROOM
	return why_not_pay(meta, crop)


static func _product(crop: StringName, items: ItemDatabase) -> ItemDef:
	var id := StringName((CROPS.get(crop, {}) as Dictionary).get("product", &""))
	if id == &"":
		return null
	if items != null:
		return items.get_def(id)
	return ContentPaths.load_asset("items", String(id)) as ItemDef


## 播种一株：付种苗钱或种子、摆进地里、记下还差几局。返回原因（空 = 种上了）
static func sow(meta: MetaState, i: int, crop: StringName, items: ItemDatabase = null, at: Vector2i = Vector2i(-1, -1), rot: int = 0) -> String:
	var why := why_not_sow(meta, i, crop, items, at, rot)
	if why != "":
		return why
	var def := _product(crop, items)
	var g := meta.nursery.field(i)
	var where := spot(g, def, at, rot)
	var grafted := _pay(meta, crop)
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
## [param replant]：复种 —— 整批放得下才算，放不下整体退回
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
		var store: Array[ItemInstance] = plain.duplicate()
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


## 预览只读，不分配 UID，不抽额外奖励。成熟株的身份、位置及朝向构成提交凭据。"seeds" = 要用掉几颗种子
static func replant_quote(meta: MetaState, i: int, items: ItemDatabase) -> Dictionary:
	if meta == null or items == null or meta.nursery.field(i) == null:
		return {"why": WHY_UNKNOWN}
	var n := meta.nursery
	var rows: Array[Dictionary] = []
	var net := 0
	var cost := 0
	var need := {}     # 作物 → 要几颗种子
	for unit in n.ripe_units(i):
		var crop := n.crop_of(unit.uid)
		var spec: Dictionary = CROPS.get(crop, {})
		if spec.is_empty() or unit.def == null or unit.def != _product(crop, items):
			return {"why": WHY_UNKNOWN}
		var closed := why_not_grow(meta, crop)
		if closed != "":
			return {"why": closed}
		if not is_free(crop):
			need[crop] = int(need.get(crop, 0)) + 1
		net += int(spec["yield"])
		cost += fee(crop)
		rows.append({"uid": unit.uid, "crop": crop, "at": unit.origin, "rot": unit.rotation})
	if rows.is_empty():
		return {"why": WHY_UNRIPE}
	var seeds := 0
	for crop: StringName in need:
		seeds += int(need[crop])
		if seed_picks(meta, crop).size() < int(need[crop]):
			return {"why": WHY_SEED, "crop": crop}
	if meta.funds < cost:
		return {"why": WHY_POOR}
	return {"why": "", "plot": i, "seq": n.seq, "rows": rows, "net": net, "seeds": seeds, "fee": cost}


## 仅在副本上执行。收成整批放得下才算；种苗钱、种子照付，再原样种回去。
static func apply_replant(meta: MetaState, i: int, items: ItemDatabase, expected: Dictionary, compost: Dictionary = {}) -> Dictionary:
	var quote: Dictionary = replant_quote(meta, i, items)
	if String(quote.get("why", "")) != "" or quote != expected:
		return {"why": "stale"}
	var regular: Array[ItemInstance] = []
	var got: Dictionary = _harvest(meta, i, items, regular, compost, true)
	if String(got.get("why", "")) != "":
		return got
	for entry: Dictionary in quote["rows"]:
		var crop: StringName = entry["crop"]
		var inst: ItemInstance = ItemInstance.create(_product(crop, items), int(entry["rot"]))
		inst.uid = meta.allocate_uid()
		if not meta.nursery.field(i).place(inst, entry["at"], int(entry["rot"])):
			return {"why": WHY_ROOM}
		if not is_free(crop):
			_take(meta, seed_picks(meta, crop)[0].uid)
		meta.nursery.growth[inst.uid] = {"crop": String(crop), "left": int(CROPS[crop]["runs"])}
	meta.spend_funds(int(quote["fee"]))
	got["bonus"] = int(got["items"]) - regular.size()
	got["seeds"] = int(quote["seeds"])
	got["plants"] = (quote["rows"] as Array).size()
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
