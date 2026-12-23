## P07-1V Andreus's Hiding Place (01P3) and Peek (01S3) on top of the P07-1T card pick (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/p07_faithless_scout.gd                 <- open the practice, click by hand
##     godot --headless --path . --script res://tools/p07/p07_faithless_scout.gd -- --replay [--lang=zh|en]
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_faithless_scout.gd -- --replay --shot=<dir> [--lang=zh|en]
##     godot --headless --path . --script res://tools/p07/p07_faithless_scout.gd -- --table[=<out.md>]   (bare: printed)
## The sample: the 1T sample run (free mode chapter, the real Andreus, seed 7, first spawn point, no god) without the
## ransom goods, carrying the [constant KIT] instead (constructed): a hand axe down the left bag's first column (its
## other six cells stay free: two 2x2 gaps), a round shield and three one-cell remedies in the right bag (its first
## column's top two cells stay free: with the left bag's last column they make a 2x2 that two bags share).
## Fights next to the spawn point: the real map's normal fights there (lowest ids first) get a marksman and a pit viper,
## its elite gets a flame wolf (constructed foes on the real map's spots, so a new map layout or enemy pool upstream
## does not move what the practice is about: the viper's two fangs at one moment).
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Replay ends by checking the sample, the item uid counter, the
## global random stream and user:// are untouched.
extends CliTool

const J := preload("res://tools/p07/earth_convert.gd")
const T := preload("res://tools/p07/p07_faithless_choice.gd")
const S := preload("res://core/run/faith/p07_faithless_scout.gd")
## Carried into the sample (constructed): [id, top-left cell]
const KIT := [[&"hand_axe", Vector2i(0, 0)], [&"round_shield", Vector2i(4, 0)], [&"bandage", Vector2i(3, 2)], [&"salve", Vector2i(4, 2)],
	[&"ration", Vector2i(5, 2)]]
const KIT_UID := 1_760_000_000
const STEPS: Array[String] = ["open", "slot_6", "preview_hide", "take_hide", "slot_12", "take_scout", "target", "drop", "peek",
	"fight", "fill", "again", "fight_filled", "unfill", "reload", "again_reload", "chapter", "peek_viper", "fight_viper", "close"]
const SEED := 20261218
## Staged on the real map's spots next to the spawn (see [method _stage])
const FOES: Array[String] = ["marksman", "pit_viper"]
const ELITE_FOE := "flame_wolf"

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := ""
var _w: P07FaithlessScoutWindow = null
var _opened := false
var _host: Control = null
var _src: RunState = null
var _snap := ""
var _files0 := {}
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _st := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = String(opts.get("table", ""))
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


#region samples (shared by the table and the tests)
## The 1T sample run of [param char_id] without the goods, with the [constant KIT] when [param kit] (null when no run
## starts); the caller disposes it
static func make_sample(char_id: StringName = S.CHAR, kit: bool = true) -> RunState:
	var r: RunState = T.make_sample(char_id, T.FUNDS, false)
	if r == null:
		return r
	_stage(r)
	if not kit:
		return r
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = KIT_UID
	for k in KIT:
		var def := r.items.get_def(k[0])
		if def != null:
			r.board.place(ItemInstance.create(def), k[1], 0)
	ItemInstance._next_uid = saved
	return r


## The spots next to [param r]'s spawn, found on the real map: {"normal": [ids of normal fights, lowest first], "elite": [..]}
static func spots(r: RunState) -> Dictionary:
	var ids := r.map.neighbors(r.travel.current_id)
	ids.sort()
	var out := {"normal": [], "elite": []}
	for id in ids:
		var n := r.map.get_node(id)
		if not EnemyKit.has_enemy(n.content):
			continue
		if n.type == &"battle":
			(out["normal"] as Array).append(id)
		elif n.type == &"elite":
			(out["elite"] as Array).append(id)
	return out


