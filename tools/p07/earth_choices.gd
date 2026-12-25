## P07-1I pick one earth card, then try moving a piece (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/earth_choices.gd                    <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_choices.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_choices.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
## Samples: the opening one is the run tools/p07/earth_pool.gd make() starts (free mode, real card table,
## never saved); the others are level-state copies of it set up as [constant SAMPLES] says. All share a
## 7x7 practice board with borrowed real pieces ([constant KIT], uids borrowed from [constant UID_BASE] and handed
## back). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched, 1 = not.
## Replay also checks that every sample run, the item uid counter and the global random stream are
## untouched (button clicks play a sound picked from the global stream, so the replay mutes them).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
## Tab order. opening = the run's opening earth card; same_level = level 6 owes a regular pick and an
## earth slot (regular first); upgrade = rock taken, second earth slot (upgrades of taken cards only);
## pillar = pillar taken, a regular pick (pillar_sky becomes drawable); exhausted = every earth card and
## upgrade taken, earth slot (generic cards instead); select = select owed before an earth slot
const SAMPLES: Array[String] = ["opening", "same_level", "upgrade", "pillar", "exhausted", "select"]
const BOARD := Vector2i(7, 7)
## Borrowed pieces: [item id, cell, rotation]. Start layers: shield + knife on the edge (ground),
## longsword + twin axes (6 cells; twin blades are 4 since v14.67) in the middle rings (pillar), leather armor over the centre (dome)
const KIT := [[&"round_shield", Vector2i(0, 0), 0], [&"longsword", Vector2i(1, 2), 0], [&"twin_axes", Vector2i(4, 1), 0],
	[&"leather_armor", Vector2i(2, 3), 1], [&"knife", Vector2i(6, 5), 0]]
