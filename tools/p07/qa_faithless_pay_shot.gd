## QA-Faithless-Choice: the faithless practice window with real frames and real mouse clicks, zh / en x text sizes:
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/qa_faithless_pay_shot.gd -- [--lang=zh,en] [--tiers=medium,large] [--shot=<dir>]
## For each language and size: open the practice on the sample run; at level 6 and level 12 click the card (its named
## preview with Take it / Cancel must show together without scrolling by hand), Cancel (back to the same spot), click it
## again and Take it: Negotiation (level 6) and Haggle (level 12);
## open a ransom (asked 30), then by clicking with the mouse: put the clay figure on the tray (Negotiation +7, 5 owed,
## haggling saves 5), switch Haggle on, add the fine fur (covered: Haggle switches itself off and says so, no ambush
## spent), take the fur back (Haggle stays off), switch Haggle on again and press Pay. After every step the Haggle /
## Pay / Refuse row must lie whole inside the visible part of the right column, and the click lands on the key.
## Checked around the deal: purse, bag goods, ambush uses left, the ransom's identity, the record; a late press of the
## old Pay key changes nothing; the sample run, uid counter, random stream and files under user:// stay as they were.
## Exit 1 on any BAD line.
extends CliTool

const TOOL := preload("res://tools/p07/p07_faithless_choice.gd")
const J := preload("res://tools/p07/earth_convert.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const W := preload("res://ui/game/p07_faithless_choice_window.gd")
const WAIT := 8
const STEPS: Array[String] = ["slot_6", "pick_neg", "cancel_neg", "pick_neg", "take_neg", "slot_12", "pick_haggle", "cancel_haggle",
	"pick_haggle", "take_haggle", "ransom", "tray_figure", "haggle_on", "tray_fur",
	"fur_back", "haggle_again", "pay", "late_pay"]

var _langs: Array[String] = ["zh", "en"]
var _tiers: Array[String] = ["medium", "large"]
var _shot := ""
var _host: Control = null
var _src: RunState = null
var _w: P07FaithlessChoiceWindow = null
var _combo := 0
var _i := 0
var _wait := 0
var _bad := 0
var _st := {}
var _snap := ""
var _uid0 := 0
var _files0 := {}
var _rand0 := 0


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("lang"):
		_langs.assign(String(opts["lang"]).split(","))
	if opts.has("tiers"):
		_tiers.assign(String(opts["tiers"]).split(","))
	_shot = String(opts.get("shot", ""))
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	_files0 = J.user_files()
	_src = TOOL.make_sample()
	if _src == null:
		push_error("sample run could not start")
		finish(1)
		return
	_snap = TOOL.sample_sig(_src)
	_uid0 = ItemInstance._next_uid
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", false)
	seed(TOOL.SEED)
	_rand0 = randi()
	seed(TOOL.SEED)


func _tag() -> String:
	return "%s %s" % [_langs[floori(float(_combo) / _tiers.size())], _tiers[_combo % _tiers.size()]]


func _open_combo() -> void:
	var lang := _langs[floori(float(_combo) / _tiers.size())]
	var tier := StringName(_tiers[_combo % _tiers.size()])
	UiText.lang = lang
	UiTheme.pinned_text_size = tier
	UiTheme.set_text_size(tier)
	UiTheme.refresh()
	_w = W.open(_host, _src)
	_i = 0
	print("== %s" % _tag())


func tick(_delta: float) -> bool:
	if _src == null:
		return true
	if _w == null:
		if _combo >= _langs.size() * _tiers.size():
			_end()
			return true
		_open_combo()
		_wait = WAIT
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _i > 0:
		_check(STEPS[_i - 1])
	if _i >= STEPS.size():
		if not _w.is_closed():
			_w.plan.close()
		_w.get_parent().remove_child(_w)
		_w.free()
		_w = null
		_combo += 1
		return false
	if _do(STEPS[_i]):
		_i += 1
	_wait = WAIT
	return false


## The key row (Haggle / Pay / Refuse) lies whole inside the visible part of the right column
func _row_shown() -> bool:
	if _w.pay_key == null:
		return false
	var sc := _w._right.get_parent() as ScrollContainer
	var view := sc.get_global_rect()
	for k in [_w.haggle_key, _w.pay_key, _w.refuse_key]:
		if not view.encloses((k as Control).get_global_rect()):
			print("   key %s at %s, column %s, scroll %d of %d" % [(k as Button).text, (k as Control).get_global_rect(), view, sc.scroll_vertical,
				int(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page)])
			return false
	return true


## [param c] lies whole inside the visible part of its scrolling column; if not, scroll to it as a player would and
## say so (the step is tried again next frame)
func _reach(c: Control) -> bool:
	var n := c.get_parent()
	while n != null and not n is ScrollContainer:
		n = n.get_parent()
	if n == null or (n as Control).get_global_rect().encloses(c.get_global_rect()):
		return true
	(n as ScrollContainer).ensure_control_visible(c)
	print("   (scrolled to %s)" % (c as Button).text)
	return false


## The line with the picked card's name, Take it and Cancel all lie inside the visible part of the card list
func _confirm_shown() -> bool:
	if _w._confirm_head == null or _w.take_key == null or _w.cancel_key == null:
		return false
	var view := (_w._list.get_parent() as Control).get_global_rect()
	for c in [_w._confirm_head, _w.take_key, _w.cancel_key]:
		if not view.encloses((c as Control).get_global_rect()):
			return false
	return true


## A left click at the centre of [param c], pushed into the root window as the mouse would
func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var p := root.get_final_transform() * (Vector2(_w.position) + _w.get_final_transform() * at)
	var move := InputEventMouseMotion.new()
	move.position = p
	move.global_position = p
	root.push_input(move)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e)