## Put [constant FOES] on the first normal fights next to the spawn and [constant ELITE_FOE] on the first elite there,
## each built by the real placer at the spot's own strength (a fixed stream per spot; uid counter and global stream kept)
static func _stage(r: RunState) -> void:
	var at := spots(r)
	var want: Array = []
	for i in mini(FOES.size(), (at["normal"] as Array).size()):
		want.append([int(at["normal"][i]), FOES[i]])
	if not (at["elite"] as Array).is_empty():
		want.append([int(at["elite"][0]), ELITE_FOE])
	var saved := ItemInstance._next_uid
	for w in want:
		var n := r.map.get_node(int(w[0]))
		var def := r.enemies.enemy(StringName(String(w[1])))
		if def == null or String(n.content.get("enemy", "")) == String(w[1]):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED + int(w[0])
		n.content = EnemyPlacer.build_content(def, r.pool, r.items, int(n.content.get("strength", 0)), rng, r.carry_rule, r.bag_pool)["content"]
	ItemInstance._next_uid = saved


## The kit item by id on [param r]'s board (uid, -1 = not there)
static func kit_uid(r: RunState, id: StringName) -> int:
	return T.good_uid(r, id)


## The first neighbour of the copy's spot holding [param enemy] (-1 = none)
static func node_of(r: RunState, enemy: String) -> int:
	var ids := r.map.neighbors(r.travel.current_id)
	ids.sort()
	for id in ids:
		if String(r.map.get_node(id).content.get("enemy", "")) == enemy:
			return id
	return -1


## What must not change in the sample: the 1T fields, the map clock, the layout and every item's state
static func sample_sig(r: RunState) -> String:
	var states: Array = r.board.items().map(func(inst: ItemInstance) -> Array: return [inst.uid, inst.origin, inst.rotation, inst.state])
	states.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return T.sample_sig(r) + JSON.stringify([r.travel.clock.total, str(states), r.travel.current_id])


## One pick order on a fresh session: at qual slots 6, 12, 18 take [param picks] in order ("g" = the first generic card,
## else a card id), then a Peek and a practice fight at both normal fights next to you. Returns {session, rows, peek,
## fight}; the caller closes the session
static func path(src: RunState, picks: Array) -> Dictionary:
	var s := S.new(src)
	s.start()
	var rows: Array[Dictionary] = []
	for i in picks.size():
		s.advance()
		var st := s.slot_now()
		var took := ""
		if String(picks[i]) == "g":
			took = String(s.take_generic(0)["id"])
		elif String(s.take_card(String(picks[i]))["reason"]) == "":
			took = String(picks[i])
		rows.append({"slot": int(st["level"]), "open": bool(st["open"]), "took": took, "hide": s.hide_why(), "ambush": s.ambush_left()})
	var peeks := {}
	var fights := {}
	for enemy in ["marksman", "pit_viper"]:
		var id := node_of(s.run, enemy)
		peeks[enemy] = s.scout(id)
		fights[enemy] = s.fight_trial(id)
	return {"session": s, "rows": rows, "peek": peeks, "fight": fights}
#endregion


#region window replay
func _open() -> bool:
	_files0 = J.user_files()
	_src = make_sample()
	if _src == null:
		push_error("sample run could not start")
		finish(1)
		return false
	if _table != "":
		if _table == "true":     # bare --table: print it
			print(table_md(_src))
			_src.dispose()
			finish(0)
			return false
		var ok := store_text(_table, table_md(_src))
		print("WROTE " if ok else "FAILED ", _table)
		_src.dispose()
		finish(0 if ok else 1)
		return false
	_snap = sample_sig(_src)
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07FaithlessScoutWindow.open_scout(_host, _src)
	if not _replay:
		_w.tree_exited.connect(func():
			_src.dispose()
			finish(0))
	else:
		print("SAMPLE %s · seed %d · faith '%s' · level %d · ambush %d · countdown %d · bag %s" % [_src.character_id, _src.run_seed, _src.selected_faith,
			LevelModule.of(_src).level(), _src.skills.uses_of(S.AMBUSH), CountdownModule.of(_src).left(),
			", ".join(PackedStringArray(_src.board.items().map(func(inst: ItemInstance) -> String: return "%s@%d,%d" % [inst.def.id, inst.origin.x, inst.origin.y])))])
	return true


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
		var p := "%s/p07_1v_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(p)
		print("SHOT ", p)
		_i += 1
	return false


func _end() -> void:
	_expect("sample untouched (level, random stream, seed, faith, coins, Vitality, bag and item states, ambush, map clock, spot)", sample_sig(_src) == _snap)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), J.user_files() == _files0)
	_mute(false)
	_src.dispose()
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


## The window shows this template's longest fixed piece
func _has(key: String) -> bool:
	var parts := P07FaithlessScoutWindow.stx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return (_w.list_text() + "\n" + _w.report_text()).contains(best)


