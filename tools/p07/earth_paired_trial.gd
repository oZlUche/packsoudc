## P07-1K "try two shields" from the pantheon's single-shield free trial (nothing is saved):
##     godot --path . --script res://tools/p07/earth_paired_trial.gd                   <- the pantheon page with the trial switch on;
##                                                                                      click by hand, close the page window to exit
##     godot --headless --path . --script res://tools/p07/earth_paired_trial.gd -- --replay [--lang=zh|en]
##                                                                                      <- auto replay through the real keys, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_paired_trial.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                      <- same replay, one screenshot per step
## The page is the real pantheon panel (view mode) on an in-memory flow whose save and settings paths are scratch
## names that are never written. Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched.
## Replay also checks that the flow's save state, the item uid counter, the global random stream and every file
## under user:// (logs and caches left out) are untouched, and that no discovery happened.
extends CliTool

const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const STEPS: Array[String] = ["off", "on", "single_move", "single_card", "pair_open", "diagonal", "shared_edge", "rule_trial",
	"pair_undo", "back", "single_undo", "reopen", "drag_esc", "esc_back", "drag_then_pair", "back_twice", "close_all", "close"]
## Steps with a screenshot
const SHOTS: Array[String] = ["off", "on", "single_card", "pair_open", "diagonal", "shared_edge", "rule_trial", "back", "reopen"]
const SEED := 20261215
## Scratch paths: the flow never writes them (checked at the end)
const META := "user://p07_1k_scratch_meta.json"
const SETTINGS := "user://p07_1k_scratch_settings.json"

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _host: Control = null
var _flow: GameFlow = null
var _panel: Control = null
var _single: EarthTrialWindow = null
var _pair: P07EarthDemoWindow = null
var _opened := false
var _frames := 0
var _i := 0
var _bad := 0
var _uid0 := 0
var _rand0 := 0
var _meta0 := ""
var _files0 := {}
var _st := {}
## The step just done waits for its screenshot
var _snap := false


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


## An in-memory flow (real items, meta rules, techs, faiths); its save and settings paths are scratch names
static func make_flow() -> GameFlow:
	var db := ItemDatabase.new()
	db.load_dir()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
	f.faith_defs = FaithDef.load_all()
	return f


## The real pantheon panel in view mode on [param host]
static func make_panel(f: GameFlow, host: Node) -> Control:
	var p = PantheonPanelScript.new()
	p.setup(f, PantheonPanelScript.VIEW)
	host.add_child(p)
	return p


## Every file under [param dir] (recursive) with its md5; logs and the engine's caches left out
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


## The single-shield trial window the panel opened (null = none on show)
static func single_of(panel: Node) -> EarthTrialWindow:
	for c in panel.get_children():
		if c is EarthTrialWindow and not (c as Node).is_queued_for_deletion():
			return c
	return null


func _open() -> void:
	_files0 = user_files()
	_flow = make_flow()
	_panel = make_panel(_flow, _host)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_meta0 = JSON.stringify(_flow.meta.to_dict())
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	if not _replay:
		_flow.settings.earth_trial = true
		_panel.refresh()
		_panel.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		_snap = _shot != "" and STEPS[_i] in SHOTS
		if not _snap:
			_i += 1
	elif _snap and _frames % gap == 8:
		var path := "%s/p07_1k_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_snap = false
		_i += 1
	return false


func _end() -> void:
	_expect("save state untouched (meta)", JSON.stringify(_flow.meta.to_dict()) == _meta0)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _at(w: Window, c: Vector2i) -> Vector2:
	var g: InventoryView = w.get("grid")
	return g.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * g.cell_px


func _drag(w: Window, uid: int, to: Vector2i, drop: bool) -> void:
	w.call("_begin", uid, Vector2i.ZERO, [] as Array[int])
	w.call("_hover", _at(w, to))
	if drop:
		w.call("_drop", _at(w, to))


## A click on a shield without moving it (picks it as the hint source)
func _click(w: P07EarthDemoWindow, uid: int) -> void:
	var at := w.trial.board.get_item(uid).origin + Vector2i.ONE
	w._begin(uid, Vector2i.ONE, [] as Array[int])
	w._drop(_at(w, at))


func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)


## The key labelled [param text] among [param w]'s bottom keys
static func back_key(w: Window) -> Button:
	var row: HBoxContainer = w.get("controls")
	for c in row.get_children():
		if c is Button and (c as Button).text == UiText.t("earth_trial.back"):
			return c
	return null


## Own block and extra of every shield of the two-shield trial under its current rule
func _blocks(w: P07EarthDemoWindow) -> Dictionary:
	var t := w.current()
	return P07EarthDemo.blocks(t.board, P07EarthDemo.guard_uid(t), w.core.shared)


