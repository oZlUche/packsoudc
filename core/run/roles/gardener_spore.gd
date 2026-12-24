## GARDENER-04【菌灵】：每只菌袋自己发射孢子。面积定伤害，袋里最多的那类作物定怎么打，别的东西各附加一种效果
## （docs/plans/2026-12-18-gardener-cards.md「菌灵」）。开战前照当时的摆法编成一件参战的东西加进我方，不写回道具
class_name GardenerSpore
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
## 每格伤害：四格直射打 20 秒，和一把蓝武器的中位差不多（2026-12-23 各 60 场，见测试报告）
const DAMAGE_PER_CELL := 15.0
const PERIOD := 3.0
const AMBUSH_WAIT := 1.0
const AMBUSH_SHARE := 1.5
const FRUIT_GAP := 0.2
const HERB_GAP := 1.0
const SHELL_PCT := 20
const CRIT_DAMAGE_PCT := 20
## 白、绿、蓝、紫、金、红
const COMMON: Array[int] = [5, 8, 12, 16, 22, 30]
const STALL: Array[int] = [3, 5, 7, 9, 12, 15]
## 武器先按这几类认，都不是就算剑
const WEAPONS: Array[StringName] = [&"dagger", &"staff", &"ranged", &"polearm", &"heavy"]
const ACCESSORY: Array[StringName] = [&"trinket", &"part", &"component"]


static func on(run: RunState) -> bool:
	return run != null and run.character_id == GardenerForage.CHARACTER and RoleRules.rank(run, "spirit") > 0


## 一只菌袋现在怎么打：`{"cells", "damage"（一轮）, "period", "mode", "crops": [uid], "extras": [{"key", "value", "uid"}]}`
static func read(run: RunState, bag: ItemInstance) -> Dictionary:
	var cells := bag.def.cell_count()
	var room := {}     # 作物类别 → 占了几格
	var first := {}     # 作物类别 → 最靠上靠左的一格
	var crops := {}     # 作物类别 → [uid]
	var extras := {}     # 附加效果 → {"value", "uid"}
	for it in GardenerFungus.held(run.board, bag):
		if GardenerForage.is_crop(run.items, it.def.id):
			var g := GardenerForage._group(it.def.id)
			var top := GardenerFungus.first_cell(it)
			room[g] = int(room.get(g, 0)) + GardenerFungus.cells_in(run.board, bag, it)
			first[g] = top if not first.has(g) or top < first[g] else first[g]
			(crops.get_or_add(g, []) as Array).append(it.uid)
			continue
		var row := _extra(it)
		if not row.is_empty() and (not extras.has(row["key"]) or int(row["value"]) > int(extras[row["key"]]["value"])):
			extras[row["key"]] = row
	var mode := &"none"
	for g in room:
		if mode == &"none" or room[g] > room[mode] or (room[g] == room[mode] and first[g] < first[mode]):
			mode = g
	var list := extras.values()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["key"]) < String(b["key"]))
	var slow := 2.0 if mode == &"staple" else 1.0
	return {"cells": cells, "damage": DAMAGE_PER_CELL * cells * slow, "period": PERIOD * slow, "mode": mode, "crops": crops.get(mode, []), "extras": list}


## 作物以外的一件给什么：种子、盾、武器、配件，只归一类；别的没有
static func _extra(it: ItemInstance) -> Dictionary:
	if GardenerSeeds.is_seed(it):
		return {"key": "seed", "value": 0, "uid": it.uid}
	if it.is_benched() or it.is_broken():
		return {}
	if it.def.has_tag(BattleStats.SHIELD_TAG):
		return {"key": "shield", "value": SHELL_PCT, "uid": it.uid}
	if it.def.has_tag(&"weapon"):
		var kind := "sword"
		for w in WEAPONS:
			if it.def.has_tag(w):
				kind = String(w)
				break
		return {"key": kind, "value": (STALL if kind == "heavy" else COMMON)[clampi(it.rarity(), 0, COMMON.size() - 1)], "uid": it.uid}
	if it.def.has_any_tag(ACCESSORY):
		return {"key": "accessory", "value": CRIT_DAMAGE_PCT, "uid": it.uid}
	return {}


