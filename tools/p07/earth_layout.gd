## P07-1M try the earth card batch just dealt with this run's own bag (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/earth_layout.gd [-- --sample=opening|levelup|short|stone]
##                                                                 <- open on one sample, click by hand, back to exit
##     godot --headless --path . --script res://tools/p07/earth_layout.gd -- --replay [--lang=zh|en]
##                                                                 <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_layout.gd -- --replay --shot=<dir> [--lang=zh|en] [--keys=a,b]
##                                                                 <- same replay, one screenshot per step (--keys = only those steps)
## Samples: "opening" is a real new run ([method start_run]: free mode, the standard kit placed by the same
## start call a new game makes, the first character, the earth god) with its opening earth batch dealt;
## "levelup" is a whole copy of it that took cards for real up to the next earth slot; the others are whole
## copies shaped as [method shape] says. The window always opens on a sample run as the pick page would
## (a stand-in page with a focused key). Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched, 1 = not. Replay also checks that every sample run, the item uid counter
## and the global random stream are untouched (button clicks play a sound from the global stream, so the
## replay mutes them).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
## Samples that may open, then those that may not (tab order of the tool)
const OPEN: Array[String] = ["opening", "levelup", "short", "stone"]
const SHUT: Array[String] = ["normal", "not_dealt", "select", "repick", "generic", "faithless"]
const KIT := "standard.tres"
const LEVEL := 6


#region samples
## The real start: free mode, the standard kit placed by [method RunState.start] (the same call a new
## game makes), the first character, the earth god. {run, seed, character, kit} or {} when it fails
static func start_run() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var chars := GameFlow.load_characters()
	var kit: LoadoutDef = null
	for k in GameFlow.load_loadouts():
		if k.resource_path.get_file() == KIT:
			kit = k
	if kit == null or chars.is_empty():
		return {}
	for seed_ in range(1, 60):
		var made := RunState.start(chapter, seed_, items, enemies, sets, kit.items.duplicate(), RunBuffs.load_all(), [] as Array[StringName], chars[0])
		if made != null:
			made.faith_defs = FaithDef.load_all()
			made.selected_faith = EarthPool.GOD
			return {"run": made, "seed": seed_, "character": chars[0].id, "kit": KIT.get_basename()}
	return {}


## An independent copy of a whole run through the save format (holder-given tables put back)
static func full_copy(from: RunState) -> RunState:
	var saved := ItemInstance._next_uid
	var copy := RunState.from_dict(from.to_dict(), from.chapter, from.items, from.enemies, from.sets)
	ItemInstance._next_uid = saved
	if copy == null:
		return null
	copy.faith_defs = from.faith_defs
	copy.buff_defs = from.buff_defs
	copy.character = from.character
	copy.player_baseline = from.player_baseline
	return copy


## Every sample run: [{key, run}] ([constant OPEN] then [constant SHUT]); [] when the run cannot start
static func make_samples() -> Array:
	var got := start_run()
	if got.is_empty():
		return []
	var base: RunState = got["run"]
	LevelModule.of(base).offer()     # the pick page shows the opening earth batch
	var up := full_copy(base)
	_level_up(up)
	var out: Array = [{"key": "opening", "run": base}, {"key": "levelup", "run": up}]
	for key in ["short", "stone"] + SHUT:
		var one := full_copy(base if key == "faithless" else up)
		shape(one, key)
		out.append({"key": key, "run": one})
	return out


## Take the opening card for real (the first one), level up to [constant LEVEL] and take every regular
## pick for real (the first card each time) until the next earth slot is dealt
static func _level_up(r: RunState) -> void:
	var lv := LevelModule.of(r)
	lv.pick(0)
	lv.xp = float(lv.rules().total_for(LEVEL))
	lv.level_seen = LEVEL
	var guard := 0
	while guard < 20 and not bool(lv.current_pick().get("qual", false)):
		lv.offer()
		lv.pick(0)
		guard += 1
	lv.offer()


