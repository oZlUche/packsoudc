## GARDENER-02 园丁一局的账：田地和种子跟着花掉的步数长、吃下的野炊料理倒数、【药食同源】存着的那一次治疗、【复种】选的方向。
## 规则分在三处：[GardenerField]（田地、林海）、[GardenerSeeds]（种子）、[GardenerCook]（野炊）。田地本身记在地图上，不在这里。
## 不拿园丁的牌就什么都不做、不存东西。取它用 [method of]
class_name GardenModule
extends RunModule

const RoleRules := preload("res://core/run/role_rules.gd")
const ID := &"garden"
const RESOW_CARD := &"card_gardener_resow"

## 田地、种子、料理、存着的治疗变了
signal garden_changed()
## 包里的种子长回作物了
signal matured(crops: Array[ItemInstance])
## 【随行苗圃】到了新的空白点，自动种下
signal carried(crop: StringName)

## 菌袋长了格或寄生了别的包（[method GardenerFungus.visit]）
signal spread(events: Array[Dictionary])

## 【复种】的方向（[constant GardenerField.STAY] / [constant GardenerField.CARRY_ON]，没选 = 空）
var resow := ""
## 吃下的料理，每条 = 料理的 dish 加 `left` 还剩几步、`name` 菜名
var dishes: Array[Dictionary] = []
## 存着一次「生命降到一半时恢复」，下一场战斗用掉
var remedy := false
## 行动钟长到哪了
var _mark := -1
var _wired: RunState = null
## 听着这一局的走动没有（只有园丁听）
var _hooked := false
## 这次编译里给每件参战道具的修饰
var _mods: Array[StatModifier] = []


static func of(run: RunState) -> GardenModule:
	return run.module(ID) as GardenModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null or run.travel == null:
		return
	_run = run
	if _wired == run:
		return
	_wired = run
	_mark = run.travel.clock.total if run.travel.clock != null else 0
	if run.character_id != GardenerForage.CHARACTER:
		return
	_hooked = true
	run.walking.connect(_on_walking)
	run.stepped.connect(_on_stepped)
	run.travel.waited.connect(_on_waited)
	run.travel.moved.connect(_on_moved)
	run.events.battle_finished.connect(_on_battle)
	LevelModule.of(run).picked.connect(_on_picked)


func dispose() -> void:
	if _hooked:
		_wired.walking.disconnect(_on_walking)
		_wired.stepped.disconnect(_on_stepped)
		_wired.travel.waited.disconnect(_on_waited)
		_wired.travel.moved.disconnect(_on_moved)
		_wired.events.battle_finished.disconnect(_on_battle)
		LevelModule.of(_wired).picked.disconnect(_on_picked)
	_hooked = false
	_wired = null
	super()


func to_dict() -> Dictionary:
	if resow == "" and dishes.is_empty() and not remedy:
		return {}
	return {"resow": resow, "dishes": dishes.duplicate(true), "remedy": remedy}


func restore(d: Dictionary) -> void:
	resow = String(d.get("resow", ""))
	remedy = bool(d.get("remedy", false))
	dishes.clear()
	for e in d.get("dishes", []):
		if e is Dictionary:
			dishes.append((e as Dictionary).duplicate(true))


func changed() -> void:
	garden_changed.emit()


## 园丁的培育现在走不走（改信、等级模块停了就停）
func growing() -> bool:
	if paused or _run == null or _run.character_id != GardenerForage.CHARACTER or _run.active_faith_id() != &"":
		return false
	var lv := LevelModule.of(_run)
	return lv != null and not lv.paused


## 拿到【共生菌袋】：菌袋落在脚下
func _on_picked(card: StringName) -> void:
	if card == GardenerFungus.BAG_CARD:
		GardenerFungus.give(_run)


#region 走表
func _on_walking(_intent: MoveIntent) -> void:
	_sync()


func _on_stepped(_id: int, _reason: StringName) -> void:
	_sync()


func _on_waited(_actions: int) -> void:
	_sync()


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	_sync()
	if intent.kind != MoveIntent.STEP or not growing():
		return
	if _run.travel.last_fresh:     # GARDENER-04：菌袋每走到一个新地方攒一点
		var grew := GardenerFungus.visit(_run, _run.map.get_node(intent.to_id))
		if not grew.is_empty():
			_run.refresh_encumbrance()
			spread.emit(grew)
	var crop := GardenerField.carry_in(_run)
	if crop != &"":
		carried.emit(crop)