func _do(step: String) -> void:
	var s := _w.sp()
	if s.run != null:
		_st["clock"] = s.run.travel.clock.total
		_st["left"] = CountdownModule.of(s.run).left()
		_st["untouched"] = s.untouched_sig()
	match step:
		"slot_6", "slot_12":
			_w.advance_key.pressed.emit()
		"preview_hide":
			(_w.card_keys[S.HIDE] as Button).pressed.emit()
		"take_hide":
			_w.take_key.pressed.emit()
		"take_scout":
			(_w.card_keys[S.SCOUT] as Button).pressed.emit()
			_w.take_key.pressed.emit()
		"target":
			_st["node"] = node_of(s.run, "marksman")
			(_w.target_keys[_st["node"]] as Button).grab_focus()     # QA-Faithless-Scout: as by keyboard, the ring shows
			(_w.target_keys[_st["node"]] as Button).pressed.emit()
		"drop":
			_w.drop_key.pressed.emit()
		"peek":
			(_w.target_keys[_st["node"]] as Button).grab_focus()
			(_w.target_keys[_st["node"]] as Button).pressed.emit()
			_w.scout_key.pressed.emit()
		"fight", "fight_filled", "fight_viper":
			_w.fight_key.pressed.emit()
		"fill", "unfill":
			_st["filler"] = s.filler()
			_w.fill_key.pressed.emit()
		"again":
			_w.scout_key.pressed.emit()
		"reload":
			_st["scouts"] = s.scouts.keys()
			_w.reload_key.pressed.emit()
		"again_reload":
			(_w.target_keys[_st["node"]] as Button).pressed.emit()
			_w.scout_key.pressed.emit()
		"chapter":
			_w.chapter_key.pressed.emit()
		"peek_viper":
			_st["node"] = node_of(s.run, "pit_viper")
			(_w.target_keys[_st["node"]] as Button).pressed.emit()
			_w.scout_key.pressed.emit()
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	_check(step)


func _try_rows() -> Dictionary:
	return S.scout_rows(_w.shown["try"]) if not _w.shown.is_empty() else {}