static func shape(one: RunState, key: String) -> void:
	var lv := LevelModule.of(one)
	var r := lv.rules()
	match key:
		"short":     # every earth card but two taken or removed: the batch shows two
			lv.offer_ids.clear()
			var left := 0
			for cid in EarthPool.ids(r):
				if r.is_qual(cid) and lv.eligible(cid):
					left += 1
					if left > 2:
						lv.removed.append(String(cid))
			lv.offer()
		"stone":     # constructed: the first non-bag piece turned to stone (cannot be moved)
			for inst: ItemInstance in one.board.items():
				if not one.board.acts_as_bag(inst.def):
					inst.state[ItemInstance.STONE_KEY] = true
					break
		"normal":
			lv.offer_ids.clear()
			lv.picks_done -= 1
		"not_dealt":
			lv.offer_ids.clear()
		"select":
			lv.offer_ids.clear()
			lv.taken[String(EarthHeavenPerk.SELECT)] = 1
			EarthHeavenPerk.on_pick(lv, EarthHeavenPerk.SELECT)
		"repick":
			lv.offer_ids.clear()
			lv.god_state[LevelModule.REPICK_QUAL] = 1
		"generic":
			lv.offer_ids.clear()
			for cid in EarthPool.ids(r):
				if r.is_qual(cid):
					lv.taken[String(cid)] = 1
			lv.offer()
		"faithless":
			one.selected_faith = &""
#endregion


const STEPS: Array[String] = ["start", "look_rock", "look_light", "look_light_again", "look_rock_again", "move_in",
	"switch_pillar", "rotate", "out_of_bounds", "no_bag", "overlap", "undo", "restore", "back", "reopen", "page_leave",
	"stale_batch", "stale_move", "levelup", "sky_dome", "short", "stone", "shut", "compare", "close"]
const SEED := 20261215
## Pieces of the standard kit as the start places them (uids in the order the start makes them)
const SWORD := 5
const SALVE := 6
const BANDAGE := 7
const RATION := 8

var _shot := ""
var _keys: Array[String] = []
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _sample := "opening"
var _w: P07EarthLayoutWindow = null
var _page: Control = null
var _page_key: Button = null
var _host: Control = null
var _samples: Array = []
var _snap: Array[String] = []
var _uid0 := 0
var _rand0 := 0
var _frames := 0
var _i := 0
var _did := -1
var _bad := 0
var _opened := false
var _backs: Array[String] = []
var _live: RunState = null
var _old: P07EarthLayout = null


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	_sample = String(opts.get("sample", "opening"))
	if opts.has("keys"):
		for k in String(opts["keys"]).split(","):
			_keys.append(k)
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


#region replay
## Everything the practice must not touch, one string per sample (the whole run through the save format)
static func snapshot(samples: Array) -> Array[String]:
	var out: Array[String] = []
	for s in samples:
		out.append(JSON.stringify((s["run"] as RunState).to_dict()))
	return out


static func dispose(samples: Array) -> void:
	for s in samples:
		(s["run"] as RunState).dispose()
	samples.clear()


static func sample(samples: Array, key: String) -> RunState:
	for s in samples:
		if s["key"] == key:
			return s["run"]
	return null


## The run, as the record wants it: seed, map, character, kit, board and the batch on show
static func describe_run(r: RunState, kit: String) -> String:
	var lv := LevelModule.of(r)
	var pieces: Array[String] = []
	for inst: ItemInstance in r.board.items():
		pieces.append("%d %s %s r%d%s" % [inst.uid, inst.def.id, inst.origin, inst.rotation, " stone" if inst.is_stone() else ""])
	return "seed %d · map %s · character %s · kit %s · board %dx%d [%s] · batch %s · taken %s" % [r.run_seed,
		String(r.chapter.id) if r.chapter != null else "?", String(r.character.id) if r.character != null else "?", kit,
		r.board.size.x, r.board.size.y, ", ".join(pieces), lv.offer_ids, lv.taken.keys()]


