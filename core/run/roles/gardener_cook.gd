## GARDENER-02 园丁的【野炊】和【药食同源】（docs/plans/2026-12-18-gardener.md「野炊」、2026-12-18-gardener-cards.md）。
##
## 一锅 1～3 件，花 1～3 步，出一件：整锅正好合上菜谱（[constant RECIPES]）的给那件实物，能带出；
## 其余是一格【野炊料理】（[constant DISH]），效果按食材类别算，写在它的 [member ItemInstance.state] 里，只在本趟有用。
## 食材分类用食堂的表，能直接吃的普通食物归「干粮」
class_name GardenerCook
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const DISH := &"gardener_dish"
const MAX_PIECES := 3
const RATION := "ration"
const CATS: Array[String] = ["staple", "veg", "fruit", "meat", RATION]
## 一件给多少（%；水果 = 战斗中每秒恢复最大生命的百分之几）
const BASE := {"staple": 15.0, "veg": 20.0, "fruit": 1.0, "meat": 10.0, RATION: 10.0}
## 同类每多一件，数值多几成
const MORE := 0.5
const STEPS := [3, 5, 7]
## 不能回锅的成品
const FINISHED: Array[StringName] = [&"vegetable_soup", &"meat_stew"]
## 整锅菜谱：食材（id，或 "raw_meat" 任意生肉）→ 成品
const RECIPES := [
	{"needs": ["long_scallion", "long_scallion"], "out": &"vegetable_soup"},
	{"needs": ["raw_meat", "long_scallion"], "out": &"meat_stew"},
]
## 特别搭配，按这个顺序只取一条。needs 里 "@类别" 是任意一件那一类
const SPECIALS := [
	{"id": "pot", "needs": ["big_pumpkin", "long_scallion", "black_bean"], "name": {"zh": "田园炖锅", "en": "Garden Hotpot"}},
	{"id": "roast", "needs": ["@meat", "mountain_pear", "mint_bundle"], "name": {"zh": "果香烤肉", "en": "Pear-Glazed Roast"}},
	{"id": "rice", "needs": ["black_bean", "long_scallion"], "name": {"zh": "葱香豆饭", "en": "Scallion Beans"}},
	{"id": "drink", "needs": ["mint_bundle", "@fruit"], "name": {"zh": "薄荷果饮", "en": "Mint Cooler"}},
	{"id": "broth", "needs": ["mountain_yam", "big_pumpkin"], "name": {"zh": "山野浓汤", "en": "Wild Yam Broth"}},
]
const POT_STEPS := 10
const DRINK_STEPS := 2
const BROTH_PCT := 30.0
const HEAL_PCT := 25
const RICE_PCT := 50


## 下锅算哪一类（不能下锅 = 空）
static func category(run: RunState, def: ItemDef) -> String:
	if def == null or def.is_commission() or def.is_unique() or OrganTraits.is_organ(def) or FINISHED.has(def.id):
		return ""
	if Canteen.is_ingredient(def):
		var c := String(Canteen.table_entry(def, Canteen.load_rules()).get("category", ""))
		if c in CATS:
			return c
	if is_medicine(run, def):
		return "veg" if RoleRules.rank(run, "herbalist") > 0 else ""
	return RATION if FoodModule.is_edible(def) else ""


## 药材作物
static func is_medicine(run: RunState, def: ItemDef) -> bool:
	return def != null and GardenerForage.is_crop(run.items, def.id) and Nursery.group_of(Nursery.crop_for_seed(def)) == Nursery.GROUP_HERB


## 棋盘上能下锅的
static func usable(run: RunState, inst: ItemInstance) -> bool:
	return inst != null and run.board.get_item(inst.uid) == inst and not inst.is_staked() and not inst.is_pinned() \
		and not inst.is_locked_by_player() and category(run, inst.def) != ""


static func _matches(run: RunState, need: String, def: ItemDef) -> bool:
	if need == "raw_meat":
		return Roast.is_raw_meat(def)
	if need.begins_with("@"):
		return category(run, def) == need.substr(1)
	return String(def.id) == need


## [param defs] 里能不能挑出 [param needs]（每件只用一次）；返回还缺哪几样
static func missing(run: RunState, needs: Array, defs: Array[ItemDef]) -> Array:
	var left := defs.duplicate()
	var out := []
	for exact in [true, false]:     # 先对死指定的，再让「任意一件」挑剩下的
		for need: String in needs:
			if (need == "raw_meat" or need.begins_with("@")) == exact:
				continue
			var hit := -1
			for i in left.size():
				if _matches(run, need, left[i]):
					hit = i
					break
			if hit < 0:
				out.append(need)
			else:
				left.remove_at(hit)
	return out


