## P07-1J change faith at an altar, then redraw (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/earth_convert.gd                    <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_convert.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_convert.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
## Samples: one real run from tools/p07/earth_pool.gd make() (free mode, real faiths and card table, never saved),
## stood on its first spawn point, given a small borrowed bag ([constant KIT], uids from [constant UID_SAMPLE]) and the
## pantheon's convert node (convert on, temples [constant TEMPLES]); each sample is a save-format copy of it with its
## level state set as [constant SAMPLES] says. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched.
## Replay also checks that every sample run, the item uid counter, the global random stream and every file under
## user:// (the real save, a run save, settings; logs and caches left out) are untouched, prints the card ids of every
## batch it was offered, and compares both conversions with a copy that converts straight away without a preview (same picks).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
## Tab order. earth_brute = earth, rock + its upgrade and two layers of a base card, nothing else owed, the earth guard
## on the shield, this altar already used; brute_earth = brute, break + its upgrade, two layers of a base card, one
## sacrificed qual and one regular pick owed, three cards already on display; faithless = no god, the opening qual slot;
## closed = the pantheon's convert node not reached; only_one = earth is the only opened temple; locked = not on the
## map yet; converted = this run already converted once
const SAMPLES: Array[String] = ["earth_brute", "brute_earth", "faithless", "closed", "only_one", "locked", "converted"]
const TEMPLES: Array[StringName] = [&"earth", &"brute"]
const BOARD := Vector2i(7, 6)
## Borrowed pieces: [item id, cell, rotation]
const KIT := [[&"round_shield", Vector2i(0, 0), 0], [&"longsword", Vector2i(2, 1), 0], [&"leather_armor", Vector2i(3, 3), 0],
	[&"knife", Vector2i(6, 4), 0]]
const UID_SAMPLE := 1_650_000_000
const GENERIC_CARDS: Array[StringName] = [&"card_hp_flat", &"card_carry", &"card_rest"]
const EARTH_PAIR: Array[StringName] = [&"god_earth_rock", &"god_earth_rock_up"]
const EARTH_BASE := &"god_earth_grounded"
const BRUTE_PAIR: Array[StringName] = [&"god_brute_break", &"god_brute_break_up"]
const BRUTE_BASE := &"god_brute_damage"


#region samples
## Every sample: [{key, run}]. The runs are only read by the practice
static func make_samples() -> Array:
	var base := P.make("default")
	if base == null:
		return []
	base.pick_spawn(base.map.entry_ids[0])
	base.board = practice_bag(base)
	base.faith_convert = true
	base.faith_temples = TEMPLES.duplicate()
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_SAMPLE + 100
	var out: Array = []
	for k in SAMPLES:
		var r := P07EarthConvert.clone_run(base)
		_set_up(r, k)
		out.append({"key": StringName(k), "run": r})
	ItemInstance._next_uid = saved
	base.dispose()
	return out


## A 7x6 practice bag (no bag pieces needed) with the borrowed kit
static func practice_bag(from: RunState) -> GridInventory:
	var grid := GridInventory.new(BOARD, RunState.BOARD_ID, false)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_SAMPLE
	for row in KIT:
		var def := from.items.get_def(row[0])
		if def != null:
			grid.place(ItemInstance.create(def), row[1], row[2])
	ItemInstance._next_uid = saved
	return grid


static func _set_up(r: RunState, k: String) -> void:
	var lv := LevelModule.of(r)
	match k:
		"brute_earth":
			r.choose_starting_faith(&"brute")
			_at_level(lv, 7, 5, 2)
			_take(lv, BRUTE_PAIR, BRUTE_BASE)
			lv.god_state[LevelModule.SACRIFICE_DUE] = 1
			lv.god_state[BruteRagePerk.FLESH_KEY] = 40.0
			lv.offer()     # the sacrificed qual's three cards are already on display
		"faithless":
			r.choose_starting_faith(&"")
		_:
			r.choose_starting_faith(&"earth")
			_at_level(lv, 6, 5, 2)
			_take(lv, EARTH_PAIR, EARTH_BASE)
			var shield := r.board.get_item(kit_uid(0))
			TempLayers.grant(shield, TempLayers.EARTH_GUARD, "search", &"earth", r.temp_issued)
			r.item_sources[str(shield.uid)] = {"source": "search", "def": String(shield.def.id)}
			var a := AltarModule.of(r)
			a.node = r.travel.current_id
			a.used[r.travel.current_id] = true     # this altar's offering was made already
			match k:
				"closed":
					r.faith_convert = false
				"only_one":
					r.faith_temples = [&"earth"] as Array[StringName]
				"locked":
					r.phase = RunState.Phase.PICK_SPAWN
				"converted":
					r.faith_converted = true