func _open() -> bool:
	_samples = make_samples()
	if _samples.is_empty():
		push_error("sample run could not start")
		finish(1)
		return false
	_snap = snapshot(_samples)
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	if not _replay:
		var one := sample(_samples, _sample)
		_w = _show(one if one != null else sample(_samples, "opening"))
		if _w == null:
			push_error("the practice cannot open on %s" % _sample)
			dispose(_samples)
			finish(1)
			return false
		_w.tree_exited.connect(func():
			dispose(_samples)
			finish(0))
		return true
	_w = _show(sample(_samples, "opening"))
	return _w != null


## A fresh stand-in pick page (a focused key on it) and the window opened on it for [param r]
func _show(r: RunState) -> P07EarthLayoutWindow:
	_new_page()
	return P07EarthLayoutWindow.open(_page, r, func(why: String): _backs.append(why))


func _new_page() -> void:
	if _page != null and is_instance_valid(_page) and _page.is_inside_tree():
		_host.remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.add_child(_page)
	_page_key = Button.new()
	_page_key.text = "pick page"
	_page_key.position = Vector2(40, 40)
	_page.add_child(_page_key)
	_page_key.grab_focus()


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		return not _open()
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		_did = _i
		if not _shoots(STEPS[_i]):
			_i += 1
	elif _frames % gap == 8 and _i < STEPS.size() and _did == _i and _shoots(STEPS[_i]):
		var path := "%s/p07_1m_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _shoots(step: String) -> bool:
	return _shot != "" and (_keys.is_empty() or _keys.has(step))


func _end() -> void:
	if _live != null:
		_live.dispose()
	_expect("sample runs untouched (whole run through the save format)", snapshot(_samples) == _snap)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_mute(false)
	dispose(_samples)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


## The report holds this text (the longest fixed piece of a %-template)
func _has(key: String) -> bool:
	var best := ""
	for piece in P07EarthLayoutWindow.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return _w._report.text.contains(best)


func _press(cid: StringName) -> void:
	var key: Button = _w.card_keys.get(cid, null)
	if key != null:
		key.pressed.emit()


func _role(uid: int) -> StringName:
	return EarthHeaven.roles(_w.practice().board, true).get(uid, &"")


func _gain(uid: int, k: String) -> int:
	for row in _w.practice().gains(_w.practice().start):
		if int(row["uid"]) == uid:
			return int(row[k])
	return 0


## The change row of one piece (start layout vs practice layout, card shown)
func _change(uid: int) -> Dictionary:
	for row in _w.practice().changes():
		if int(row["uid"]) == uid:
			return row
	return {}


## A run that never opened the practice takes the shown card on the practice layout: the same numbers
func _control_ok() -> bool:
	var p := _w.practice()
	var ctl := P07EarthLayout.control(p.source(), p.shown, p.board)
	var rep: Dictionary = p.report()
	return not ctl.is_empty() and JSON.stringify(ctl) == JSON.stringify(rep["now"]["with"])


func _gone() -> bool:
	return _w == null or not is_instance_valid(_w) or _w.is_closed()


