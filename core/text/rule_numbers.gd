## CODEX-01：百科正文里 `{rule:名字}` 的数，都从规则自己的常量里读，正文不写死
class_name RuleNumbers
extends RefCounted


## 不认识返回 null
static func of(key: String) -> Variant:
	match key:
		"trip_hp":
			return roundi((LinkedTrip.HP_MULT - 1.0) * 100.0)
		"trip_box":
			return _size(LinkedTrip.HOME_SIZE)
		"side_wait":
			return SideAreaDef.new().reopen_after
		"wagon_bed":
			return _size(WagonBed.SIZE)
		"smoke_wait":
			return SignalSmoke.WAIT
		"smoke_quiet":
			return SignalSmoke.WAIT_QUIET
		"pawn_share":
			return PawnBoard.SHARE_PCT
		"pawn_fee":
			return PawnBoard.FEE_PCT
		"slab":
			return _size(OddShop.SLAB_SIZE)
		"shelf_shown":
			return PuzzleSpot.SHELF_SHOWN
		"shelf_takes":
			return PuzzleSpot.SHELF_TAKES
		"star_heavy":
			return preload("res://core/inventory/star_items.gd").HEAVY
		"star_light":
			return preload("res://core/inventory/star_items.gd").LIGHT
		"well_layers":
			return PuzzleSpot.LAYERS
		"pry":
			return ChestRules.new().pry_cost
		"origin_xp":
			return EliteOrigin.XP_BONUS
		"ring_window":
			return Instruments.WINDOW_SEC
		"stagger_step":
			return Stagger.STEP_SEC
		"trophy_clock":
			return TrophyModule.CLOCK
		"brew_cells":
			return BrewBarrel.MIN_CELLS
		"brew_bottles":
			return BrewBarrel.BOTTLES
		"brew_carry":
			return Brews.CARRY
	return null


static func _size(v: Vector2i) -> String:
	return "%d×%d" % [v.x, v.y]