## The report holds the longest fixed piece of [param key]'s text (between format marks)
static func has_text(w: P07EarthDemoWindow, key: String) -> bool:
	var parts := P07EarthDemoWindow.tx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return w._report.text.contains(best)


## The pair window on show now (null = none); the old one may still wait to be freed
func _live_pair() -> P07EarthDemoWindow:
	for c in _panel.get_children():
		if c is P07EarthDemoWindow and not (c as Node).is_queued_for_deletion() and (c as Window).visible:
			return c
	return null


func _do(step: String) -> void:
	var s := _single
	var w := _pair
	match step:
		"off":     # LIVE-EARTH-01：默认开着，先关掉看没有入口
			_flow.settings.earth_trial = false
			_panel.refresh()
		"on":
			_flow.settings.earth_trial = true
			_panel.refresh()
			var key := _panel.find_child("EarthTrial", true, false) as Button
			if key != null:
				key.pressed.emit()
			_single = single_of(_panel)
			s = _single
		"single_move":
			_st["shield"] = s.earth().shield_uid()
			_drag(s, int(_st["shield"]), Vector2i(1, 1), true)
		"single_card":
			(s.card_keys[EarthHeavenPerk.PILLAR] as Button).pressed.emit()
			_st["single"] = JSON.stringify([s.earth().board.to_dict(), s.earth()._history.size(), s.earth().has_card(EarthHeavenPerk.PILLAR)])
		"pair_open", "reopen":
			s.pair_key.pressed.emit()
			_pair = s.pair_window
			w = _pair
		"diagonal":
			var t := w.current()
			_drag(w, P07EarthDemo.guard_uid(t), Vector2i(1, 1), true)
			_drag(w, P07EarthDemo.other_uid(t), Vector2i(3, 3), true)
			_click(w, P07EarthDemo.guard_uid(t))
			w.hint_keys["gap"].pressed.emit()
		"shared_edge":
			_drag(w, P07EarthDemo.guard_uid(w.current()), Vector2i(1, 2), true)
			_st["orig"] = _blocks(w)
		"rule_trial":
			w.rule_key.pressed.emit()
		"pair_undo":
			w._undo()
		"back":
			_st["old_pair"] = w
			back_key(w).pressed.emit()
		"single_undo":
			s._undo()
		"drag_esc":
			_drag(w, P07EarthDemo.guard_uid(w.current()), Vector2i(2, 2), false)
			_esc(w)
		"esc_back":
			_esc(w)
		"drag_then_pair":
			_drag(s, s.earth().shield_uid(), Vector2i(2, 2), false)
			s.pair_key.pressed.emit()
			_pair = s.pair_window
			w = _pair
		"back_twice":
			var k := back_key(w)
			k.pressed.emit()
			k.pressed.emit()
		"close_all":
			s.pair_key.pressed.emit()
			_pair = s.pair_window
			w = _pair
			_st["closing"] = w
			w.close_requested.emit()
		"close":
			pass
	print("STEP %02d %s" % [_i + 1, step])
	_check(step)


