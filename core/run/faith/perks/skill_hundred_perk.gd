## SKILL-HUNDRED-01 技巧之神【百器成招】局内的那一半：哪些东西能出招、归哪一类、打多重、从哪件起手，编译时交给 [HundredArms]。
## 起手和快慢记在 [member LevelModule.god_state]（改信时跟着清掉，存档带着走）
class_name SkillHundredPerk
extends RefCounted

const CARD := HundredArms.CARD
const UP := &"god_skill_hundred_up"
const KEY := "skill_hundred"
## SKILL-HUNDRED-02 三张专精，只能拿一张；各有一张二级，数替换一级
const JUGGLE := &"god_skill_juggle"
const JUGGLE_UP := &"god_skill_juggle_up"
const HEAVY := &"god_skill_heavy"
const HEAVY_UP := &"god_skill_heavy_up"
const HOLD := &"god_skill_hold"
const HOLD_UP := &"god_skill_hold_up"

## 快慢：满速（升级才有）、常速、慢打、收手
const FAST := &"fast"
const BASE := &"base"
const SLOW := &"slow"
const REST := &"rest"

const SHIELD := &"shield"
const ARMOR := &"armor"
const WEAPON := &"weapon"
const REMEDY := &"remedy"
const FOOD := &"food"
const PART := &"component"
const MATERIAL := &"material"
const OTHER := &"other"
## 主类按这个先后取第一个
const KINDS: Array[StringName] = [SHIELD, ARMOR, WEAPON, REMEDY, FOOD, PART, MATERIAL]
const RAW_MIN := 1
const RAW_MAX := 12
## 占几格算大件（重手）
const BIG_CELLS := 4
## 至少几种主类时更容易抽到
const MANY_KINDS := 3
const MANY_WEIGHT := 1.5


static func has(lv: LevelModule) -> bool:
	return lv != null and not lv.paused and lv.has_card(CARD)


#region 起手与快慢
static func _saved(lv: LevelModule) -> Dictionary:
	var d: Variant = lv.god_state.get(KEY, {}) if lv != null else {}
	return d if d is Dictionary else {}


static func modes(lv: LevelModule) -> Array[StringName]:
	var out: Array[StringName] = [BASE, SLOW, REST]
	if lv.has_card(UP):
		out.push_front(FAST)
	return out


static func mode_of(lv: LevelModule) -> StringName:
	var all := modes(lv)
	var want := StringName(String(_saved(lv).get("mode", "")))
	return want if all.has(want) else all[0]


static func first_of(lv: LevelModule) -> int:
	return int(_saved(lv).get("first", 0))


static func _save(lv: LevelModule, key: String, value: Variant) -> void:
	var d := _saved(lv).duplicate()
	d[key] = value
	lv.god_state[KEY] = d
	lv.god_state_changed.emit()


static func set_mode(lv: LevelModule, mode: StringName) -> void:
	if has(lv) and modes(lv).has(mode):
		_save(lv, "mode", String(mode))


## 指定起手（0 = 按棋盘从上到下、从左到右）
static func set_first(lv: LevelModule, uid: int) -> void:
	if has(lv):
		_save(lv, "first", uid)


static func gap_of(lv: LevelModule, mode: StringName) -> float:
	var base := lv.god_value(CARD, "gap", 0.6)
	var best := lv.god_value(UP, "gap", 0.5) if lv.has_card(UP) else base
	match mode:
		FAST:
			return best
		SLOW:
			return best * 2.0
	return base
#endregion


#region 主类、动作细节、威力
static func kind_of(def: ItemDef) -> StringName:
	for k in KINDS:
		if def.has_tag(k) or (k == WEAPON and def.has_tag(&"staff")):
			return k
	return OTHER


static func detail_of(def: ItemDef) -> StringName:
	if def.has_tag(&"poison"):
		return HundredArms.D_POISON
	if def.has_tag(&"fire"):
		return HundredArms.D_FIRE
	if def.material in ["cloth", "leather"]:
		return HundredArms.D_WRAP
	if def.has_tag(&"heavy"):
		return HundredArms.D_HEAVY
	if def.material in ["metal", "stone"]:
		return HundredArms.D_KNOCK
	return HundredArms.D_ECHO if def.material == "clay" else HundredArms.D_LIGHT