func _check(step: String) -> void:
	var s := _w.sp()
	match step:
		"open":
			var states := {}
			for r in s.targets():
				states[String(s.run.map.get_node(int(r["node"])).content.get("enemy", ""))] = String(r["state"])
			_expect("explicit faithless, the opening pick as usual; Hiding Place not taken; next to the spawn: marksman and pit viper (normal), flame wolf (elite only)",
				s.faithless() == "" and _has("h_not_held") and states == {"marksman": S.T_OK, "pit_viper": S.T_OK, "flame_wolf": S.T_NOT_NORMAL}
				and _w.target_keys.size() == 2 and _has("t_not_normal"))
		"slot_6":
			_expect("level 6 slot: four cards to settle (Negotiation, Hiding Place, Haggle, Peek), four rules only",
				int(s.slot_now()["level"]) == 6 and _w.card_keys.size() == 4 and _w.card_keys.has(S.HIDE) and _w.card_keys.has(S.SCOUT))
		"preview_hide":
			_expect("click Hiding Place: the bag keeps a gap now, every fight start looks again; nothing spent",
				_w.selected == S.HIDE and _has("n_ready") and _has("v_next_hide") and s.record.chosen.is_empty())
		"take_hide":
			_expect("take Hiding Place: level 6 spent on it; the bag's two gaps count once: it works", s.record.chosen == ["01P3"] and s.hide_why() == ""
				and S.hide_spots(s.run.board).size() == 2 and _has("h_ready") and _has("h_many"))
		"slot_12":
			_expect("level 12 slot: Hiding Place taken, Peek still open", int(s.slot_now()["level"]) == 12 and _w.card_keys.has(S.SCOUT)
				and not _w.card_keys.has(S.HIDE))
		"take_scout":
			_expect("take Peek on level 12 (two slots, two cards)", s.record.chosen == ["01P3", "01S3"] and s.record.slots.size() == 2)
		"target":
			var q := s.scout_quote(int(_st["node"]))
			_expect("choose the marksman: Peek's price before paying (countdown %d to %d)" % [int(q["left"]), int(q["left"]) - int(q["cost"])],
				_w.target == int(_st["node"]) and int(q["cost"]) == 1 and not bool(q["ends"]) and _has("q_cost") and _w.scout_key != null
				and (_w.target_keys[_st["node"]] as Control).has_focus()
				and s.run.travel.clock.total == int(_st["clock"]))
		"drop":
			_expect("cancel: nothing spent, nothing tried", _w.target == -1 and s.run.travel.clock.total == int(_st["clock"]) and s.scouts.is_empty())
		"peek":
			var r := _try_rows()
			var t: Dictionary = _w.shown.get("try", {})
			# QA-Faithless-Scout: Hiding Place is held and the gap kept when paying, so the expected first Health lost is after it
			# (his first hit of 8 all taken at 1.0 s: 2.0 s; 1.0 s without it)
			_expect("Peek: 1 map time paid the real way (countdown %d to %d), the first 4 s: you strike first at %s s, first stamina miss not seen, expected first Health lost at %s s with Hiding Place (%s s without); no ambush, no item state touched" % [
					int(_st["left"]), CountdownModule.of(s.run).left(), P07FaithlessScoutWindow.secs(int((t.get("me_first", {}) as Dictionary).get("t", -1))), P07FaithlessScoutWindow.secs(int((r.get("loss", {}) as Dictionary).get("t", -1))),
					P07FaithlessScoutWindow.secs(int((t.get("loss_base", {}) as Dictionary).get("t", -1)))],
				s.run.travel.clock.total == int(_st["clock"]) + 1 and CountdownModule.of(s.run).left() == int(_st["left"]) - 1 and not r.is_empty()
				and String(r["first"]["who"]) == "me" and String(r["short"]["state"]) == S.R_UNSEEN and String(r["loss"]["state"]) == S.R_SEEN
				and int(r["loss"]["t"]) == StatMath.from_float(2.0) and int((t.get("loss_base", {}) as Dictionary).get("t", -1)) == StatMath.from_float(1.0)
				and s.untouched_sig() == String(_st["untouched"]) and _has("s_head") and _has("s_first_me") and _has("s_still") and _has("s_unseen"))
		"fight":
			var f := s.fight
			var led: Dictionary = f.get("with", {})
			_expect("practice fight start at the marksman: Hiding Place works, his first hit (%d) all taken, first Health lost %s s instead of %s s; no map time, no ambush" % [
					StatMath.to_int(int(led.get("cut", 0))), P07FaithlessScoutWindow.secs(int(led.get("first_loss", -1))), P07FaithlessScoutWindow.secs(int((f.get("without", {}) as Dictionary).get("first_loss", -1)))],
				String(f.get("why", "x")) == "" and bool(led["whole"]) and bool(led["kept"]) and int(led["first_loss"]) > int((f["without"] as Dictionary)["first_loss"])
				and s.run.travel.clock.total == int(_st["clock"]) and s.untouched_sig() == String(_st["untouched"]) and _has("f_on") and _has("f_whole"))
		"fill":
			_expect("put the bandage into the gap (constructed): no bag keeps a 2x2 of its own, the one two bags make does not count",
				s.fills.has(int(_st["filler"])) and s.hide_why() == S.HD_CROSS and not S.cross_spots(s.run.board).is_empty() and _has("h_cross_only")
				and _has("l_fill"))
		"again":
			_expect("look at the marksman again: free, the first estimate, the bag has changed since",
				bool(_w.shown.get("again", false)) and bool(_w.shown.get("changed", false)) and s.run.travel.clock.total == int(_st["clock"]) and _has("s_changed"))
		"fight_filled":
			var f := s.fight
			_expect("fight start again with the gap filled: Hiding Place does nothing, first Health lost at his first hit",
				String(f.get("why", "")) == S.HD_CROSS and not bool((f["with"] as Dictionary)["used"])
				and int((f["with"] as Dictionary)["first_loss"]) == int((f["without"] as Dictionary)["first_loss"]) and _has("f_off"))
		"unfill":
			_expect("put the bandage back: the gap is there again", s.fills.is_empty() and s.hide_why() == "" and _has("l_unfill"))
		"reload":
			_expect("save and load: the cards, the Peek made this chapter and the map time as they were", s.scouts.keys() == _st["scouts"]
				and s.record.chosen == ["01P3", "01S3"] and s.run.travel.clock.total == int(_st["clock"]) and _w.target == -1)
		"again_reload":
			_expect("after loading, the marksman again: still the first estimate, free, the bag as it was", bool(_w.shown.get("again", false))
				and not bool(_w.shown.get("changed", true)) and s.run.travel.clock.total == int(_st["clock"]) and _has("s_same"))
		"chapter":
			var st := ""
			for r in s.targets():
				if int(r["node"]) == node_of(s.run, "marksman"):
					st = String(r["state"])
			_expect("next chapter (constructed): the marksman can be peeked at again (one try a fight a chapter)", s.record.chapter == 2 and st == S.T_OK)
		"peek_viper":
			var r := _try_rows()
			_expect("Peek at the pit viper: 1 map time, you strike first, first Health lost at %s s" % P07FaithlessScoutWindow.secs(int((r.get("loss", {}) as Dictionary).get("t", -1))),
				s.run.travel.clock.total == int(_st["clock"]) + 1 and not r.is_empty() and String(r["loss"]["state"]) == S.R_SEEN
				and s.untouched_sig() == String(_st["untouched"]))
		"fight_viper":
			var led: Dictionary = s.fight.get("with", {})
			var same := (led.get("rows", []) as Array).filter(func(x: Dictionary) -> bool: return int(x["t"]) == int(led.get("at", -1)) and not bool(x["dot"])).size()
			_expect("fight start at the pit viper: two fangs at the same moment, Hiding Place takes the first (all of it), the second still costs Health then (%d hits at %s s)" % [same, P07FaithlessScoutWindow.secs(int(led.get("at", -1)))],
				bool(led.get("whole", false)) and same >= 2 and int(led["first_loss"]) == int(led["at"]))
		"close":
			_expect("closing drops the copy and the record", _w.is_closed() and s.is_closed() and s.run == null)