func _check(step: String) -> void:
	var s := _single
	var w := _pair
	match step:
		"off":
			_expect("switch off: the pantheon page has no free trial entry", _panel.find_child("EarthTrial", true, false) == null)
		"on":
			_expect("switch on: entry pressed, the single-shield trial opens", s != null and s.visible)
			_expect("it offers \"try two shields\" with its note (separate, free, no rewards)",
				s.pair_key != null and s.pair_key.text == EarthTrialWindow.pair_tx("key") and s.pair_note.text == EarthTrialWindow.pair_tx("note"))
		"single_move":
			_expect("single: shield moved to (1,1), one undo step", s.earth().board.get_item(int(_st["shield"])).origin == Vector2i(1, 1) and s.earth().can_undo())
		"single_card":
			_expect("single: pillar card switched off", not s.earth().has_card(EarthHeavenPerk.PILLAR))
		"pair_open":
			_expect("two-shield trial on show, the single one hidden and not modal",
				w != null and w.visible and w.exclusive and not s.visible and not s.exclusive)
			_expect("free trial only: no route tabs, no simulated-run keys, lent badges", w.free_only and w.route == P07EarthDemoWindow.FREE
				and not w._routes.visible and not w._sim_row.visible and w.title == P07EarthDemoWindow.tx("title_pair")
				and has_text(w, "lead_pair"))
			w.show_route(P07EarthDemoWindow.SIM)
			_expect("asking for the simulated run does nothing", w.route == P07EarthDemoWindow.FREE and not w._sim_row.visible)
		"diagonal":
			var t := w.current()
			var share := P07EarthDemo.share(t.board, P07EarthDemo.guard_uid(t), false)
			_expect("A (1,1) and B (3,3) meet corner to corner: nothing moves; the gap hint says so",
				share["reason"] != P07EarthShare.REASON_SHARED and w.gap_open and has_text(w, "hg_diagonal"))
		"shared_edge":
			var t := w.current()
			var a := P07EarthDemo.guard_uid(t)
			var b := P07EarthDemo.other_uid(t)
			var orig: Dictionary = _st["orig"]
			_expect("A to (1,2) shares an edge with B: original rule, A +1 and B +1, B outlined",
				int(orig[a]["extra"]) == 1 and int(orig[b]["extra"]) == 1 and w.benefit_uid == b and has_text(w, "benefit"))
		"rule_trial":
			var t := w.current()
			var a := P07EarthDemo.guard_uid(t)
			var b := P07EarthDemo.other_uid(t)
			var orig: Dictionary = _st["orig"]
			var now := _blocks(w)
			var less := int(orig[a]["extra"]) - int(now[a]["extra"])
			var more := int(now[b]["extra"]) - int(orig[b]["extra"])
			_expect("same layout, trial rule: A gives %d, B gets %d (equal), own block unchanged" % [less, more],
				less == 1 and more == 1 and int(now[a]["body"]) == int(orig[a]["body"]) and int(now[b]["body"]) == int(orig[b]["body"])
				and has_text(w, "compare") and has_text(w, "rule_trial"))
			_expect("nothing counted as a discovery", not w.core.discovered())
		"pair_undo":
			var t := w.current()
			_expect("undo in the two-shield trial moves A back to (1,1); the single trial is as it was",
				t.board.get_item(P07EarthDemo.guard_uid(t)).origin == Vector2i(1, 1)
				and _st["single"] == JSON.stringify([s.earth().board.to_dict(), s.earth()._history.size(), s.earth().has_card(EarthHeavenPerk.PILLAR)]))
		"back":
			var old: P07EarthDemoWindow = _st["old_pair"]
			_expect("back: the two-shield trial goes, the single one shows again and is modal",
				(old.is_queued_for_deletion() or not old.visible) and s.pair_window == null and s.visible and s.exclusive)
			_expect("same board, card switches and undo record as before; focus on the key",
				_st["single"] == JSON.stringify([s.earth().board.to_dict(), s.earth()._history.size(), s.earth().has_card(EarthHeavenPerk.PILLAR)])
				and not (s.card_keys[EarthHeavenPerk.PILLAR] as Button).button_pressed and s.pair_key.has_focus())
		"single_undo":
			_expect("undo in the single trial: shield back to (0,1)", s.earth().board.get_item(int(_st["shield"])).origin == Vector2i(0, 1))
		"reopen":
			var t := w.current()
			_expect("a fresh two-shield trial: A (0,0), B (0,4), original rule, no history",
				w != _st["old_pair"] and t.board.get_item(P07EarthDemo.guard_uid(t)).origin == Vector2i(0, 0)
				and t.board.get_item(P07EarthDemo.other_uid(t)).origin == Vector2i(0, 4) and not w.core.shared and t._history.is_empty())
		"drag_esc":
			var t := w.current()
			_expect("Esc while dragging only drops the drag: A stays at (0,0), still the two-shield trial",
				w._uid == 0 and t.board.get_item(P07EarthDemo.guard_uid(t)).origin == Vector2i(0, 0) and w.visible and not s.visible)
		"esc_back":
			_expect("Esc again: back to the single trial", s.pair_window == null and s.visible and _live_pair() == null)
		"drag_then_pair":
			_expect("key pressed mid-drag: the drag is dropped first (shield stays at (0,1)), then the two-shield trial opens",
				s._uid == 0 and s.earth().board.get_item(int(_st["shield"])).origin == Vector2i(0, 1) and w != null and w.visible and not s.visible)
		"back_twice":
			_expect("back pressed twice: one return, single on show and modal, nothing else open",
				s.visible and s.exclusive and s.pair_window == null and _live_pair() == null)
		"close_all":
			var gone: P07EarthDemoWindow = _st["closing"]
			_expect("the two-shield trial's own close shuts both; the page and its entry stay",
				gone.is_queued_for_deletion() and s.is_queued_for_deletion() and single_of(_panel) == null
				and _panel.find_child("EarthTrial", true, false) != null)
		"close":
			_expect("the page is still there; nothing left open", _panel.is_inside_tree() and single_of(_panel) == null and _live_pair() == null)