func _do(step: String) -> void:
	var opening := sample(_samples, "opening")
	match step:
		"look_rock", "look_rock_again":
			_press(EarthHeavenPerk.ROCK)
		"look_light", "look_light_again":
			_press(EarthHeavenPerk.LIGHT)
		"move_in":
			_w.move_piece(SWORD, Vector2i(1, 1))
		"switch_pillar":
			_press(EarthHeavenPerk.PILLAR)
		"rotate":
			_w.move_piece(SWORD, Vector2i(1, 1), 1)
		"out_of_bounds":
			_w.move_piece(SWORD, Vector2i(5, 4), 1)
		"no_bag":
			_w.move_piece(BANDAGE, Vector2i(6, 0))
		"overlap":
			_w.move_piece(RATION, Vector2i(2, 0))
		"undo":
			(_w.controls.get_child(0) as Button).pressed.emit()
		"restore":
			_w.restore_key.pressed.emit()
		"back":
			_w.back_key.pressed.emit()
		"reopen":
			_w = _show(opening)
		"page_leave":
			_page.queue_free()
			_host.remove_child(_page)
		"stale_batch":
			_live = full_copy(sample(_samples, "short"))
			_live.faith_rerolls = 1
			_w = _show(_live)
			_press(EarthHeavenPerk.ECHO)
			_old = _w.practice()
			LevelModule.of(_live).reroll()     # the pick page rerolls under the window
		"stale_move":
			_live.dispose()
			_live = full_copy(opening)
			_w = _show(_live)
			_press(EarthHeavenPerk.ROCK)
			var moved := _live.board.remove(RATION)
			_live.board.place(moved, Vector2i(4, 1), 0)     # the live bag changes under the window
		"levelup":
			_w = _show(sample(_samples, "levelup"))
			_press(EarthHeavenPerk.ROCK_UP)
		"sky_dome":
			_w.move_piece(SALVE, Vector2i(3, 2))
			_press(EarthHeavenPerk.SKY)
		"short":
			_w.back_key.pressed.emit()
			_w = _show(sample(_samples, "short"))
		"stone":
			_w.back_key.pressed.emit()
			_w = _show(sample(_samples, "stone"))
			_w.move_piece(SWORD, Vector2i(1, 1))
		"close":
			if not _gone():
				_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	var p := _w.practice() if _w != null and is_instance_valid(_w) else null
	match step:
		"start":
			print("   RUN ", describe_run(opening, KIT.get_basename()))
			var chips: Array = _w.card_keys.keys()
			_expect("opening batch in dealt order, badge on, nothing shown, no earth card taken",
				chips == Array(LevelModule.of(opening).offer_ids).map(func(x): return StringName(x)) and _w._badge.text == P07EarthLayoutWindow.tx("badge")
				and p.shown == &"" and _has("pick_hint") and _w._taken.text == P07EarthLayoutWindow.tx("taken") % P07EarthLayoutWindow.tx("none"))
			_expect("practice board = the run's bag (same pieces, cells, rotations); restore off",
				JSON.stringify(p.board.to_dict()) == JSON.stringify(opening.board.to_dict()) and _w.restore_key.disabled)
		"look_rock":
			print("   gains ", p.gains(p.start))
			_expect("rock on the run's layout: short sword +24, salve / bandage / ration +8 (all on the edge)",
				p.shown == EarthHeavenPerk.ROCK and _gain(SWORD, "armor") == 24 and _gain(SALVE, "armor") == 8 and _gain(BANDAGE, "armor") == 8
				and _gain(RATION, "armor") == 8 and _has("r_sure") and _has("r_same"))
			_expect("a run that never opened the practice takes rock: the same numbers", _control_ok())
		"look_light":
			_expect("light: no piece gets per-piece numbers, card text shown", p.shown == EarthHeavenPerk.LIGHT and p.gains(p.start).is_empty()
				and _has("r_none") and not (_w.card_keys[EarthHeavenPerk.ROCK] as Button).button_pressed)
		"look_light_again":
			_expect("light again hides it", p.shown == &"" and _has("pick_hint"))
		"look_rock_again":
			_expect("rock again: the same numbers from the same unpicked start", p.shown == EarthHeavenPerk.ROCK and _gain(SWORD, "armor") == 24
				and LevelModule.of(opening).pending() == 1)
		"move_in":
			var row := _change(SWORD)
			print("   sword ", row)
			_expect("short sword inward: edge -> pillar layer, loses the rock armor", _role(SWORD) == EarthHeaven.PILLAR
				and row.get("lost", false) and int(row["now"].get("armor", 0)) == 0 and _has("r_moved") and not _w.restore_key.disabled)
		"switch_pillar":
			var row := _change(SWORD)
			print("   sword ", row)
			_expect("pillar: layout kept; on the run's layout nobody, now the sword gets random boons", p.shown == EarthHeavenPerk.PILLAR
				and _role(SWORD) == EarthHeaven.PILLAR and p.gains(p.start).is_empty() and row.get("gained", false) and int(row["now"].get("boons", 0)) > 0
				and _has("r_maybe"))
			_expect("a run that never opened the practice takes pillar on this layout: the same numbers", _control_ok())
		"rotate":
			var inst := p.board.get_item(SWORD)
			_expect("rotate the sword in place: lying flat, still pillar", inst.rotation == 1 and _role(SWORD) == EarthHeaven.PILLAR)
		"out_of_bounds":
			_expect("off the board edge refused, nothing moved", p.reason == "trial.invalid" and p.board.get_item(SWORD).origin == Vector2i(1, 1)
				and _w._hint.text == UiText.t("trial.invalid"))
		"no_bag":
			_expect("a cell with no bag under it refused", p.reason == "trial.invalid" and p.board.get_item(BANDAGE).origin == Vector2i(2, 0))
		"overlap":
			_expect("ration onto the bandage: the bandage is pushed out of the bag (tray), listed", p.bench() == [BANDAGE]
				and p.board.get_item(RATION).origin == Vector2i(2, 0) and _change(BANDAGE).get("role", &"x") == &"")
		"undo":
			_expect("undo: bandage and ration back", p.bench().is_empty() and p.board.get_item(BANDAGE).origin == Vector2i(2, 0)
				and p.board.get_item(RATION).origin == Vector2i(3, 0))
		"restore":
			print("   restore: board==start %s · shown %s · key off %s · same %s · flash %s" % [JSON.stringify(p.board.to_dict()) == JSON.stringify(p.start.to_dict()),
				p.shown, _w.restore_key.disabled, _has("r_same"), _w.flash])
			_expect("restore: the run's layout again, pillar still shown, restore off", JSON.stringify(p.board.to_dict()) == JSON.stringify(p.start.to_dict())
				and p.shown == EarthHeavenPerk.PILLAR and _w.restore_key.disabled and _has("r_same"))
		"back":
			_expect("back: window gone, told once with \"\", focus back on the page, practice dropped", _gone() and _backs == [""]
				and _page_key.has_focus() and (p == null or p.is_closed()))
			_expect("the run is as it was (same pick owed, same batch, same bag)", snapshot(_samples) == _snap)
		"reopen":
			_expect("reopen: same batch, nothing shown, the run's layout", p.shown == &"" and Array(p.cards) == LevelModule.of(opening).offer_ids.map(func(x): return StringName(x))
				and JSON.stringify(p.board.to_dict()) == JSON.stringify(opening.board.to_dict()))
		"page_leave":
			_expect("the page leaves: window gone at once, told stale", _gone() and _backs.back() == P07EarthLayout.R_STALE)
		"stale_batch":
			var lv := LevelModule.of(_live)
			var again := _old.look(EarthHeavenPerk.LIGHT)
			print("   new batch ", lv.offer_ids)
			_expect("live reroll under the window: closed at once, told stale", _gone() and _backs.back() == P07EarthLayout.R_STALE)
			_expect("a card of the old batch that is in the new batch too is refused (stale)", again.is_empty() and _old.reason == P07EarthLayout.R_STALE
				and lv.offer_ids.has(String(EarthHeavenPerk.LIGHT)))
		"stale_move":
			_expect("a piece moved in the live bag: closed at once, told stale", _gone() and _backs.back() == P07EarthLayout.R_STALE)
		"levelup":
			var lu := sample(_samples, "levelup")
			print("   RUN ", describe_run(lu, KIT.get_basename()))
			print("   gains ", p.gains(p.start))
			_expect("levelup: the batch dealt, taken earth cards listed, the upgrade shown with its numbers",
				_w.card_keys.keys() == Array(LevelModule.of(lu).offer_ids).map(func(x): return StringName(x)) and _w._taken.text.contains(_w.card_name(EarthHeavenPerk.ROCK))
				and p.shown == EarthHeavenPerk.ROCK_UP and _gain(SWORD, "armor") > 0 and _control_ok())
		"sky_dome":
			var row := _change(SALVE)
			print("   salve ", row)
			_expect("salve to the centre: dome layer, sky gives it true damage", _role(SALVE) == EarthHeaven.DOME and row.get("gained", false)
				and int(row["now"].get("sky", 0)) > 0 and _has("r_moved") and _control_ok())
		"short":
			_expect("short pool: two cards on show, both earth", _w.card_keys.size() == 2 and p.cards.size() == 2)
		"stone":
			var stone_ok := p.reason == "trial.locked"
			_w.move_piece(SALVE, Vector2i(0, 1))
			_expect("stone piece cannot move, and nothing can be dropped on it", stone_ok and p.reason == "trial.locked"
				and p.board.get_item(SWORD).origin == Vector2i(0, 0))
		"shut":
			_w.back_key.pressed.emit()
			var want := {"normal": P07EarthLayout.R_NORMAL, "not_dealt": P07EarthLayout.R_NOT_DEALT, "select": P07EarthLayout.R_SPECIAL,
				"repick": P07EarthLayout.R_REPICK, "generic": P07EarthLayout.R_GENERIC, "faithless": P07EarthLayout.R_NOT_EARTH}
			for key in SHUT:
				var r := sample(_samples, key)
				var kids := _page.get_child_count()
				var w := P07EarthLayoutWindow.open(_page, r)
				print("   %s: %s" % [key, P07EarthLayout.why_not(r)])
				_expect("%s does not open (%s), nothing added to the page" % [key, want[key]], w == null and P07EarthLayout.why_not(r) == want[key]
					and _page.get_child_count() == kids)
		"compare":
			_compare(opening)
		"close":
			_expect("closed", _gone())