## 这件东西出一招的原始威力。[param stats]：只算它自己和装它的包的那份属性（没有就按图纸）
static func raw_of(def: ItemDef, stats: StatSet) -> int:
	var cells := ItemVolume.cells_of(def)
	var n := 0
	match kind_of(def):
		SHIELD:
			n = 3 + floori(_stat(def, stats, BattleStats.BLOCK) / 2.0) + floori(cells / 4.0)
		ARMOR:
			n = 3 + floori(_stat(def, stats, BattleStats.MAX_ARMOR) / 30.0)
		WEAPON:
			n = 2 + floori(_stat(def, stats, BattleStats.DAMAGE) / 2.0)
		REMEDY:
			n = 3 + mini(3, floori(_heal(def) / 30.0))
		FOOD:
			n = 3 + mini(3, cells)
		PART:
			n = 3 + mini(3, cells) + (1 if def.has_tag(&"clockwork") else 0)
		MATERIAL:
			n = 2 + mini(4, cells)
		_:
			n = 3 + mini(3, floori(cells / 2.0))
	return clampi(n, RAW_MIN, RAW_MAX)


static func _stat(def: ItemDef, stats: StatSet, key: StringName) -> float:
	if stats != null:
		return maxf(0.0, StatMath.to_float(stats.total_of(key, 0)))
	return maxf(0.0, float(def.combat.base_stats.get(String(key), 0.0))) if def.combat != null else 0.0


static func _heal(def: ItemDef) -> float:
	var most := 0.0
	if def.combat == null:
		return most
	for rule in def.combat.rules:
		for e in rule.effects:
			var c := e as ChangeResource
			if c != null and c.target == CombatEffect.Target.SELF and c.resource_key == BattleStats.RES_HP:
				most = maxf(most, c.amount)
	return most
#endregion


#region 排队
## 为什么这件东西不出招（空 = 能出）
static func why_not(inst: ItemInstance, board: GridInventory, stopped: Dictionary = {}) -> StringName:
	if inst == null or inst.def == null or inst.def.is_bag:
		return &"bag"
	if inst.def.is_commission() or inst.def.is_sealed():
		return &"sealed"
	if stopped.has(inst.uid):
		return &"stopped"
	var bag := board.get_item(board.bag_of(inst.uid))
	if bag != null and (bag.def.bag_exhibit or bag.def.bag_entrust_uses > 0):
		return &"kept"
	return &""


static func stopped_in(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec != null:
		for it in spec.items:
			if it.stopped:
				out[it.source_uid] = true
	return out


## 棋盘上能出招的，按占的第一格从上到下、从左到右；[param first] 在里面就从它起
static func order(board: GridInventory, stopped: Dictionary = {}, first: int = 0) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	var at := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		if why_not(inst, board, stopped) != &"":
			continue
		var head := Vector2i(1 << 20, 1 << 20)
		for c in BattleCompiler._abs_cells(inst):
			if c.y < head.y or (c.y == head.y and c.x < head.x):
				head = c
		at[inst.uid] = head
		out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var p: Vector2i = at[a.uid]
		var q: Vector2i = at[b.uid]
		return p.y < q.y if p.y != q.y else p.x < q.x)
	for i in out.size():
		if out[i].uid == first:
			var turned: Array[ItemInstance] = out.slice(i)
			turned.append_array(out.slice(0, i))
			return turned
	return out


static func kinds_in(board: GridInventory) -> int:
	var seen := {}
	for inst in order(board):
		seen[kind_of(inst.def)] = true
	return seen.size()


static func ready_for(run: RunState) -> bool:
	return run != null and not order(run.board).is_empty()


## 专精的出现条件：杂耍要三种以上，重手要一件大的，收势要另有付耐力的武器
static func spec_ready(card: StringName, run: RunState) -> bool:
	if run == null:
		return false
	match card:
		JUGGLE:
			return kinds_in(run.board) >= MANY_KINDS
		HEAVY:
			return order(run.board).any(func(i: ItemInstance) -> bool: return is_big(i.def))
		HOLD:
			return order(run.board).any(func(i: ItemInstance) -> bool: return kind_of(i.def) == WEAPON and _pays(i.def))
	return false


static func is_big(def: ItemDef) -> bool:
	return ItemVolume.cells_of(def) >= BIG_CELLS