## 这一锅会出什么。空锅、混进不能下锅的 = 空。
## `{"item": 正式成品 id 或空, "name", "steps_cost", "cats", "steps", "special", "herb": 有没有药材, "seeds": 留几份种子}`
static func plan(run: RunState, defs: Array[ItemDef]) -> Dictionary:
	if defs.is_empty() or defs.size() > MAX_PIECES:
		return {}
	var cats := {}
	var herb := false
	var seeds := 0
	for d in defs:
		var c := category(run, d)
		if c == "":
			return {}
		cats[c] = int(cats.get(c, 0)) + 1
		herb = herb or is_medicine(run, d)
		if RoleRules.rank(run, "saveseed") > 0 and GardenerForage.is_crop(run.items, d.id):
			seeds += 1
	var out := {"item": &"", "name": {"zh": "野炊料理", "en": "Campfire Dish"}, "steps_cost": defs.size(), "cats": cats,
		"steps": STEPS[defs.size() - 1], "special": "", "herb": herb, "seeds": seeds}
	for r: Dictionary in RECIPES:
		if (r["needs"] as Array).size() == defs.size() and missing(run, r["needs"], defs).is_empty():
			out["item"] = r["out"]
			return out
	for s: Dictionary in SPECIALS:
		if missing(run, s["needs"], defs).is_empty():
			out["special"] = s["id"]
			out["name"] = s["name"]
			if s["id"] == "pot":
				out["steps"] = POT_STEPS
			break
	return out


## 再放什么能凑成：`[{"name": 菜名字典或成品 id, "needs": 还缺的}]`，只列放得下、锅里的都用得上的
static func hints(run: RunState, defs: Array[ItemDef]) -> Array:
	var out := []
	if defs.is_empty() or defs.size() >= MAX_PIECES:
		return out
	for r: Dictionary in RECIPES + SPECIALS:
		var needs: Array = r["needs"]
		var gap := missing(run, needs, defs)
		if needs.size() > defs.size() and gap.size() == needs.size() - defs.size():
			out.append({"name": r.get("name", r.get("out")), "needs": gap})
	return out


## 食堂的锅（大小跟着食堂的进度）里摆上 [param defs]；怎么摆都放不下 = null
static func pot(meta: MetaState, defs: Array[ItemDef]) -> GridInventory:
	var order: Array = range(defs.size())
	for turn in maxi(1, defs.size() * (defs.size() - 1)):     # 最多三件，几种先后都试一遍
		var g := GridInventory.new(Canteen.sizes(meta)["pot"], 0, false)
		if order.all(func(i: int) -> bool: return g.try_add(ItemInstance.create(defs[i]), true)):
			return g
		if defs.size() < 2:
			break
		var a := turn % (defs.size() - 1)
		var held: int = order[a]
		order[a] = order[a + 1]
		order[a + 1] = held
	return null


#region 开锅
static func can_cook(run: RunState) -> bool:
	return run != null and run.map != null and RoleRules.rank(run, "campfire") > 0 and run.character_id == GardenerForage.CHARACTER \
		and StillLoft.settled(run) and not run.in_hideout()


## 把棋盘上的 [param uids] 下锅：扣料、花步数、成品和种子落在脚下
static func cook(run: RunState, uids: Array[int]) -> bool:
	if not can_cook(run):
		return false
	var defs: Array[ItemDef] = []
	for uid in uids:
		var inst := run.board.get_item(uid)
		if not usable(run, inst) or uids.count(uid) > 1:
			return false
		defs.append(inst.def)
	var p := plan(run, defs)
	if p.is_empty():
		return false
	for uid in uids:
		run.board.remove(uid)
	run.refresh_encumbrance()
	run.wait_in_place(int(p["steps_cost"]), &"cook")
	if run.is_over():
		return true
	GardenerSeeds.hand_over(run, _serve(run, p))
	for d in defs:
		GardenerSeeds.save_from(run, d)
	return true


static func _serve(run: RunState, p: Dictionary) -> ItemInstance:
	if p["item"] != &"":
		return ItemInstance.create(run.items.get_def(p["item"]))
	var inst := ItemInstance.create(run.items.get_def(DISH))
	inst.state["dish"] = {"cats": (p["cats"] as Dictionary).duplicate(), "steps": p["steps"], "special": p["special"], "herb": p["herb"]}
	inst.state[Names.OWN_NAME] = (p["name"] as Dictionary).duplicate()
	return inst
#endregion


## 一份料理某一类给多少（没有 = 0）
static func amount(dish: Dictionary, cat: String) -> float:
	var n := int((dish["cats"] as Dictionary).get(cat, 0))
	if n <= 0:
		return 0.0
	var v: float = BASE[cat] * (1.0 + MORE * (n - 1))
	return maxf(v, BROTH_PCT) if cat == "staple" and String(dish.get("special", "")) == "broth" else v


## 一份料理的效果，一条一句
static func lines(dish: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for c in CATS:
		var v := amount(dish, c)
		if v > 0.0:
			out.append(UiText.t("garden.fx_" + c) % TextTemplate.num(v))
	var special := String(dish.get("special", ""))
	if special in ["roast", "rice", "drink"]:
		out.append(UiText.t("garden.sp_" + special))
	if bool(dish.get("herb", false)):
		out.append(UiText.t("garden.herb"))
	return out