## A run that previewed (every card, moves, undo, restore, back) and then picked vs a run that just picked
func _compare(opening: RunState) -> void:
	var a := full_copy(opening)
	var b := full_copy(opening)
	var w := _show(a)
	for cid in w.practice().cards:
		w.look_card(cid)
	w.move_piece(SWORD, Vector2i(1, 1))
	w.move_piece(RATION, Vector2i(2, 0))
	w._undo()
	w.restore()
	w.back_key.pressed.emit()
	var la := LevelModule.of(a)
	var lb := LevelModule.of(b)
	var same_before := JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict())
	la.pick(la.offer().find(EarthHeavenPerk.ROCK))
	lb.pick(lb.offer().find(EarthHeavenPerk.ROCK))
	var next_a := _next_batch(a)
	var next_b := _next_batch(b)
	var saved := ItemInstance._next_uid
	var ra := RunState.from_dict(a.to_dict(), a.chapter, a.items, a.enemies, a.sets)
	var rb := RunState.from_dict(b.to_dict(), b.chapter, b.items, b.enemies, b.sets)
	ItemInstance._next_uid = saved
	print("   next batch with preview %s · without %s" % [next_a, next_b])
	_expect("previewed then picked = just picked: whole run (bag, level, rerolls, draws, streams) the same before and after",
		same_before and JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict()) and la.rerolls_used == lb.rerolls_used)
	_expect("the next batch is the same", next_a == next_b and not next_a.is_empty())
	_expect("save and load: the same", JSON.stringify(ra.to_dict()) == JSON.stringify(rb.to_dict()))
	for r in [a, b, ra, rb]:
		(r as RunState).dispose()


## Level once more and deal: the next batch the pick page would show
## Level up (regular picks taken, the first card each time) until the next earth slot and deal it:
## the next batch the pick page would show
static func _next_batch(r: RunState) -> Array[String]:
	var lv := LevelModule.of(r)
	for _n in 10:
		lv.xp = float(lv.rules().total_for(lv.level() + 1))
		lv.level_seen = lv.level()
		var guard := 0
		while guard < 20 and lv.pending() > 0 and not bool(lv.current_pick().get("qual", false)):
			lv.offer()
			lv.pick(0)
			guard += 1
		if lv.pending() > 0:
			break
	lv.offer()
	return lv.offer_ids.duplicate()
#endregion