const UID_BASE := 1_600_000_000
const STEPS: Array[String] = ["start", "look_a", "look_b", "look_b_again", "look_a2", "stale", "confirm_a", "confirm_again",
	"move_out", "illegal", "keep", "move_in", "retry", "same_level", "upgrade", "pillar", "exhausted", "select", "close"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07EarthChoicesWindow = null
var _gone := false
var _opened := false
var _host: Control = null
var _samples: Array = []
var _snap: Array[String] = []
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _a := &""
var _b := &""
var _cards0: Array = []


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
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


#region samples
## The sample runs, in tab order: [{key, run}]. "opening" is the run earth_pool.make() starts (free mode,
## real card table, seed and character); the others are level-state copies of it ([method P07EarthChoices.copy_run])
## set up as [constant SAMPLES] says. Empty if the run could not start
static func make_samples() -> Array:
	var base := P.make("default")
	if base == null:
		return []
	base.board = practice_board(base)
	var out: Array = []
	for key in SAMPLES:
		var one := base if key == "opening" else P07EarthChoices.copy_run(base)
		_set_up(LevelModule.of(one), key)
		out.append({"key": key, "run": one})
	if base.module(LevelModule.ID) == null or not LevelModule.of(base).current_pick().get("qual", false):
		return []
	return out


static func _set_up(lv: LevelModule, key: String) -> void:
	match key:
		"same_level":
			_at_level(lv, 6, 4, 1)
			lv.taken[String(EarthHeavenPerk.ROCK)] = 1
		"upgrade":
			_at_level(lv, 6, 5, 1)
			lv.taken[String(EarthHeavenPerk.ROCK)] = 1
		"pillar":
			_at_level(lv, 2, 0, 1)
			lv.taken[String(EarthHeavenPerk.PILLAR)] = 1
		"exhausted":
			_at_level(lv, 6, 5, 1)
			var r := lv.rules()
			for cid in EarthPool.ids(r):
				if r.is_qual(cid):
					lv.taken[String(cid)] = 1     # the same set earth_pool.make("all_quals") takes
		"select":
			_at_level(lv, 6, 5, 1)
			lv.taken[String(EarthHeavenPerk.ROCK)] = 1
			lv.taken[String(EarthHeavenPerk.SELECT)] = 1
			EarthHeavenPerk.on_pick(lv, EarthHeavenPerk.SELECT)     # the real roll of the three select items


## Level [param n] with [param picks] regular picks and [param quals] earth slots already used
static func _at_level(lv: LevelModule, n: int, picks: int, quals: int) -> void:
	lv.xp = float(lv.rules().total_for(n))
	lv.level_seen = n
	lv.picks_done = picks
	lv.qual_done = quals
	lv.offer_ids.clear()


## 7x7 board (no bags) with the [constant KIT] pieces; the uid counter is put back afterwards
static func practice_board(from: RunState) -> GridInventory:
	var grid := GridInventory.new(BOARD, RunState.BOARD_ID, false)
	if from.board != null and from.board.has_meta(FaithState.SELECTED_META):
		grid.set_meta(FaithState.SELECTED_META, from.board.get_meta(FaithState.SELECTED_META))
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	for row in KIT:
		var def := from.items.get_def(row[0])
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		grid.place(inst, row[1], row[2])
	ItemInstance._next_uid = saved
	return grid


## Everything practice must not touch, one string per sample
static func snapshot(samples: Array) -> Array[String]:
	var out: Array[String] = []
	for s in samples:
		var one: RunState = s["run"]
		out.append(JSON.stringify([LevelModule.of(one).to_dict(), one.board.to_dict(), one.rng.to_dict() if one.rng != null else {}, one.run_seed]))
	return out


static func dispose(samples: Array) -> void:
	for s in samples:
		(s["run"] as RunState).dispose()
	samples.clear()
#endregion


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
	_w = P07EarthChoicesWindow.open(_host, _samples)
	_w.tree_exited.connect(func(): _gone = true)
	if not _replay:
		_w.tree_exited.connect(func():
			dispose(_samples)
			finish(0))
	var cards: Array = _w.practice().batch()["cards"]
	_cards0 = cards.duplicate()
	_a = cards[0]
	_b = EarthHeavenPerk.PILLAR if cards.has(EarthHeavenPerk.PILLAR) and _a != EarthHeavenPerk.PILLAR else cards[1]     # two placement cards when drawn
	return true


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
		if _shot == "" or STEPS[_i] == "close":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_1i_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("sample runs untouched (level state, board, run streams)", snapshot(_samples) == _snap)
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
	for piece in P07EarthChoicesWindow.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return _w._report.text.contains(best)


func _press(cid: StringName) -> void:
	var key: Button = _w.card_keys.get(cid, null)
	if key != null:
		key.pressed.emit()
	else:
		_w.look_card(cid)


## Per-piece layer of the practice board now
func _role(uid: int) -> StringName:
	return EarthHeaven.roles(_w.practice().board, true).get(uid, &"")


## Ids a batch may hold: every drawable card of that kind (the same test LevelModule draws from)
static func expected_pool(lv: LevelModule, qual: bool) -> Array[StringName]:
	var r := lv.rules()
	var out: Array[StringName] = []
	var use_quals := qual and lv.has_qual_pool()
	for cid in r.card_ids():
		if not lv.eligible(cid) or r.is_qual(cid) != use_quals:
			continue
		if qual and not use_quals and r.god_of(cid) != &"":
			continue
		out.append(cid)
	return out


## One line: expected pool vs the batch drawn (ids outside the pool, hidden ids)
func _batch_ok(label: String) -> bool:
	var p := _w.practice()
	var b := p.batch()
	var lv := p.level()
	var pool := expected_pool(lv, b["kind"] == P07EarthChoices.QUAL or b["kind"] == P07EarthChoices.GENERIC)
	var outside: Array = (b["cards"] as Array).filter(func(c): return not pool.has(c))
	var hidden: Array = (b["cards"] as Array).filter(func(c): return bool(lv.rules().card(c).get("hidden", false)))
	print("   %s %s: batch %s, pool %d ids, outside %s, hidden %s" % [label, b["kind"], b["cards"], pool.size(), outside, hidden])
	return outside.is_empty() and hidden.is_empty() and not (b["cards"] as Array).is_empty()


func _do(step: String) -> void:
	var p := _w.practice()
	match step:
		"look_a", "look_a2":
			_press(_a)
		"look_b", "look_b_again":
			_press(_b)
		"stale":
			_w.confirm_card(&"god_earth_retired")
		"confirm_a":
			_w.confirm_key.pressed.emit()     # the preview of card a is on show
		"confirm_again":
			_w.confirm_card(_b)
		"move_out":
			_w.move_piece(kit_uid(2), Vector2i(5, 0))
		"illegal":
			_w.move_piece(kit_uid(1), Vector2i(0, 5))     # 4 tall from row 5: off the board
		"keep":
			_w.keep_key.pressed.emit()
		"move_in":
			_w.move_piece(kit_uid(1), Vector2i(0, 2))
		"retry":
			_w.retry_key.pressed.emit()
		"same_level":
			_w.tab_keys[1].pressed.emit()
		"upgrade":
			_w.tab_keys[2].pressed.emit()
		"pillar":
			_w.tab_keys[3].pressed.emit()
		"exhausted":
			_w.tab_keys[4].pressed.emit()
		"select":
			_w.tab_keys[5].pressed.emit()
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	p = _w.practice() if not _gone else p
	var lv := p.level() if p != null and not p.is_closed() else null
	match step:
		"start":
			_expect("opening sample: earth slot, badge says practice only, nothing chosen",
				p.batch()["kind"] == P07EarthChoices.QUAL and _w._badge.text == P07EarthChoicesWindow.tx("badge") and p.chosen == &"" and _has("r_pick_hint"))
			_expect("batch = the run's real offer, inside the drawable earth cards", _batch_ok("opening"))
		"look_a":
			_expect("look %s: preview shown, nothing spent" % _a, p.shown == _a and p.chosen == &"" and lv.pending() == 1 and _has("r_preview"))
		"look_b":
			_expect("look %s: switches the preview (compare back and forth)" % _b, p.shown == _b and not (_w.card_keys[_a] as Button).button_pressed)
		"look_b_again":
			_expect("second click on %s hides it" % _b, p.shown == &"" and _has("r_pick_hint"))
		"look_a2":
			_expect("back on %s, the batch and draw counter as before" % _a, p.shown == _a and p.batch()["cards"].has(_b) and lv.draws == 1)
		"stale":
			_expect("a card that is not in the batch is refused", p.reason == P07EarthChoices.R_STALE and p.chosen == &"")
		"confirm_a":
			_expect("confirm takes %s for real in the practice" % _a, p.chosen == _a and lv.count_of(_a) == 1 and lv.pending() == 0 and _has("r_chosen"))
		"confirm_again":
			_expect("a second confirm is refused, still one card", p.reason == P07EarthChoices.R_DONE and lv.count_of(_b) == 0 and lv.count_of(_a) == 1)
		"move_out":
			_expect("twin axes to the edge: pillar -> ground, listed as changed", _role(kit_uid(2)) == EarthHeaven.GROUND and _has("r_changed"))
		"illegal":
			_expect("longsword off the board edge refused, layout unchanged", _w.practice().reason == "trial.invalid"
				and _w.practice().board.get_item(kit_uid(1)).origin == Vector2i(2, 1) and _role(kit_uid(2)) == EarthHeaven.GROUND)
		"keep":
			_expect("keep: layout back to confirm time, nothing changed", _w.practice().board.to_dict() == p.baseline.to_dict() and _has("r_same"))
		"move_in":
			_expect("longsword to the edge: pillar -> ground", _role(kit_uid(1)) == EarthHeaven.GROUND)
		"retry":
			_expect("start over: same start layout, same batch, choice back", p.chosen == &"" and lv.pending() == 1
				and p.batch()["cards"] == _cards0 and _role(kit_uid(1)) == EarthHeaven.PILLAR)
		"same_level":
			_expect("same level: the regular pick comes first", p.batch()["kind"] == P07EarthChoices.NORMAL and _batch_ok("same_level"))
			var c: StringName = p.batch()["cards"][0]
			_w.look_card(c)
			_w.confirm_card(c)
			var next: Dictionary = P07EarthChoices.copy_run(p.level().run_state()).module(LevelModule.ID).current_pick()
			_expect("after it, the earth slot of the same level", p.chosen == c and bool(next.get("qual", false)))
		"upgrade":
			var ups_ok := true
			for cid in lv.rules().card_ids():
				var base := String(lv.rules().card(cid).get("upgrade_of", ""))
				if base != "" and lv.eligible(cid) != (lv.count_of(StringName(base)) > 0):
					ups_ok = false
			_expect("upgrades drawable only with their base taken", ups_ok and p.batch()["kind"] == P07EarthChoices.QUAL and _batch_ok("upgrade"))
			var up := EarthHeavenPerk.ROCK_UP
			if p.batch()["cards"].has(up):
				_w.confirm_card(up)
				var q := lv.quals().filter(func(x): return x["id"] == EarthHeavenPerk.ROCK)
				_expect("rock upgrade taken: quals() shows the upgrade", not q.is_empty() and q[0]["shown"] == up)
		"pillar":
			var ctl := P07EarthChoices.copy_run(p.source())
			var clv := LevelModule.of(ctl)
			clv.taken.erase(String(EarthHeavenPerk.PILLAR))
			_expect("pillar taken: pillar_sky drawable, without pillar it is not",
				lv.eligible(EarthHeavenPerk.PILLAR_SKY) and not clv.eligible(EarthHeavenPerk.PILLAR_SKY) and _batch_ok("pillar"))
			ctl.dispose()
		"exhausted":
			_expect("every earth card taken: the slot offers generic cards", p.batch()["kind"] == P07EarthChoices.GENERIC and _batch_ok("exhausted")
				and (p.batch()["cards"] as Array).all(func(c): return lv.rules().god_of(c) == &""))
		"select":
			_w.confirm_card(EarthHeavenPerk.ROCK_UP)
			_expect("select owed first: shown as select, not an earth slot, confirm refused",
				p.batch()["kind"] == P07EarthChoices.SPECIAL and p.reason == P07EarthChoices.R_SPECIAL and _has("r_special"))
		"close":
			_expect("closing drops the practice and the window", p.is_closed() and (_gone or _w.is_queued_for_deletion()))


## The uid of the [param i]-th kit piece (borrowed numbers, in kit order)
static func kit_uid(i: int) -> int:
	return UID_BASE + i