#endregion


#region table
static func _secs(t: int) -> String:
	return "—" if t < 0 else "%.1f" % StatMath.to_float(t)


static func _hp(v: int) -> String:
	return str(StatMath.to_int(v))


const MARKS := {"hand_axe": "A", "round_shield": "S", "bandage": "B", "salve": "V", "ration": "R"}


static func _board_lines(board: GridInventory) -> Array[String]:
	var out: Array[String] = ["```"]
	for y in 3:
		var line := ""
		for x in board.size.x:
			var c := Vector2i(x, y)
			if board.bag_at(c) == GridInventory.EMPTY_UID:
				line += " #"
			elif board.cell_uid(c) != GridInventory.EMPTY_UID:
				var id := String(board.get_item(board.cell_uid(c)).def.id)
				line += " " + String(MARKS.get(id, id.substr(0, 1).to_upper()))
			else:
				line += " ."
		out.append(line)
	out.append("```")
	return out


static func _ledger_row(name: String, hits: Array, on: bool) -> String:
	var led := S.hide_ledger(hits, on)
	return "| %s | %s | %s | %s | %s | %s | %s | %s |" % [name, "是" if bool(led["used"]) else "否", _hp(int(led["cut"])), _hp(int(led["left"])),
		"是" if bool(led["whole"]) else "否", "是" if bool(led["dot_first"]) else "否", _secs(int(led["first_loss"])), _secs(int(led["first_loss_without"]))]


static func _hit(t: float, hp: float, dot := false) -> Dictionary:
	return {"t": StatMath.from_float(t), "hp": StatMath.from_float(hp), "dot": dot, "uid": 0}


