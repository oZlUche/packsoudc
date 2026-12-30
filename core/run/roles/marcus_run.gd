## 马库斯在一局里的专属部分（报告 478；docs/plans/2026-12-16-marcus.md）。战斗里的那一半是 [MarcusBattle]。
## 授勋的五张牌在 [MarcusAward]，盾阵的六张牌在 [MarcusShieldArray]，久经沙场的记录在 [MarcusVeteranModule]，协防在 [P07MarcusGuardRun]
class_name MarcusRun
extends RoleRun

const Roles := preload("res://core/run/role_rules.gd")

## 【军械】每层：护甲加生命上限的几分之几
const ARMOR_PER_LAYER := 0.036
## 【行军】每层装备轻百分之几，最多几层
const MARCH_PCT := 5
const MARCH_MOST := 5


func card_art() -> String:
	return "level/card_vitality"


func own_events(_promised: bool) -> Array[StringName]:
	return [&"event_marcus_roll"]


func installed(run: RunState) -> void:
	run.install_module(MarcusVeteranModule.new())


## 【久经沙场】只在没有信仰时算；【行军】什么信仰都算，乘在原操练之后
func modify(run: RunState, ctx: RunContext) -> void:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return
	var veteran := MarcusVeteranModule.of(run)
	if veteran != null and run.active_faith_id() == &"" and lv.count_of(&"card_marcus_veteran") > 0:
		var hp := BattleStats.MAX_HP
		ctx.stat_mult[hp] = float(ctx.stat_mult.get(hp, 0.0)) + veteran.total_pct()
	var layers := mini(MARCH_MOST, lv.count_of(&"card_marcus_march"))
	if layers > 0:
		ctx.weight_pct.append({
			"tags": [&"weapon", &"shield", &"armor"],
			"percent": -MARCH_PCT * layers,
			"multiply": true,
		})


func card_note(run: RunState, card_id: StringName) -> String:
	var lv := LevelModule.of(run)
	if card_id == &"card_marcus_relay" and lv != null and lv.picks_done >= lv.rules().level_cap - 1:
		return UiText.t("role.relay_done")
	return ""


func honor_added(run: RunState, stage_before: int) -> void:
	MarcusAward.settle(run, stage_before)     # MARCUS-03：论功行赏


#region 开战
func compile(run: RunState, spec: CombatantSpec) -> void:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return
	var me := MarcusBattle.of(spec)
	me.hold = Roles.rank(run, "hold")
	var steady := Roles.rank(run, "steady")
	if steady > 0 and run.board != null:
		_steady(run.board, spec, steady)
	if Roles.rank(run, "opening") > 0:
		me.directions = _directions(run.board, spec)
	var fit := Roles.rank(run, "fit")
	var combined := Roles.rank(run, "combined")
	var rotation := Roles.rank(run, "rotation")
	var formation := Roles.rank(run, "formation") > 0
	var relay := Roles.rank(run, "relay") > 0
	if fit + combined + rotation > 0 or formation or relay:
		me.team = {"fit": fit, "combined": combined, "rotation": rotation,
			"formation": formation, "relay": relay,
			"rotation_relay": Roles.rank(run, "relay_rotation") if relay else 0}
	var layers := lv.count_of(&"card_marcus_armor")
	if layers > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * ARMOR_PER_LAYER * layers)
	MarcusAward.compile(run, spec)     # MARCUS-03：旗手、论功行赏留勋、纵横战阵、各尽其才、军械保养
	var ranks := {}
	for key: String in ["discipline", "rearguard", "cover", "line", "array", "wall"]:
		ranks[key] = Roles.rank(run, key)
	MarcusShieldArray.apply(run.board, spec, ranks)     # MARCUS-02 盾阵


## 【齐步】：贴着军功牌的参战武器各在哪一边（同时贴几边取最先的）
static func _directions(board: GridInventory, spec: CombatantSpec) -> Dictionary:
	var directions := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var border := {}
	for badge: ItemInstance in board.items():
		if badge.def.id == &"legion_phalera":
			for cell in badge.cells():
				for i in directions.size():
					var neighbor: Vector2i = badge.origin + cell + directions[i]
					border[neighbor] = mini(int(border.get(neighbor, 4)), i)
	var result := {}
	for item: ItemInstance in board.items():
		if not item.def.has_tag(&"weapon") or spec.item_of(item.uid) == null:
			continue
		var first := 4
		for cell in item.cells():
			first = mini(first, int(border.get(item.origin + cell, 4)))
		if first < 4:
			result[item.uid] = first
	return result


## 【稳手】：贴着军功牌的武器，第一次打中 +12% × 层数
static func _steady(board: GridInventory, spec: CombatantSpec, layers: int) -> void:
	var border := {}
	var steady := {}
	for badge: ItemInstance in board.items():
		if badge.def.id == &"legion_phalera":
			for cell in badge.cells():
				for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					border[badge.origin + cell + direction] = true
	for it: ItemInstance in board.items():
		if it.def.has_tag(&"weapon") and spec.item_of(it.uid) != null:
			for cell in it.cells():
				if border.has(it.origin + cell):
					steady[it.uid] = 12 * layers
					break
	if not steady.is_empty():
		var amp := DamageAmp.for_items(&"marcus_steady", steady, DamageAmp.At.CONFIRMED)
		amp.once = true
		spec.amps.append(amp)
#endregion


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"round_shield"