## 从上次到现在实际花掉的步数，一次结清（免费的步不算）
func _sync() -> void:
	if paused or _run.travel.clock == null:
		return
	var n := _run.travel.clock.total - _mark
	_mark = _run.travel.clock.total
	if n <= 0:
		return
	for i in range(dishes.size() - 1, -1, -1):
		dishes[i]["left"] = int(dishes[i]["left"]) - n
		if int(dishes[i]["left"]) <= 0:
			dishes.remove_at(i)
	if growing():
		GardenerField.grow(_run, n)
		note_grown(GardenerSeeds.grow(_run, n))
	garden_changed.emit()


func pause_changed() -> void:
	if _run != null and _run.travel != null and _run.travel.clock != null:
		_mark = _run.travel.clock.total     # 停着的时候花掉的不补


## 整理完背包：熟了没地方放的种子再试一次
func tidy() -> void:
	if growing():
		note_grown(GardenerSeeds.settle(_run))


func note_grown(crops: Array[ItemInstance]) -> void:
	if crops.is_empty():
		return
	_run.refresh_encumbrance()
	matured.emit(crops)
#endregion


## 选牌页接在牌面后面的「现在」
static func now_line(run: RunState, card_id: StringName) -> String:
	var mod := of(run)
	if mod == null:
		return ""
	if card_id == &"card_gardener_woods":
		return UiText.t("garden.now_woods") % (int(GardenerField.shares(run)["total"]) * GardenerField.WOODS_PCT)
	if card_id == RESOW_CARD and mod.resow != "":
		return UiText.t("garden.now_" + mod.resow)
	return ""


## 【复种】头一次选的方向，之后不变
func choose_resow(direction: int) -> void:
	if resow == "":
		resow = GardenerField.CARRY_ON if direction == 1 else GardenerField.STAY


#region 吃
static func can_eat_dish(run: RunState, inst: ItemInstance) -> bool:
	return of(run) != null and inst != null and inst.state.has("dish") and run.board != null and run.board.get_item(inst.uid) == inst


## 吃下一份野炊料理。返回菜名和效果 `{"name", "steps", "lines", "cured"}`
func eat_dish(inst: ItemInstance) -> Dictionary:
	if not can_eat_dish(_run, inst):
		return {}
	var e: Dictionary = (inst.state["dish"] as Dictionary).duplicate(true)
	e["left"] = int(e["steps"])
	e["name"] = (inst.state.get(Names.OWN_NAME, {}) as Dictionary).duplicate()
	var cured := &""
	if String(e.get("special", "")) == "drink":
		cured = _cleanse()
		if cured == &"":
			e["left"] = int(e["left"]) + GardenerCook.DRINK_STEPS
	_run.board.remove(inst.uid)
	dishes.append(e)
	GardenerCards.on_eat(_run)     # GARDENER-03
	if bool(e.get("herb", false)):
		var by_herb := _medicate()
		if by_herb != &"":
			cured = by_herb
	_run.refresh_encumbrance()
	garden_changed.emit()
	return {"name": Names.of_item(inst), "steps": int(e["left"]), "lines": GardenerCook.lines(e), "cured": cured}


## 能不能直接服用（【药食同源】，完整药材作物）
static func can_take(run: RunState, inst: ItemInstance) -> bool:
	return run != null and inst != null and run.character_id == GardenerForage.CHARACTER and RoleRules.rank(run, "herbalist") > 0 \
		and run.board != null and run.board.get_item(inst.uid) == inst and not inst.is_staked() \
		and GardenerCook.is_medicine(run, inst.def) and not ShopSession.blocks(run, inst.uid)


## 服用药材。返回清掉的状态 id（没得清 = 空，改存一次治疗）；`ok` 有没有吃成
func take(inst: ItemInstance) -> Dictionary:
	if not can_take(_run, inst):
		return {"ok": false}
	_run.board.remove(inst.uid)
	var cured := _medicate()
	GardenerSeeds.save_from(_run, inst.def)
	GardenerCards.on_eat(_run)     # GARDENER-03
	_run.refresh_encumbrance()
	garden_changed.emit()
	return {"ok": true, "cured": cured}


