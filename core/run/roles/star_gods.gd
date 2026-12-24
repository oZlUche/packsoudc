## ASTRO-GOD-01（docs/plans/2026-12-17-astrologer-mutations.md「渎神」）：占星师的一张质变 —— 四条四枚、五枚的星轨改成借来的神牌。
## 不算信神：只借那一张牌本身的数，神的固有、升级和别的牌都不带。
##
## - 哪条线成了哪一张、换名冷却：占星师自己的星轨仪记在 [member StarCoreState.own]，借来的经尺和普通星轨共用一份
## - 困兽、死斗在开战编译时填；苦劳、修行动身时按那时的负重记下，头一回走到新地方才给
class_name StarGods
extends RefCounted

const Grid := preload("res://core/run/star_grid.gd")
const Items := preload("res://core/inventory/star_items.gd")
const Rules := preload("res://core/run/role_rules.gd")
const Core := preload("res://core/run/star_core_state.gd")

const GOD := &"card_astrologer_god"
const TOIL := &"god_earth_toil"
const PRACTICE := &"god_earth_practice"
const CORNERED := &"god_brute_cornered"
const DEATHFIGHT := &"god_brute_deathfight"
## 次序（A 地、B 水、C 火、D 风）→ 借来的那张
const ORDERS: Dictionary[String, StringName] = {"BADA": TOIL, "DACA": PRACTICE, "CABDC": CORNERED, "CDBAC": DEATHFIGHT}
## 这一步动身时记下的 {gold, xp}
const STEP := "star_gods_step"


static func has(run: RunState) -> bool:
	return StarColumns.has(run, GOD)


#region 读线
## 没拿牌、信了神、不是占星师 = 空。[param all] = 停用的也算上（背包里的开关要看见它）
static func rows(run: RunState, all: bool = false) -> Array:
	return ORDERS.keys().map(func(order: String) -> Dictionary: return _row(order, all or not run.star_core.disabled.has(order))) if has(run) else []


static func _row(id: String, on: bool) -> Dictionary:
	return {"id": id, "pattern": id, "boost": "", "learned": true, "available": true, "enabled": on}


## 自己的星轨仪这一刻的线；没带 = 空
static func own_lines(run: RunState) -> Array:
	var chart := Rules.bag(run, &"star_ruler")
	return Core.with_tail(Grid.read(run.board, chart.uid, "ruler", Items.LISTED, StarColumns.shut_uids(run)), StarColumns.tail(run, chart.uid)) if chart != null else []


## 自己星轨仪上每条线对上谁。拿了渎神就跟着换名冷却走，借成神牌的那条不再算普通的
static func own_hits(run: RunState, commit: bool = false) -> Array:
	var core := run.star_core
	return core.name_lines(own_lines(run), rows(run) + core.plain_rows(), core.own if has(run) else core.Distance.new(), commit, run.board)


## 每条线现在是谁（配方 id，空 = 没有）。[param commit] = 真的要用了（动身、开战），记名、记冷却
static func _named(run: RunState, commit: bool) -> Array[String]:
	var core := run.star_core
	var hits: Array = core.name_lines(own_lines(run), rows(run) + core.plain_rows(), core.own, commit, run.board)     # 没有神牌时线上是谁也记名，换过去才算换名
	if core.ready_for(run):
		hits.append_array(core.hits(run, commit))
	var out: Array[String] = []
	for hit: Dictionary in hits:
		out.append(String(hit.get("id", "")))
	return out


## 现在借到哪几张，同名只算一张
static func active(run: RunState, commit: bool = false) -> Array[StringName]:
	var out: Array[StringName] = []
	if not has(run):
		return out
	for id in _named(run, commit):
		if ORDERS.has(id) and not out.has(ORDERS[id]):
			out.append(ORDERS[id])
	return out