static func _at_level(lv: LevelModule, level: int, picks: int, quals: int) -> void:
	lv.xp = float(lv.rules().total_for(level))
	lv.level_seen = level
	lv.picks_done = picks
	lv.qual_done = quals


static func _take(lv: LevelModule, pair: Array[StringName], base_card: StringName) -> void:
	lv.taken.clear()
	for cid in pair:
		lv.taken[String(cid)] = 1
	lv.taken[String(base_card)] = 2
	for cid in GENERIC_CARDS:
		lv.taken[String(cid)] = 1


static func kit_uid(i: int) -> int:
	return UID_SAMPLE + i


## Everything practice must not touch, one string per sample
static func snapshot(samples: Array) -> Array[String]:
	var out: Array[String] = []
	for s in samples:
		var one: RunState = s["run"]
		out.append(JSON.stringify(one.to_dict()))
	return out


static func dispose(samples: Array) -> void:
	for s in samples:
		(s["run"] as RunState).dispose()
	samples.clear()


## Every file under [param dir] (recursive) with its md5: the real save (user://meta.json), a run save, settings.
## Logs and the shader / object caches are left out (the engine writes those by itself)
static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out
#endregion


const STEPS: Array[String] = ["start", "look_brute", "same_god", "cancel", "look_again", "confirm", "confirm_again", "repick_q1",
	"repick_q2", "repick_b1", "repick_b2", "brute_earth", "look_earth", "confirm_earth", "earth_q1", "earth_rest", "retry",
	"faithless", "faithless_pick", "closed", "only_one", "locked", "converted", "close"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07EarthConvertWindow = null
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
var _st := {}
var _files0 := {}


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


func _open() -> bool:
	_samples = make_samples()
	if _samples.is_empty():
		push_error("sample run could not start")
		finish(1)
		return false
	_snap = snapshot(_samples)
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07EarthConvertWindow.open(_host, _samples)
	_w.tree_exited.connect(func(): _gone = true)
	if not _replay:
		_w.tree_exited.connect(func():
			dispose(_samples)
			finish(0))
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
		var path := "%s/p07_1j_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("sample runs untouched (whole save form of every sample)", snapshot(_samples) == _snap)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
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
	for piece in P07EarthConvertWindow.tx(key).split("%"):
		var bit := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if bit.length() > best.length():
			best = bit
	return _w._report.text.contains(best)


func _tab(key: String) -> void:
	_w.tab_keys[SAMPLES.find(key)].pressed.emit()


func _press_god(god: StringName) -> void:
	var key: Button = _w.target_keys.get(god, null)
	if key != null and not key.disabled:
		key.pressed.emit()
	else:
		_w.look_god(god)


## Look at the card, then take it with the key
func _take_card(cid: StringName) -> void:
	var key: Button = _w.card_keys.get(cid, null)
	if key != null:
		key.pressed.emit()
	else:
		_w.look_card(cid)
	_w.take_key.pressed.emit()


static func _just(list: Array, v: int) -> bool:
	return list.size() == 1 and int(list[0]) == v


## Every card of the batch belongs to [param god] (&"" = generic) and is [param qual] or not
func _all(cards: Array, lv: LevelModule, god: StringName, qual: bool) -> bool:
	return not cards.is_empty() and cards.all(func(c: StringName) -> bool:
		return lv.rules().god_of(c) == god and lv.rules().is_qual(c) == qual)


## Practice vs. a copy that converts straight away and takes the same cards: batches, level state,
## run streams, wallet, items
func _same_as_control(p: P07EarthConvert, god: StringName) -> bool:
	var seen: Array = []
	var c := P07EarthConvert.control(p.source(), god, p.picks, seen, P07EarthConvert.UID_BASE)
	if c == null:
		return false
	var ok := seen == p.offered and LevelModule.of(c).to_dict() == p.level().to_dict() \
		and c.rng.to_dict() == p.run().rng.to_dict() and c.wallet.balance == p.run().wallet.balance \
		and P07EarthConvert.state_of(c) == P07EarthConvert.state_of(p.run())
	c.dispose()
	return ok


func _do(step: String) -> void:
	var p := _w.practice if not _gone else null
	match step:
		"look_brute", "look_again":
			_press_god(&"brute")
		"same_god":
			_st["before"] = P07EarthConvert.state_of(p.run())
			_st["same"] = _w.look_god(&"earth")
		"cancel":
			_w.cancel_key.pressed.emit()
		"confirm", "confirm_earth":
			_w.confirm_key.pressed.emit()
		"confirm_again":
			_st["again"] = _w.confirm_convert(&"brute")
		"repick_q1", "repick_q2", "repick_b1", "repick_b2", "earth_q1":
			var b := p.batch()
			_st["batch"] = b
			_st["drawn"] = [b]
			_take_card((b["cards"] as Array)[0])
		"brute_earth":
			_tab("brute_earth")
		"look_earth":
			_st["old_offer"] = p.level().offer_ids.duplicate()
			_press_god(&"earth")
		"earth_rest":
			var kinds: Array = []
			var owners_ok := true
			var lv0 := p.level()
			while not p.finished() and kinds.size() < 10:
				var b := p.batch()
				kinds.append(b["kind"])
				var cards: Array = b["cards"]
				match b["kind"]:
					P07EarthConvert.REPICK_QUAL:
						owners_ok = owners_ok and _all(cards, lv0, &"earth", true)
					P07EarthConvert.REPICK_BASE:
						owners_ok = owners_ok and _all(cards, lv0, &"earth", false)
					P07EarthConvert.NORMAL:
						owners_ok = owners_ok and cards.any(func(c: StringName) -> bool: return lv0.rules().god_of(c) == &"earth")
				(_st.get_or_add("drawn", []) as Array).append(b)
				if cards.is_empty():
					break
				_take_card(cards[0])
			_st["kinds"] = kinds
			_st["owners"] = owners_ok
		"retry":
			_w.retry_key.pressed.emit()
		"faithless", "closed", "only_one", "locked", "converted":
			_tab(step)
		"faithless_pick":
			_st["batch"] = p.batch()
			_st["drawn"] = [_st["batch"]]
			_take_card((_st["batch"]["cards"] as Array)[0])
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	for b: Dictionary in _st.get("drawn", []):
		print("   draw %s: %s  (took the first)" % [b["kind"], ", ".join((b["cards"] as Array).map(func(c): return String(c)))])
	_st.erase("drawn")
	p = _w.practice if not _gone else p
	var lv := p.level() if p != null and not p.is_closed() else null
	match step:
		"start":
			_expect("earth sample: earth, brute the only target, nothing drawn, badge says practice",
				p.faith() == &"earth" and p.targets() == ([&"brute"] as Array[StringName]) and p.waiting() and _w.card_keys.is_empty()
				and lv.draws == 0 and _w._badge.text == P07EarthConvertWindow.tx("badge"))
			_expect("shows the earth cards, the kept generic cards, the earth guard on the shield and the used altar",
				_has("r_follow") and _has("r_keep") and _has("r_temp") and _has("r_altar_used") and _has("r_no_peek"))
		"look_brute":
			var info := p.preview_info
			_expect("preview to brute: rock, its upgrade and two grounded go; 2 qual + 2 base redraws",
				p.shown == &"brute" and info["lost"] == {&"god_earth_rock": 1, &"god_earth_rock_up": 1, EARTH_BASE: 2}
				and int(info["repick_qual"]) == 2 and int(info["repick_base"]) == 2 and int(info["regular"]) == 0)
			_expect("preview keeps level, XP, generic cards, the four things and the altar; stops the shield's guard",
				bool(info["level_same"]) and bool(info["xp_same"]) and (info["kept"] as Dictionary).size() == 3
				and (info["items_kept"] as Array).size() == 4 and _just(info["temp_stopped"], kit_uid(0)) and bool(info["altar_same"]))
			_expect("the practice itself is unchanged: still earth, nothing drawn, guard still on",
				p.faith() == &"earth" and lv.draws == 0 and lv.offer_ids.is_empty() and TempLayers.held(p.run().board.get_item(kit_uid(0)))
				and _has("r_p_head") and _has("r_p_redraw") and _has("r_p_once") and not _w.confirm_key.disabled)
		"same_god":
			_expect("converting to the god followed now is refused, nothing changes",
				_st["same"]["reason"] == P07EarthConvert.R_SAME and P07EarthConvert.state_of(p.run()) == _st["before"]
				and _w.flash == P07EarthConvertWindow.tx("f_same") % _w.god_name(&"earth"))
		"cancel":
			_expect("cancel hides the preview; the practice is as before",
				p.shown == &"" and P07EarthConvert.state_of(p.run()) == _st["before"] and _w.confirm_key.disabled
				and _w.flash == P07EarthConvertWindow.tx("f_cancel"))
		"look_again":
			_expect("preview again: same answer", p.shown == &"brute" and int(p.preview_info["repick_qual"]) == 2)
		"confirm":
			var ci := p.convert_info
			_expect("converted through the altar: brute now, converted once, 2 + 2 redraws owed",
				p.converted_to == &"brute" and p.faith() == &"brute" and p.run().faith_converted
				and int(ci["repick_qual"]) == 2 and int(ci["repick_base"]) == 2 and lv.pending() == 4)
			_expect("earth guard stopped, the four things and the used altar kept",
				not TempLayers.held(p.run().board.get_item(kit_uid(0))) and (ci["items_kept"] as Array).size() == 4
				and bool(ci["altar_same"]) and p.altar().used.has(p.run().travel.current_id))
			_expect("converting drew nothing; the first draw is the redraw batch now on display",
				lv.draws == 1 and _w.card_keys.size() == 3 and p.batch()["kind"] == P07EarthConvert.REPICK_QUAL)
		"confirm_again":
			_expect("a second convert is refused with the altar's own words",
				_st["again"]["reason"] == UiText.t("altar.convert_used") and _w.flash == UiText.t("altar.convert_used") and p.faith() == &"brute")
		"repick_q1", "repick_q2":
			var b: Dictionary = _st["batch"]
			_expect("qual redraw: three brute quals", b["kind"] == P07EarthConvert.REPICK_QUAL and _all(b["cards"], lv, &"brute", true))
			_expect("taken, owed now %d" % lv.pending(), p.picks.size() == (1 if step == "repick_q1" else 2) and lv.pending() == 4 - p.picks.size())
		"repick_b1", "repick_b2":
			var b: Dictionary = _st["batch"]
			_expect("base redraw: brute base cards only", b["kind"] == P07EarthConvert.REPICK_BASE and _all(b["cards"], lv, &"brute", false))
			if step == "repick_b2":
				var f := p.final_report()
				_expect("done: same four things, nothing new, guard stopped, level and XP and altar as before, no changing back",
					p.finished() and (f["items_kept"] as Array).size() == 4 and (f["items_new"] as Array).is_empty()
					and (f["items_gone"] as Array).is_empty() and _just(f["temp_stopped"], kit_uid(0)) and bool(f["level_same"])
					and bool(f["xp_same"]) and bool(f["altar_same"]) and String(f["refusal"]) == UiText.t("altar.convert_used"))
				_expect("generic cards kept, earth cards gone, four brute cards taken",
					(f["kept"] as Dictionary).keys().all(func(c) -> bool: return lv.rules().god_of(StringName(String(c))) == &"")
					and (f["lost"] as Dictionary).size() == 3 and (f["gained"] as Dictionary).size() == 4 and _has("r_f_bag") and _has("r_f_stopped"))
				_expect("the same as converting straight away without a preview (batches, level state, streams, wallet, items)",
					_same_as_control(p, &"brute"))
		"brute_earth":
			_expect("brute sample: three cards already on display, shown as they are, nothing drawn",
				p.faith() == &"brute" and p.waiting() and (p.batch()["cards"] as Array).size() == 3 and lv.draws == 1
				and _w.card_keys.is_empty() and _has("r_on_display"))
		"look_earth":
			var info := p.preview_info
			_expect("preview to earth: break + upgrade + the sacrificed qual = 3 qual, 2 base; one regular pick still owed",
				int(info["repick_qual"]) == 3 and int(info["repick_base"]) == 2 and int(info["regular"]) == 1
				and info["lost"] == {&"god_brute_break": 1, &"god_brute_break_up": 1, BRUTE_BASE: 2})
			_expect("the cards on display are dropped and brute's progress cleared (preview only)",
				(info["old_offer"] as Array).size() == 3 and bool(info["old_state"]) and lv.draws == 1 and lv.offer_ids.size() == 3
				and _has("r_p_void") and _has("r_p_clear") and _has("r_p_more"))
		"confirm_earth":
			_expect("converted to earth: brute's progress and the sacrificed qual folded into 6 picks owed",
				p.faith() == &"earth" and not lv.god_state.has(BruteRagePerk.FLESH_KEY) and lv.sacrifice_due() == 0 and lv.pending() == 6)
			_expect("the old cards on display are gone; the batch now is a fresh earth qual draw",
				lv.offer_ids != _st["old_offer"] and lv.draws == 2 and _all(lv.offer_ids.map(func(c: String) -> StringName: return StringName(c)), lv, &"earth", true))
		"earth_q1":
			var b: Dictionary = _st["batch"]
			_expect("first batch: earth quals", b["kind"] == P07EarthConvert.REPICK_QUAL and _all(b["cards"], lv, &"earth", true))
		"earth_rest":
			var kinds: Array = _st["kinds"]
			_expect("then 2 qual, 2 base and the regular pick, in that order: %s" % str(kinds),
				kinds == [P07EarthConvert.REPICK_QUAL, P07EarthConvert.REPICK_QUAL, P07EarthConvert.REPICK_BASE, P07EarthConvert.REPICK_BASE, P07EarthConvert.NORMAL])
			_expect("every batch from the right cards (earth quals, earth bases, regular with an earth card)", bool(_st["owners"]))
			var f := p.final_report()
			_expect("done: the four things kept, level and altar as before", p.finished() and (f["items_kept"] as Array).size() == 4
				and (f["items_gone"] as Array).is_empty() and bool(f["level_same"]) and bool(f["altar_same"]))
			_expect("the same as converting straight away without a preview", _same_as_control(p, &"earth"))
		"retry":
			_expect("start over: brute again, the three cards on display back, not converted",
				p.faith() == &"brute" and p.converted_to == &"" and lv.offer_ids.size() == 3 and lv.draws == 1 and p.picks.is_empty())
		"faithless":
			var b := p.batch()
			_expect("faithless: the opening qual slot offers generic cards only",
				b["kind"] == P07EarthConvert.GENERIC and _all(b["cards"], lv, &"", false))
			_expect("cannot convert, with the altar's words; god keys greyed",
				p.refusal() == UiText.t("altar.no_faith") and _w.target_keys.values().all(func(k: Button) -> bool: return k.disabled) and _has("r_fl_why"))
			var never := true
			for s in _samples:
				never = never and not AltarModule.of(s["run"]).convert_targets().has(&"")
			_expect("the faithless is never a target", never)
		"faithless_pick":
			_expect("generic card taken, nothing owed, still faithless",
				lv.pending() == 0 and lv.count_of((_st["batch"]["cards"] as Array)[0]) == 1 and p.faith() == &"")
		"closed":
			_expect("convert node not reached: refused (no other unlocked god)", p.refusal() == UiText.t("altar.convert_none") and _has("r_refused") and _has("n_closed"))
		"only_one":
			_expect("only earth opened: no target, refused", p.targets().is_empty() and p.refusal() == UiText.t("altar.convert_none") and _has("n_only_one"))
		"locked":
			_expect("not on the map: refused (cannot change faith now)", p.refusal() == UiText.t("act.faith_locked") and _has("n_locked"))
		"converted":
			_expect("converted already: refused (once per run)", p.refusal() == UiText.t("altar.convert_used") and _has("n_converted")
				and p.confirm(&"brute")["reason"] == UiText.t("altar.convert_used") and p.faith() == &"earth")
		"close":
			_expect("closing drops the practice and the window", p.is_closed() and (_gone or _w.is_queued_for_deletion()))