func _books() -> Dictionary:
	var s := _w.plan
	return {"coins": s.run.wallet.balance, "ambush": s.ambush_left(), "event": String(s.event.get("id", "")),
		"bag": s.run.board.items().map(func(inst: ItemInstance) -> String: return String(inst.def.id)),
		"paid": s.record.paid.size(), "haggled": s.record.haggled.size()}


## Returns false when it only scrolled to the key (the same step runs again)
func _do(step: String) -> bool:
	var s := _w.plan
	var key := _key(step)
	if key != null and step != "pay" and not _reach(key):
		return false
	_st["before"] = _books()
	match step:
		"pick_neg", "pick_haggle":
			_st["list_at"] = (_w._list.get_parent() as ScrollContainer).scroll_vertical
			_st["chip"] = key.get_global_rect()
			_st["rec"] = JSON.stringify(s.record.to_dict())
			_click(key)
		"cancel_neg", "cancel_haggle", "take_neg", "take_haggle":
			_st["confirm_free"] = _confirm_shown()     # Take it / Cancel were already in view (no scrolling by hand)
			_click(key)
		"slot_6", "slot_12", "ransom", "tray_figure", "tray_fur", "fur_back", "haggle_on", "haggle_again":
			_click(key)
		"pay":
			_st["shown"] = _row_shown()
			_st["quote"] = s.current_quote()
			_st["saving"] = s.haggle_saving()
			_st["old_pay"] = _w.pay_key
			_click(_w.pay_key)
		"late_pay":
			var old = _st.get("old_pay")
			if is_instance_valid(old):
				(old as Button).pressed.emit()
			_w.pay()
	print("STEP %s" % step)
	return true


## The key a step clicks (null: none)
func _key(step: String) -> Control:
	var s := _w.plan
	match step:
		"slot_6", "slot_12":
			return _w.advance_key
		"pick_neg", "pick_haggle":
			return _w.card_keys[F.NEG if step == "pick_neg" else F.HAGGLE]
		"cancel_neg", "cancel_haggle":
			return _w.cancel_key
		"take_neg", "take_haggle":
			return _w.take_key
		"ransom":
			return _w.event_key
		"tray_figure":
			return _w.tray_keys[TOOL.good_uid(s.run, TOOL.GOODS[1][0])]
		"tray_fur", "fur_back":
			return _w.tray_keys[TOOL.good_uid(s.run, TOOL.GOODS[2][0])]
		"haggle_on", "haggle_again":
			return _w.haggle_key
		"pay":
			return _w.pay_key
	return null