## 摆出来了的次序，停用的、还在等换名的也算：[次序, 还要走几点（0 = 不用等）]
static func laid_out(run: RunState) -> Array[Array]:
	var out: Array[Array] = []
	if not has(run):
		return out
	var core := run.star_core
	var pairs := [[own_lines(run), core.own]]
	if core.ready_for(run):
		pairs.append([core.lines(run), core.distance])
	for pair: Array in pairs:
		var found: Array = core.Matcher.resolve(pair[0], rows(run, true))
		for i in found.size():
			var id := String((found[i] as Dictionary).get("id", ""))
			if id != "":
				var locked: String = pair[1].locked_id(i)
				out.append([id, pair[1].remaining(i) if locked != "" and locked != id else 0])
	return out
#endregion


#region 开战
static func compile(run: RunState, spec: CombatantSpec) -> void:
	var got := active(run)
	if got.has(CORNERED):
		var rule := BruteRagePerk.new().rule_for(null)
		var rage := rule.effects[0] as BruteRage
		rage.hp_per_stack = 0.0     # 只要困兽，不积怒气
		rage.cornered_per = value(run, CORNERED, "pct")
		spec.set_rules.append(rule)
	if got.has(DEATHFIGHT):
		spec.undying_sec = maxf(spec.undying_sec, value(run, DEATHFIGHT, "sec"))


## 那张牌上写的数（一张、没升级）
static func value(run: RunState, id: StringName, key: String) -> float:
	return LevelModule.of(run).card_value(id, key)
#endregion


#region 走路
## 动身：按这时的负重记下到了给多少
static func set_out(run: RunState) -> void:
	run.map.layout_meta.erase(STEP)
	var got := active(run, true)
	var due := {}
	if got.has(TOIL):
		due["gold"] = floori(run.carry_weight() * value(run, TOIL, "pct") / 100.0)
	if got.has(PRACTICE):
		due["xp"] = floori(maxi(0, run.carry_capacity() - run.carry_weight()) * value(run, PRACTICE, "pct") / 100.0)
	if not due.is_empty():
		run.map.layout_meta[STEP] = due


static func arrived(run: RunState, first_visit: bool) -> void:
	var due: Dictionary = run.map.layout_meta.get(STEP, {})
	run.map.layout_meta.erase(STEP)
	if not first_visit or not has(run):
		return
	var said: PackedStringArray = []
	var gold := run.wallet.earn(int(due.get("gold", 0)), &"star_god") if int(due.get("gold", 0)) > 0 and run.wallet != null else 0
	if gold > 0:
		said.append(UiText.t("perk.earth_toil") % gold)
	var xp := LevelModule.of(run).gain(float(due.get("xp", 0)), LevelModule.SRC_FAITH, "star_god")
	if xp > 0.0:
		said.append(UiText.t("perk.earth_practice") % roundi(xp))
	var altar := AltarModule.of(run)
	if altar != null and not said.is_empty():
		altar.noted.emit("\n".join(said))
#endregion


#region 给玩家看的
static func god_name(run: RunState, order: String) -> String:
	var def: RunBuffDef = run.buff_defs.get(ORDERS[order], null)
	return Names.of(def) if def != null else String(ORDERS[order])


## 牌面后面：四条次序各借哪张、那张做什么；摆出来了的写明
static func now_text(run: RunState, id: StringName) -> String:
	if id != GOD or run == null or run.board == null:
		return ""
	var state := {}
	for row in laid_out(run):
		state[row[0]] = mini(int(row[1]), int(state.get(row[0], row[1])))
	var out: PackedStringArray = []
	for order in ORDERS:
		var names: PackedStringArray = []
		for letter in order:
			names.append(StarColumns.element_name(letter))
		var line := UiText.t("astro.god_row") % [UiText.t("astro.god_sep").join(names), god_name(run, order), LevelModule.of(run).card_text(ORDERS[order])]
		if state.has(order):
			line += UiText.t("astro.god_off") if run.star_core.disabled.has(order) else UiText.t("astro.god_wait") % state[order] if int(state[order]) > 0 else UiText.t("astro.god_on")
		out.append(line)
	return "\n" + "\n".join(out)


## 战前增益栏：这一场管用的两张
static func notes(run: RunState) -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	for id in active(run):
		if id == CORNERED or id == DEATHFIGHT:
			out.append(PassiveNote.make(StringName("star_god:" + String(id)), god_name(run, ORDERS.find_key(id)), 1, [], LevelModule.of(run).card_text(id)))
	return out
#endregion
