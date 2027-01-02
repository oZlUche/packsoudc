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
		"wagon_wait":
			return WagonRule.new().wait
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
		"pass_sec":
			return Terrain.PASS_SEC
		"stall_forged":
			return roundi((preload("res://core/meta/front_stall.gd").FORGED_MOST - 1.0) * 100.0)
		"stall_size":
			return _size(preload("res://core/meta/front_stall.gd").SIZE)
		"pen_flags":
			return MapPen.FLAGS
		"pen_steps":
			return MapPen.STEPS
		"spec_trial":
			return Specialties.trial_rep(Commissions.faction(&"legion"))
		"spec_open":
			return Specialties.rep(Commissions.faction(&"legion"))
		"spec_price_1":
			return Specialties.PRICES[1]
		"spec_price_2":
			return Specialties.PRICES[2]
		"spec_price_3":
			return Specialties.PRICES[3]
		"transmute_min":
			return "%d%%" % Transmute.MIN_PCT
		"book_pages":
			return preload("res://core/meta/layout_book.gd").PAGES
		"ends_most":
			return LooseEnds.MOST
		"road_day":
			return SameRoad.GOLD[SameRoad.DAY]
		"road_week":
			return SameRoad.GOLD[SameRoad.WEEK]
		"bee_box":
			return _size(BeeRule.new().box)
		"bee_lid":
			return _size(BeeRule.new().lid)
		"bee_stir":
			return BeeRule.new().stir
		"bee_burst":
			return BeeRule.new().burst
		"line_belts":
			return LineBoard.BELTS
		"line_turns":
			return LineBoard.TURNS
		"line_uses":
			return LineTable.USES
		"line_cost":
			return LineTable.ACTIONS
		"sign_cells":
			return RoadSigns.WIDTH
		"sign_keep":
			return RoadSigns.KEEP
		"sign_care", "sign_onward", "sign_food", "sign_doubt", "sign_rest", "sign_me", "sign_thanks":     # 每片木片占几格
			return RoadSigns.TILES[key.trim_prefix("sign_")]
		"sign_vitality":
			return RoadSigns.FOOD_VITALITY
		"brew_cells":
			return BrewBarrel.MIN_CELLS
		"brew_bottles":
			return BrewBarrel.BOTTLES
		"brew_carry":
			return Brews.CARRY
		"chill_steps":
			return ChillRule.new().steps_per_level
		"chill_max":
			return ChillRule.new().max_level
		"chill_fire":
			return _size(ChillRule.new().fire_size)
		"root_steps":
			return RootRule.new().steps_per_root
		"root_knot":
			return RootRule.new().cells_per_knot
		"hull_period":
			return HullRule.new().period
		"hull_slide":
			return HullRule.new().slide_limit
		"fair_picks":
			return preload("res://core/meta/camp_fair.gd").PICKS
		"gallery_size":
			return _size(preload("res://core/meta/gallery.gd").SIZE)
		"yard_size":
			return _size(preload("res://core/meta/yard.gd").SIZE)
	return null


static func _size(v: Vector2i) -> String:
	return "%d×%d" % [v.x, v.y]