static func table_md(src: RunState) -> String:
	var lines: Array[String] = ["# P07-1V 安德烈乌斯的藏身与探头 · 演练记录", "",
		"由 `tools/p07/p07_faithless_scout.gd -- --table=<out.md>` 生成。数值是首测参数：藏身最多抵 %d，探头花 %d 点地图时间、看开场 %d 秒；开战演练看前 %d 秒。" % [S.HIDE_CAP, S.SCOUT_COST, int(S.SCOUT_SEC), int(S.FIGHT_SEC)], "",
		"**真实部分**：1T 的真实新局（自由模式、种子 %d、真实的安德烈乌斯和牌表、偷袭 %d 次），站在第一个出生点；选牌走真实 `LevelModule`；背包格子、包的形状、占用走真实 `GridInventory`；探头花时间走真实的原地耗时（`MapTravel.wait` + 事件的 `waited`：倒计时、侵蚀、猎手、倒计时用完行动失败），付钱前的代价走 `ActionPreview.waiting`；试演用真实编译（`compile_player` 预览、`EnemyKit.spec_of`）和真实战斗规则（`BattleSim.run_context`）。" % [src.run_seed, src.skills.uses_of(S.AMBUSH)],
		"**构造部分**：包里的东西（手斧、圆盾、绷带、药膏、口粮）是摆进去的；「明确无信」由演练给定；试演里所有随机都按不触发（暴击、概率效果不发生，随机挑选取第一项）；藏身按试演里敌方的命中事后记账，不回写战斗；往空位放一件是构造的整理；换章是存档往返加章号。", ""]
	lines.append("出生点的背包（上三行；左包 x=0～2，右包 x=3～5；. 空格，# 不在包里，A 手斧、S 圆盾、B 绷带、V 药膏、R 口粮）：")
	lines.append_array(_board_lines(src.board))
	lines.append("")
	lines.append("## 四条路径")
	var paths := [["藏身先：6 级藏身、12 级探头、18 级通用", ["01P3", "01S3", "g"]], ["探头先：6 级探头、12 级藏身、18 级通用", ["01S3", "01P3", "g"]],
		["只取通用：6、12、18 级都拿通用", ["g", "g", "g"]], ["只拿探头：6 级探头、12、18 级通用", ["01S3", "g", "g"]]]
	for p in paths:
		var got := path(src, p[1])
		var s: S = got["session"]
		lines.append("")
		lines.append("### " + String(p[0]))
		lines.append("")
		lines.append("| 质变位 | 给专属牌 | 选了 | 藏身（这时的背包） | 偷袭余 |")
		lines.append("|---|---|---|---|---|")
		for row in got["rows"]:
			lines.append("| %d | %s | `%s` | %s | %d |" % [int(row["slot"]), "是" if bool(row["open"]) else "否", row["took"], String(row["hide"]) if String(row["hide"]) != "" else "生效", int(row["ambush"])])
		lines.append("")
		lines.append("| 战点 | 探头 | 先出手 | 首次缺耐 | 首次掉血 | 开战：藏身 | 第一下挡 | 首次实际掉血（不算藏身） |")
		lines.append("|---|---|---|---|---|---|---|---|")
		for enemy in ["marksman", "pit_viper"]:
			var pk: Dictionary = got["peek"][enemy]
			var f: Dictionary = got["fight"][enemy]
			var rows := S.scout_rows(pk.get("try", {})) if String(pk["reason"]) == "" else {}
			var led: Dictionary = f.get("with", {})
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s（%s） |" % [enemy, String(pk["reason"]) if String(pk["reason"]) != "" else "花 1",
				"%s %s" % [rows["first"]["who"], _secs(int(rows["first"]["t"]))] if not rows.is_empty() else "—",
				String(rows["short"]["state"]) if not rows.is_empty() else "—", _secs(int(rows["loss"]["t"])) if not rows.is_empty() else "—",
				String(f["why"]) if String(f["why"]) != "" else "生效", _hp(int(led.get("cut", 0))), _secs(int(led.get("first_loss", -1))),
				_secs(int((f["without"] as Dictionary).get("first_loss", -1)))])
		lines.append("")
		lines.append("偷袭余 %d、地图时间 %d；记录：%s" % [s.ambush_left(), s.run.travel.clock.total, JSON.stringify(s.record.to_dict())])
		s.close()
	_hide_cases(src, lines)
	_ledger_cases(lines)
	_scout_cases(src, lines)
	_ids(lines)
	return "\n".join(lines) + "\n"