func _medicate() -> StringName:
	var cured := _cleanse()
	if cured == &"":
		remedy = true
	return cured


## 清掉最早的一个能解除的持续负面效果。返回清了哪个
func _cleanse() -> StringName:
	var buffs := BuffModule.of(_run)
	var bid := ailment(_run)
	if bid != &"":
		buffs.remove(bid)
	return bid


## 身上最早的、会到期、只有坏处的地图状态（没有 = 空）
static func ailment(run: RunState) -> StringName:
	for e in BuffModule.entries_of(run):
		var def: RunBuffDef = run.buff_defs.get(StringName(String(e["id"])), null)
		if def == null or int(e["left"]) < 0 or def.mods.is_empty():
			continue
		if def.mods.all(func(m: StatModifier) -> bool: return m.amount < 0.0):
			return def.id
	return &""
#endregion


#region 进战斗
## 现在每一类给多少：同类取最高的那份
func bonus(cat: String) -> float:
	var best := 0.0
	for d in dishes:
		best = maxf(best, GardenerCook.amount(d, cat))
	return best


## 一份吃下的料理：效果和还剩几步
static func dish_text(d: Dictionary) -> String:
	return "\n".join(PackedStringArray(GardenerCook.lines(d) + [UiText.t("garden.dish_left") % int(d["left"])]))


func has_special(id_: String) -> bool:
	return dishes.any(func(d: Dictionary) -> bool: return String(d.get("special", "")) == id_)


## 编译前：料理的百分比、林海
func compile_into(input: CompileInput) -> void:
	_mods = input.mods     # 后面还会有人往里加，留着这张表给菌灵用
	if paused or _run.character_id != GardenerForage.CHARACTER:
		return
	var mult := StatModifier.Mode.MULT
	for pair in [["staple", BattleStats.MAX_STAMINA], ["veg", BattleStats.REGEN_STAMINA], [GardenerCook.RATION, BattleStats.MAX_HP]]:
		if bonus(pair[0]) > 0.0:
			input.baseline_mods.append(StatModifier.make(pair[1], mult, bonus(pair[0])))
	if bonus("meat") > 0.0:
		input.mods.append(StatModifier.make(BattleStats.DAMAGE, mult, bonus("meat")))
	for i in dishes.size():
		input.notes.append(PassiveNote.make(StringName("dish:%d" % i), Names.pick(dishes[i]["name"], ""), 1, [], dish_text(dishes[i])))
	if remedy:
		input.notes.append(PassiveNote.make(&"garden:remedy", UiText.t("garden.remedy"), 1, [], UiText.t("garden.herb_heal")))
	if RoleRules.rank(_run, "woods") > 0:
		var pct := float(int(GardenerField.shares(_run)["total"]) * GardenerField.WOODS_PCT)
		if pct > 0.0:
			var hit := StatModifier.make(BattleStats.DAMAGE, mult, pct)
			var rest := StatModifier.make(BattleStats.REGEN_STAMINA, mult, pct)
			input.mods.append(hit)
			input.baseline_mods.append(rest)
			BattlePassives.card_note(input, LevelModule.of(_run), &"card_gardener_woods", [hit, rest])


## 编好之后：回血、降到一半时的治疗、首件耗耐武器的首次减耗
func finish(spec: CombatantSpec) -> void:
	if paused:
		return
	GardenerSpore.compile(_run, spec, _mods)     # GARDENER-04
	spec.meal_regen_hp_pct += bonus("fruit")
	for on in [remedy, has_special("roast")]:
		if on:
			spec.set_rules.append(_half_heal())
	if has_special("rice"):
		spec.first_cost_pct = 100 - roundi((100 - spec.first_cost_pct) * (100 - GardenerCook.RICE_PCT) / 100.0)     # 和【配菜】相乘


static func _half_heal() -> AbilityRule:
	var r := AbilityRule.new()
	var when := OnResourceBelow.new()
	when.percent = 50
	r.trigger = when
	r.cadence = Always.new()
	r.costs = [UsesCost.new()] as Array[Cost]
	var heal := HealMissing.new()
	heal.percent = GardenerCook.HEAL_PCT
	r.effects = [heal] as Array[CombatEffect]
	return r


func _on_battle(_n: MapNode, _r: BattleResult, _won: bool) -> void:
	if remedy:
		remedy = false
		garden_changed.emit()
#endregion