static func _pays(def: ItemDef) -> bool:
	if def.combat == null:
		return false
	for rule in def.combat.rules:
		for c in rule.effective_costs():
			var pay := c as ResourceCost
			if pay != null and pay.resource_key == BattleStats.RES_STAMINA and pay.amount > 0.0:
				return true
	return false


## 专精那几个数：拿了二级用二级的，没有用一级的，都没拿 = [param fallback]
static func _spec_value(lv: LevelModule, base: StringName, up: StringName, key: String, fallback: float) -> float:
	return lv.god_value(up if lv.has_card(up) else base, key, fallback) if lv.has_card(base) else fallback


static func heavy_bonus(lv: LevelModule) -> int:
	return roundi(_spec_value(lv, HEAVY, HEAVY_UP, "damage", 0.0))


## 抽牌权重的倍数：包里种类多就更常见
static func weight_mult(card: StringName, run: RunState) -> float:
	return MANY_WEIGHT if card == CARD and run != null and kinds_in(run.board) >= MANY_KINDS else 1.0


## 这一场的【百器】（没拿、收手、没有东西可用 = null）
static func arms_of(lv: LevelModule, spec: CombatantSpec, mode: StringName = &"") -> HundredArms:
	if not has(lv) or spec == null or spec.board == null:
		return null
	var pace := mode_of(lv) if mode == &"" else mode
	if pace == REST:
		return null
	var list := order(spec.board, stopped_in(spec), first_of(lv))
	if list.is_empty():
		return null
	var own := BattleCompiler.compile(spec.board)     # 只算东西自己、包和邻居给的：一局的增益、阵营轴都不进基础威力
	var e := HundredArms.new()
	for inst in list:
		e.rows.append({"uid": inst.uid, "kind": String(kind_of(inst.def)), "detail": String(detail_of(inst.def)),
			"raw": raw_of(inst.def, own.stats_of(inst.uid)), "big": is_big(inst.def)})
	e.each_sec = lv.god_value(CARD, "sec", 4.8)
	e.gap_sec = gap_of(lv, pace)
	e.cost = lv.god_value(CARD, "stamina", 2.0)
	e.finish_bonus = roundi(_spec_value(lv, JUGGLE, JUGGLE_UP, "finish", lv.god_value(CARD, "finish", 3.0)))
	e.big_bonus = heavy_bonus(lv)
	e.big_rest = _spec_value(lv, HEAVY, HEAVY_UP, "rest", 0.0)
	e.hold_every = roundi(_spec_value(lv, HOLD, HOLD_UP, "every", 0.0))
	e.hold_pct = _spec_value(lv, HOLD, HOLD_UP, "damage", 0.0)
	return e


static func rule_of(e: HundredArms) -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.ITEM_SKIPPED] as Array[StringName]
	if e.hold_every > 0:
		trig.events.append(BattleEvent.BEFORE_DAMAGE)
	trig.pulse = true
	var cad := FaithPulseCadence.new()
	cad.every_sec = HundredArms.STEP
	cad.first_sec = HundredArms.STEP
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = cad
	rule.effects.append(e)
	return rule


## 编完以后把【百器】补进参战规则
static func graft(run: RunState, spec: CombatantSpec) -> void:
	var e := arms_of(LevelModule.of(run), spec)
	if e != null:
		spec.set_rules.append(rule_of(e))
		spec.hundred = e
#endregion


#region 文字
static func kind_name(kind: StringName) -> String:
	return UiText.t("hundred.kind_" + String(kind))


## 悬浮窗的一句：「百器：顶撞 7」；没拿牌、不出招的不写
static func tip_line(run: RunState, inst: ItemInstance) -> String:
	if run == null or run.board == null or inst == null or not has(LevelModule.of(run)) or run.active_faith_id() != &"skill" or not run.board.has_item(inst.uid):
		return ""
	var why := why_not(inst, run.board, stopped_in(run.compile_player(true)))
	if why == &"bag":
		return ""
	if why != &"":
		return TipTone.tell(UiText.t("hundred.tip_" + String(why)), false)
	var raw := raw_of(inst.def, BattleCompiler.compile(run.board).stats_of(inst.uid)) + (heavy_bonus(LevelModule.of(run)) if is_big(inst.def) else 0)
	return UiText.t("hundred.tip") % [kind_name(kind_of(inst.def)), raw]
#endregion