## Layouts: the gap left, one cell filled, a full bag, gaps in both bags, an item across two bags
static func _hide_cases(src: RunState, lines: Array[String]) -> void:
	lines.append("")
	lines.append("## 藏身看背包（开战那一刻）")
	lines.append("")
	lines.append("| 摆法 | 单包 2×2 空位 | 两包拼出的 2×2 | 藏身 |")
	lines.append("|---|---|---|---|")
	var s := S.new(src)
	s.start()
	var b := s.run.board
	var row := func(name: String) -> String:
		return "| %s | %s | %s | %s |" % [name, str((S.hide_spots(b) as Array).map(func(x: Dictionary) -> String: return "包%d@%d,%d" % [int(x["bag"]), (x["at"] as Vector2i).x, (x["at"] as Vector2i).y])),
			str(S.cross_spots(b)), S.board_why(b) if S.board_why(b) != "" else "生效"]
	lines.append(row.call("出生点（左包留 2×3）"))
	var band := kit_uid(s.run, &"bandage")
	s.toggle_fill(band)
	lines.append(row.call("绷带放进空位（左包剩一列）"))
	var ration := kit_uid(s.run, &"ration")
	var inst := b.get_item(ration)
	b.remove(ration)
	b.place(inst, Vector2i(2, 0), 0)
	lines.append(row.call("再把口粮放到左包右上角（左右都没有）"))
	b.remove(ration)
	b.place(inst, Vector2i(5, 2), 0)
	s.toggle_fill(band)
	var shield := kit_uid(s.run, &"round_shield")
	var sh := b.get_item(shield)
	b.remove(shield)
	lines.append(row.call("拿掉圆盾（两只包各有空位，只算一次）"))
	b.place(sh, Vector2i(2, 0), 0)
	lines.append(row.call("圆盾跨在两只包上（左包剩 1×3）"))
	s.close()


## The ledger: 18 and 19, all taken by armour first, several hits at once, damage over time first, no card
static func _ledger_cases(lines: Array[String]) -> void:
	lines.append("")
	lines.append("## 藏身记账（敌方命中按防御和护盾之后的实际扣血）")
	lines.append("")
	lines.append("| 情形 | 用上 | 挡了 | 这一下还扣 | 全挡 | 持续伤害先到 | 首次实际掉血 | 不算藏身 |")
	lines.append("|---|---|---|---|---|---|---|---|")
	lines.append(_ledger_row("第一下扣 18", [_hit(1.0, 18), _hit(2.0, 18)], true))
	lines.append(_ledger_row("第一下扣 19", [_hit(1.0, 19), _hit(2.0, 18)], true))
	lines.append(_ledger_row("第一下被护甲全挡（扣 0），第二下扣 12", [_hit(1.0, 0), _hit(2.0, 12)], true))
	lines.append(_ledger_row("同一刻三段：7、7、7", [_hit(1.0, 7), _hit(1.0, 7), _hit(1.0, 7)], true))
	lines.append(_ledger_row("持续伤害 3 先到，再来一下 15", [_hit(0.5, 3, true), _hit(1.5, 15)], true))
	lines.append(_ledger_row("只有持续伤害", [_hit(0.5, 3, true), _hit(1.5, 3, true)], true))
	lines.append(_ledger_row("没拿藏身 / 背包不留空：第一下 15", [_hit(1.0, 15), _hit(2.0, 15)], false))
	lines.append("")
	lines.append("给 L2-03 的判定样例：「全挡」且「持续伤害先到」为否时，先手准备撑过这一下，到「首次实际掉血」才断；同一刻还有别的命中时（上表三段那行）照样在那一刻断。")