func _check(step: String) -> void:
	var s := _w.plan
	var b: Dictionary = _st["before"]
	var now := _books()
	var t := _tag()
	match step:
		"slot_6", "slot_12":
			_expect("%s %s: the slot is up, a card key to click" % [t, step], not _w.card_keys.is_empty())
		"pick_neg", "pick_haggle":
			var cid := F.NEG if step == "pick_neg" else F.HAGGLE
			_expect("%s %s: the named preview, Take it and Cancel show together in the card list (scroll %d); nothing taken yet" % [t, step,
				(_w._list.get_parent() as ScrollContainer).scroll_vertical], _w.selected == cid and _confirm_shown()
				and _w._confirm_head.text == W.tx("v_head") % _w.card_name(cid) and JSON.stringify(s.record.to_dict()) == _st["rec"])
			_shoot(step)
		"cancel_neg", "cancel_haggle":
			var cid := F.NEG if step == "cancel_neg" else F.HAGGLE
			var sc := _w._list.get_parent() as ScrollContainer
			_expect("%s %s: Cancel was in view; back to the same spot (scroll %d -> %d), the card where it was, nothing taken" % [t, step,
				int(_st["list_at"]), sc.scroll_vertical], bool(_st["confirm_free"]) and _w.selected == "" and sc.scroll_vertical == int(_st["list_at"])
				and (_w.card_keys[cid] as Control).get_global_rect() == _st["chip"] and JSON.stringify(s.record.to_dict()) == _st["rec"])
		"take_neg":
			_expect("%s: Take it was in view; Negotiation taken" % t, bool(_st["confirm_free"]) and s.record.chosen.has(String(F.NEG)))
		"take_haggle":
			_expect("%s: Take it was in view; Haggle taken" % t, bool(_st["confirm_free"]) and s.record.chosen.has(String(F.HAGGLE)))
		"ransom":
			_expect("%s: a ransom is open, asked %d" % [t, int(s.event.get("base", 0))], not s.event.is_empty())
			_expect("%s: ransom: key row whole on the first screen" % t, _row_shown())
		"tray_figure":
			_expect("%s: clay figure on the tray, Haggle would save %d" % [t, s.haggle_saving()], s.tray.size() == 1 and s.haggle_saving() > 0
				and not _w.haggle_key.disabled and _w.report_text().contains(W.tx("e_haggle_save") % s.haggle_saving()))
			_expect("%s: tray figure: key row whole on the first screen" % t, _row_shown())
		"haggle_on":
			_expect("%s: Haggle on, nothing spent yet" % t, s.haggle_on and now["ambush"] == b["ambush"] and now["coins"] == b["coins"])
			_expect("%s: haggle on: key row whole on the first screen (QA step 13)" % t, _row_shown())
			_shoot("haggle_on")
		"tray_fur":
			_expect("%s: fur added: covered, Haggle switched itself off; the reason only on its status line; key greyed; nothing spent" % t,
				not s.haggle_on and s.haggle_why() == F.H_COVERED and _w.flash == "" and _w.report_text().count(W.tx("h_covered")) == 1
				and _w.haggle_key.disabled and not _w.haggle_key.button_pressed and now["ambush"] == b["ambush"] and now["coins"] == b["coins"])
			_expect("%s: tray fur: key row whole on the first screen" % t, _row_shown())
			_shoot("covered")
		"fur_back":
			_expect("%s: fur back: Haggle stays off until pressed again" % t, not s.haggle_on and s.haggle_why() == "" and not _w.haggle_key.disabled)
			_expect("%s: fur back: key row whole on the first screen" % t, _row_shown())
		"haggle_again":
			_expect("%s: Haggle on again" % t, s.haggle_on)
			_expect("%s: haggle again: key row whole on the first screen" % t, _row_shown())
		"pay":
			var q: Dictionary = _st["quote"]
			var bag_b: Array = b["bag"]
			var bag_n: Array = now["bag"]
			_expect("%s: before the click the Pay key was whole on screen" % t, bool(_st["shown"]))
			_expect("%s: the real click paid: purse -%d, one ambush spent for %d saved, figure gone, fur kept, ransom closed, one record line"
				% [t, int(q["due"]), int(_st["saving"])], now["coins"] == int(b["coins"]) - int(q["due"]) and now["ambush"] == int(b["ambush"]) - 1
				and int(_st["saving"]) > 0 and not bag_n.has(String(TOOL.GOODS[1][0])) and bag_n.has(String(TOOL.GOODS[2][0]))
				and bag_n.size() == bag_b.size() - 1 and now["event"] == "" and now["paid"] == int(b["paid"]) + 1 and now["haggled"] == int(b["haggled"]) + 1
				and _w.pay_key == null)
			_shoot("paid")
		"late_pay":
			_expect("%s: a late press of the old Pay key (and pay() again) changes nothing" % t, JSON.stringify(now) == JSON.stringify(b))


func _shoot(what: String) -> void:
	if _shot == "":
		return
	var p := "%s/qa_faithless_%s_%s.png" % [_shot, _tag().replace(" ", "_"), what]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _end() -> void:
	_expect("sample untouched", TOOL.sample_sig(_src) == _snap)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), J.user_files() == _files0)
	_src.dispose()
	print("QA-FAITHLESS-PAY %s · %d sizes · %d BAD" % ["OK" if _bad == 0 else "FAIL", _langs.size() * _tiers.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])