## 开战前：每只菌袋一件。[param mods] 是给每件参战道具的修饰（林海、套装、负重……），菌袋同样吃
static func compile(run: RunState, spec: CombatantSpec, mods: Array[StatModifier]) -> void:
	if not on(run):
		return
	for bag in GardenerFungus.bags(run.board):
		var row := read(run, bag)
		var item := CompiledItem.new()
		item.source_uid = bag.uid
		item.def_id = bag.def.id
		item.stats = StatSet.new()
		item.stats.set_base(BattleStats.HASTE, StatMath.ONE)
		item.stats.set_base(BattleStats.DAMAGE, StatMath.from_float(float(row["damage"])))
		for m in mods:
			m.apply_to(item.stats, 1)
		item.rules = _rules(row, item.stats)
		spec.add(item)


static func _rules(row: Dictionary, stats: StatSet) -> Array[AbilityRule]:
	var beat := SporeCadence.new()
	beat.seconds = float(row["period"])
	var shot := SporeShot.new()
	match row["mode"]:
		&"fruit":
			beat.burst = 2
			beat.gap = FRUIT_GAP
			shot.share = 0.5
		&"herb":
			beat.burst = 2
			beat.gap = HERB_GAP
			shot.share = 0.5
			shot.delayed = true
		&"veg":
			beat.wait = AMBUSH_WAIT
	for e: Dictionary in row["extras"]:
		var v := int(e["value"])
		match String(e["key"]):
			"seed":
				beat.sprout = true
			"shield":
				shot.shell = v
			"accessory":
				_plus(stats, BattleStats.CRIT_DAMAGE, v)
			"dagger":
				_plus(stats, BattleStats.HASTE, v)
			"sword":
				_plus(stats, BattleStats.CRIT_CHANCE, v)
			"heavy":
				shot.stall = v
			"polearm":
				shot.pierce = v
			"ranged":
				shot.follow = v
			"staff":
				shot.kindle = v
	var out: Array[AbilityRule] = [_rule(OnSchedule.new(), beat, shot)]
	if row["mode"] == &"veg":
		var early := shot.duplicate() as SporeShot
		early.share = AMBUSH_SHARE
		early.ambush = true
		var hit := OnBeforeDamage.new()
		hit.source_filter = DamageTrigger.SourceFilter.ENEMY
		hit.route_filter = DamageTrigger.RouteFilter.ATTACK
		out.append(_rule(hit, SporeAmbushCadence.new(), early))
	return out


static func _plus(stats: StatSet, key: StringName, pct: int) -> void:
	StatModifier.make(key, StatModifier.Mode.ADD, pct / 100.0).apply_to(stats, 1)


static func _rule(when: Trigger, beat: Cadence, shot: SporeShot) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = when
	r.cadence = beat
	r.effects = [shot] as Array[CombatEffect]
	return r


## 悬浮窗里来自哪一件的那段包成链接，停上去棋盘上亮出它
static func _spore_link(uid: int, item_name: String) -> String:
	return "[url=spore:%d]%s[/url]" % [uid, item_name]


## 悬浮窗：面积、伤害、间隔一行，攻击方式一行，附加效果每条写明是谁给的
static func lines(run: RunState, bag: ItemInstance) -> PackedStringArray:
	var row := read(run, bag)
	var out := PackedStringArray([UiText.t("spore.power") % [row["cells"], TextTemplate.num(row["damage"]), TextTemplate.num(row["period"])]])
	var how := UiText.t("spore.mode_" + String(row["mode"]))
	var crops: Array = row["crops"]
	if crops.is_empty():
		out.append(how)
	else:
		var crop_uid := int(crops[0])
		out.append(UiText.t("spore.from") % [how, _spore_link(crop_uid, Names.of_item(run.board.get_item(crop_uid)))])
	for e: Dictionary in row["extras"]:
		var what := UiText.t("spore." + String(e["key"]))
		var uid := int(e["uid"])
		out.append(UiText.t("spore.from") % [what if String(e["key"]) == "seed" else what % int(e["value"]), _spore_link(uid, Names.of_item(run.board.get_item(uid)))])
	return out