## Peek: unknown vs not seen, short time, running out, the elite, a walked node, an unknown foe, revisits and loading
static func _scout_cases(src: RunState, lines: Array[String]) -> void:
	lines.append("")
	lines.append("## 探头的边界")
	lines.append("")
	lines.append("| 情形 | 结果 |")
	lines.append("|---|---|")
	var s := S.new(src)
	s.start()
	s.advance()
	s.take_card(S.SCOUT)
	var mark := node_of(s.run, "marksman")
	var viper := node_of(s.run, "pit_viper")
	var wolf := node_of(s.run, "flame_wolf")
	var u0 := s.untouched_sig()
	var c0 := s.run.travel.clock.total
	var q := s.scout_quote(mark)
	lines.append("| 付钱前（神射手） | 倒计时 %d → %d，到期 %s；地图时间不动（%d） |" % [int(q["left"]), int(q["left"]) - int(q["cost"]), str(q["ends"]), s.run.travel.clock.total])
	lines.append("| 精英（烈焰狼） | `%s` |" % s.scout_why(wolf))
	var p1 := s.scout(mark)
	var rows := S.scout_rows(p1["try"])
	lines.append("| 探头神射手（只拿探头） | 地图时间 %d → %d；先出手 %s %s 秒，首次缺耐 %s，首次掉血 %s 秒；随机按不触发 %d 次；偷袭与物品状态不变 %s |" % [c0, s.run.travel.clock.total,
		rows["first"]["who"], _secs(int(rows["first"]["t"])), rows["short"]["state"], _secs(int(rows["loss"]["t"])), int(p1["try"]["rolls"]), str(s.untouched_sig() == u0)])
	var hs := S.new(src)     # QA-Faithless-Scout: Hiding Place and Peek both held, the gap kept when paying
	hs.start()
	hs.advance()
	hs.take_card(S.HIDE)
	hs.advance()
	hs.take_card(S.SCOUT)
	var ph: Dictionary = hs.scout(mark)["try"]
	lines.append("| 藏身 + 探头（神射手） | 预计首次掉血 %s 秒（藏身全挡 %s 秒那一下）；不算藏身 %s 秒 |" % [_secs(int(S.scout_rows(ph)["loss"]["t"])), _secs(int(ph["hide"]["at"])),
		_secs(int(ph["loss_base"]["t"]))])
	hs.close()
	var p2 := s.scout(mark)
	lines.append("| 再看一眼（同章同点） | 免费（时间 %d）、当时的估算、背包变了：%s |" % [s.run.travel.clock.total, str(p2["changed"])])
	s.toggle_fill(s.filler())
	lines.append("| 往空位放一件后再看 | 背包变了：%s，仍是当时的估算 |" % str(s.scout(mark)["changed"]))
	s.toggle_fill(s.filler())
	var d := s.save()
	var back := S.new(src)
	back.load_save(d)
	lines.append("| 读档后再看 | 免费：%s，时间 %d |" % [str(back.scout(mark)["again"]), back.run.travel.clock.total])
	back.close()
	var long := S.trial(s.run, s.run.map.get_node(viper), 12.0)
	var lr := S.scout_rows(long)
	lines.append("| 未见与未知 | 4 秒：神射手首次缺耐 `%s`；对手有东西没摆上时，三行都写 `%s`（构造） |" % [rows["short"]["state"], S.scout_rows({"left_out": 1})["short"]["state"]])
	lines.append("| 毒蛇 12 秒（对照） | 首次掉血 %s 秒（%s），一方倒下 %s 秒 |" % [_secs(int(lr["loss"]["t"])), "持续伤害" if bool(lr["loss"]["dot"]) else "直接命中", _secs(int(long["ended"]))])
	s.run.map.get_node(viper).state = MapNode.State.VISITED
	lines.append("| 走过的点（构造） | `%s` |" % s.scout_why(viper))
	s.run.map.get_node(viper).state = MapNode.State.UNVISITED
	var foe: Dictionary = s.run.map.get_node(viper).content.duplicate(true)
	s.run.map.get_node(viper).type = &"random"
	lines.append("| 对手未知（构造：毒蛇点改成随机点） | `%s`，不花时间（%d） |" % [s.scout_why(viper), s.run.travel.clock.total])
	s.run.map.get_node(viper).type = &"battle"
	s.run.map.get_node(viper).content = foe
	var cd := CountdownModule.of(s.run)
	s.run.travel.clock.spend(cd.left() - 1, &"test")
	var q2 := s.scout_quote(viper)
	lines.append("| 时间不足（构造：倒计时剩 1） | 付钱前写倒计时 %d → %d，到期 %s |" % [int(q2["left"]), int(q2["left"]) - int(q2["cost"]), str(q2["ends"])])
	var p3 := s.scout(viper)
	lines.append("| 照付（到期） | `%s`，行动失败 %s，原因 `%s`；没有估算 |" % [String(p3["reason"]), str(s.run.is_over()), String(s.run.end_reason)])
	s.close()
	var o := make_sample(&"marcus")
	if o != null:
		var m := S.new(o)
		m.start()
		lines.append("| 其他角色（马库斯） | `%s`；八张都不给 |" % m.faithless())
		m.close()
		o.dispose()


static func _ids(lines: Array[String]) -> void:
	lines.append("")
	lines.append("## 八个 ID")
	lines.append("")
	lines.append("| 编号 | 本卡 | 1T | 说明 |")
	lines.append("|---|---|---|---|")
	for cid in S.card_ids():
		var here := cid in [S.HIDE, S.SCOUT, S.NEG, S.HAGGLE]
		lines.append("| %s | %s | %s | %s |" % [cid, "可演练" if here else "仅看规则", "可演练" if S.wired(cid) else "仅看规则",
			"本卡新接" if cid in [S.HIDE, S.SCOUT] else ("沿用 1T" if here else "归 L2-03")])
#endregion
