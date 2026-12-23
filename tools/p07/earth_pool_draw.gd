## P07-1L trial draw with one earth card banned for now, standalone (no run to continue, no faith pick, no save):
##     godot --path . --script res://tools/p07/earth_pool_draw.gd                     <- open the window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_pool_draw.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_draw.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/earth_pool_draw.gd -- --table=<out.md>
##                                                                                     <- the two reproducible groups (seed, steps,
##                                                                                        both sides' ids and pools, per-batch checks)
## Samples: one real run from tools/p07/earth_pool.gd (make "default"), levelled to 4 with Bedrock taken,
## then copied and shaped per tab ([constant SAMPLES]; the first [constant ROW_A] can draw, the rest are
## read only). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched.
## Replay also checks that every sample's level state and random streams, the global random stream, the
## pre-run BAN scope, the files under user:// and the item uid counter are untouched (button click
## sounds pick a random file from the global stream, so the replay mutes them).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
const SAMPLES: Array[String] = ["fresh", "no_rerolls", "last", "dealt", "qual", "generic", "repick", "select", "faithless"]
## Tabs on the first row (these can draw; the rest are read only)
const ROW_A := 3
const LEVEL := 4
const QUAL_LEVEL := 6
const REROLLS := 2
## Group 1: the default batch shows this card, the banned side gets another card instead
const HIT := &"god_earth_heavy"
## Group 2: the default batch does not show this card, both sides are identical
const SAME := &"god_earth_gem"
## An id that is not in the card table (an old save or a typo)
const OLD_ID := &"god_earth_retired"
const STEPS: Array[String] = ["start", "pick_hit", "draw_hit", "reroll", "fold", "unfold", "reroll_2", "reroll_none",
	"retry", "redraw", "pick_same", "draw_same", "restore", "to_no_rerolls", "draw_nr", "reroll_nr", "to_last",
	"last_protected", "draw_last", "to_dealt", "to_qual", "to_generic", "to_repick", "to_select", "to_faithless",
	"unknown", "back_fresh", "close"]
const SEED := 20261215

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := ""
var _w: P07EarthPoolDrawWindow = null
var _opened := false
var _host: Control = null
var _runs: Array[RunState] = []
var _samples: Array = []
var _snap: Array[String] = []
var _files0 := {}
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _hit_first: Array = []
var _got := {}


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


#region samples
## Sample runs in tab order: [{key, run}]. One real run is made, levelled and copied per tab
static func make_samples(runs: Array[RunState]) -> Array:
	var base := P.make("default")
	if base == null:
		return []
	var lv := LevelModule.of(base)
	var r := lv.rules()
	lv.xp = float(r.total_for(LEVEL))
	lv.level_seen = LEVEL
	lv.qual_done = 1
	lv.taken[String(EarthHeavenPerk.ROCK)] = 1
	base.faith_rerolls = REROLLS
	var out: Array = []
	for key in SAMPLES:
		var one := P07EarthPoolDraw.clone_run(base)
		if one == null:
			base.dispose()
			return []
		shape(one, key)
		runs.append(one)
		out.append({"key": key, "run": one})
	base.dispose()
	return out


## Turn a copy of the levelled run into sample [param key]
static func shape(one: RunState, key: String) -> void:
	var lv := LevelModule.of(one)
	var r := lv.rules()
	match key:
		"no_rerolls":
			one.faith_rerolls = 0
		"last":     # every earth normal card but one removed: that one is protected (last earth card)
			var keep := &""
			for cid in P07EarthPoolPreview.pools_of(lv)["normal"]:
				if r.god_of(cid) != EarthPool.GOD:
					continue
				if keep == &"":
					keep = cid
				else:
					lv.removed.append(String(cid))
		"dealt":
			lv.offer()
		"qual", "generic":
			lv.xp = float(r.total_for(QUAL_LEVEL))
			lv.level_seen = QUAL_LEVEL
			lv.picks_done = QUAL_LEVEL - 1
			if key == "generic":
				for cid in EarthPool.ids(r):
					if r.is_qual(cid):
						lv.taken[String(cid)] = 1
		"repick":
			lv.god_state[LevelModule.REPICK_BASE] = 1
		"select":
			EarthHeavenPerk._roll_select(lv, one)
		"faithless":
			one.selected_faith = &""


## Everything the window must not touch, as one string per sample
static func snapshot(runs: Array[RunState]) -> Array[String]:
	var out: Array[String] = []
	for one in runs:
		out.append(JSON.stringify([LevelModule.of(one).to_dict(), one.rng.to_dict(), one.run_seed, one.selected_faith, one.faith_rerolls]))
	return out


## md5 of every file under user:// (logs and caches left out)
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


## One line per side: ids, pool size and the per-batch check
static func describe(trial: P07EarthPoolDraw) -> Array[String]:
	var lines: Array[String] = []
	for side in P07EarthPoolDraw.SIDES:
		var row: Dictionary = trial.sides[side]
		var lv := trial.level_of(side)
		var a := P07EarthPoolDraw.audit(lv, row["now"], row["pool"], trial.ban if side == P07EarthPoolDraw.BANNED else &"",
			row["before"] if bool(row["rerolled"]) else [])
		lines.append("%-7s %s  (pool %d, rerolls left %d, check %s)" % [side, ", ".join(PackedStringArray(row["now"])),
			(row["pool"] as Array).size(), int(row["rerolls_left"]), "clean" if P07EarthPoolDraw.clean(a) else str(a)])
	return lines
#endregion


func _open() -> bool:
	_files0 = user_files()
	_uid0 = ItemInstance._next_uid
	_samples = make_samples(_runs)
	if _samples.is_empty():
		push_error("sample run could not start")
		finish(1)
		return false
	if _table != "":
		var ok := store_text(_table, groups_md(_samples))
		print("WROTE " if ok else "FAILED ", _table)
		_dispose()
		finish(0 if ok else 1)
		return false
	_snap = snapshot(_runs)
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07EarthPoolDrawWindow.open(_host, _samples, ROW_A)
	if not _replay:
		_w.tree_exited.connect(func():
			_dispose()
			finish(0))
	else:
		var src := LevelModule.of(_runs[0])
		print("SAMPLE fresh · seed %d · level %d · draws %d · rerolls %d · normal pool %d" % [_runs[0].run_seed, src.level(), src.draws,
			src.rerolls_left(), (P07EarthPoolPreview.pools_of(src)["normal"] as Array).size()])
	return true


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func _dispose() -> void:
	for one in _runs:
		one.dispose()
	_runs.clear()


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
		var path := "%s/p07_1l_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("sample level state, run random streams, faith and rerolls untouched", snapshot(_runs) == _snap)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("pre-run BAN scope still empty", EarthPool.BAN_SCOPE.is_empty())
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_mute(false)
	_dispose()
	_expect("files under user:// untouched", user_files() == _files0)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _has(key: String) -> bool:
	var best := ""
	for piece in P07EarthPoolDrawWindow.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return _w.report_text().contains(best) or _w.list_text().contains(best)


func _press(cid: StringName) -> void:
	var key: Button = _w.option_keys.get(cid, null)
	if key != null:
		key.pressed.emit()
	else:
		_got = _w.pick(cid)


## Default side equals a run that never opened the practice (same sample, same rerolls)
func _matches_control() -> bool:
	var t := _w.trial
	var row: Dictionary = t.sides[P07EarthPoolDraw.DEFAULT]
	var n := int(row["rerolls_used"]) - LevelModule.of(_w.sample_run()).rerolls_used
	var c := P07EarthPoolDraw.control(_w.sample_run(), n)
	var copy := t.run_of(P07EarthPoolDraw.DEFAULT)
	return c["first"] == row["first"] and c["now"] == row["now"] and c["level"] == LevelModule.of(copy).to_dict() and c["rng"] == copy.rng.to_dict()


## Both sides pass the per-batch check; the banned card is never on the banned side
func _clean() -> bool:
	var t := _w.trial
	for side in P07EarthPoolDraw.SIDES:
		var row: Dictionary = t.sides[side]
		var a := P07EarthPoolDraw.audit(t.level_of(side), row["now"], row["pool"], t.ban if side == P07EarthPoolDraw.BANNED else &"",
			row["before"] if bool(row["rerolled"]) else [])
		if not P07EarthPoolDraw.clean(a):
			return false
		if bool(row["rerolled"]) and not P07EarthPoolDraw.clean(P07EarthPoolDraw.audit(t.level_of(side), row["first"], row["pool"],
				t.ban if side == P07EarthPoolDraw.BANNED else &"")):
			return false
	return true


func _states() -> String:
	var t := _w.trial
	if not t.drawn():
		return ""
	return JSON.stringify([LevelModule.of(t.run_of(P07EarthPoolDraw.DEFAULT)).to_dict(), LevelModule.of(t.run_of(P07EarthPoolDraw.BANNED)).to_dict(), t.sides])


func _read_only(i: int, reason: String) -> void:
	var t := _w.trial
	var off := (LevelModule.of(_w.sample_run()).offer_ids as Array).duplicate()
	var got := _w.trial_draw()
	_expect("%s: read only (%s), trial draw refused, nothing made" % [SAMPLES[i], reason],
		_w.at == i and String(got["reason"]) == reason and not t.drawn() and _w.draw_key.disabled and _has("o_" + reason)
		and LevelModule.of(_w.sample_run()).offer_ids == off)


func _do(step: String) -> void:
	var before := ""
	match step:
		"pick_hit":
			_press(HIT)
		"back_fresh":
			_w.tab_keys[0].pressed.emit()
			_press(HIT)
			_w.draw_key.pressed.emit()
		"draw_hit", "redraw", "draw_same", "draw_nr", "draw_last":
			_w.draw_key.pressed.emit()
		"reroll", "reroll_2":
			_w.reroll_key.pressed.emit()
		"reroll_none", "reroll_nr":
			before = _states()
			_got = _w.reroll_both()
		"fold", "unfold":
			_w.fold_key.pressed.emit()
		"retry":
			_w.retry_key.pressed.emit()
		"pick_same":
			_press(SAME)
		"restore":
			_w.restore_key.pressed.emit()
		"to_no_rerolls", "to_last", "to_dealt", "to_qual", "to_generic", "to_repick", "to_select", "to_faithless":
			_w.tab_keys[SAMPLES.find(step.substr(3))].pressed.emit()
		"last_protected":
			_got = _w.pick(_last_card())
		"unknown":
			_got = _w.pick(OLD_ID)
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	var t := _w.trial
	if t.drawn() and step in ["draw_hit", "reroll", "reroll_2", "redraw", "draw_same", "draw_nr", "draw_last", "back_fresh"]:
		print("   seed %d · ban %s (from %s) · sample draws %d" % [t.run_of(P07EarthPoolDraw.DEFAULT).run_seed, String(t.ban) if t.ban != &"" else "none",
			t.ban_source, LevelModule.of(_w.sample_run()).draws])
		for line in describe(t):
			print("   " + line)
	match step:
		"start":
			_expect("fresh sample, nothing banned, nothing drawn, badge says practice only and this sample only",
				_w.at == 0 and _w.draft.ban == &"" and not t.drawn() and _w._badge.text == P07EarthPoolDrawWindow.tx("badge")
				and _has("r_none") and not _w.draw_key.disabled and _w.reroll_key.disabled)
		"pick_hit":
			_expect("draft bans %s, still nothing drawn (choosing never draws)" % HIT, _w.draft.ban == HIT and t.ban == HIT and not t.drawn()
				and LevelModule.of(t.source()).offer_ids.is_empty())
		"draw_hit":
			var d := t.diff()
			_hit_first = (t.sides[P07EarthPoolDraw.DEFAULT]["first"] as Array).duplicate()
			_expect("group 1: default shows %s, the banned side does not and names what came instead" % HIT,
				_hit_first.has(HIT) and not (t.sides[P07EarthPoolDraw.BANNED]["first"] as Array).has(HIT) and (d["gone"] as Array).has(HIT)
				and not (d["came"] as Array).is_empty() and _has("x_gone") and _has("x_came"))
			_expect("both batches pass the checks, default equals a never-opened control", _clean() and _matches_control())
			_expect("every card shows its effect", (t.sides[P07EarthPoolDraw.BANNED]["now"] as Array).all(func(c): return _w.column_text(P07EarthPoolDraw.BANNED).contains(_w.effect_of(StringName(c)))))
			_expect("removals untouched on both copies, the ban is the draft's", t.ban_source == "draft"
				and t.level_of(P07EarthPoolDraw.DEFAULT).removals_used == LevelModule.of(t.source()).removals_used
				and t.level_of(P07EarthPoolDraw.BANNED).removals_used == LevelModule.of(t.source()).removals_used)
		"reroll", "reroll_2":
			var n := 1 if step == "reroll" else 2
			var ok := true
			for side in P07EarthPoolDraw.SIDES:
				var row: Dictionary = t.sides[side]
				ok = ok and bool(row["rerolled"]) and int(row["rerolls_left"]) == REROLLS - n and int(row["left_before"]) == REROLLS - n + 1 \
					and int(row["rerolls_used"]) == n
			_expect("both sides rerolled once more (%d left each), before / after shown" % (REROLLS - n), ok and _has("c_before") and _has("c_left_used"))
			_expect("both batches pass the checks (banned card never back), default equals the control", _clean() and _matches_control())
		"fold":
			_expect("folded: result kept, not shown", _w.folded and t.drawn() and not _w._cols.visible and _has("r_folded"))
		"unfold":
			_expect("unfolded: the same result again", not _w.folded and _w._cols.visible and _clean() and int(t.sides[P07EarthPoolDraw.DEFAULT]["rerolls_used"]) == 1)
		"reroll_none", "reroll_nr":
			_expect("no reroll left: refused with the reason, neither side changed",
				String(_got["reason"]) == P07EarthPoolDraw.X_NONE_LEFT and String(_got["side"]) == P07EarthPoolDraw.DEFAULT
				and _states() == before and _has("f_no_rerolls"))
		"retry":
			_expect("start over drops both sides, draft kept", not t.drawn() and _w.draft.ban == HIT and _has("f_retry") and t.run_of(P07EarthPoolDraw.DEFAULT) == null)
		"redraw":
			_expect("drawing again starts from the sample: same first batch", t.sides[P07EarthPoolDraw.DEFAULT]["first"] == _hit_first and _matches_control())
		"pick_same":
			_expect("another card replaces the draft and drops both sides", _w.draft.ban == SAME and t.ban == SAME and not t.drawn() and _has("f_dropped_draw"))
		"draw_same":
			_expect("group 2: %s not in the default batch, both sides identical and the page says so" % SAME,
				not (t.sides[P07EarthPoolDraw.DEFAULT]["first"] as Array).has(SAME) and bool(t.diff()["same"]) and _has("x_same_ban")
				and _clean() and _matches_control())
		"restore":
			_expect("restore default: no ban, both sides dropped", _w.draft.ban == &"" and t.ban == &"" and not t.drawn())
		"to_no_rerolls":
			_expect("sample switched: nothing drawn, no ban", _w.at == 1 and not t.drawn() and t.ban == &"")
		"draw_nr":
			_expect("no ban: both sides identical, default equals the control", bool(t.diff()["same"]) and _has("x_same") and _clean() and _matches_control())
		"to_last":
			_expect("one earth card left: nothing may be banned, default still drawable", _w.at == 2 and _w.option_keys.is_empty() and _has("n_none") and not _w.draw_key.disabled)
		"last_protected":
			_expect("the last earth card is protected, draft unchanged", String(_got["reason"]) == P07EarthPoolPreview.R_PROTECTED
				and String(_got["why"]) == P07EarthPoolPreview.P_LAST and _w.draft.ban == &"")
		"draw_last":
			_expect("default result only: both sides identical", bool(t.diff()["same"]) and _clean() and _matches_control())
		"to_dealt":
			_read_only(3, P07EarthPoolDraw.R_DEALT)
		"to_qual":
			_read_only(4, P07EarthPoolDraw.R_QUAL)
		"to_generic":
			_read_only(5, P07EarthPoolDraw.R_GENERIC)
		"to_repick":
			_read_only(6, P07EarthPoolDraw.R_REPICK)
		"to_select":
			_read_only(7, P07EarthPoolDraw.R_SPECIAL)
		"to_faithless":
			_read_only(8, P07EarthPoolDraw.R_NOT_EARTH)
		"unknown":
			_expect("unknown id refused, draft unchanged", String(_got["reason"]) == P07EarthPoolPreview.R_UNKNOWN and _w.draft.ban == &"" and _has("f_unknown"))
		"back_fresh":
			_expect("back on the fresh sample: the same group 1 batch again", t.ban == HIT and t.sides[P07EarthPoolDraw.DEFAULT]["first"] == _hit_first and _clean())
		"close":
			_expect("closing drops the draft and both copies", _w.is_closed() and t.is_closed() and not t.drawn() and _w.draft.is_closed())


## The one earth card left in the "last" sample
func _last_card() -> StringName:
	var lv := LevelModule.of(_w.sample_run())
	for cid in P07EarthPoolPreview.pools_of(lv)["normal"]:
		if lv.rules().god_of(cid) == EarthPool.GOD:
			return cid
	return &""


#region table
## Markdown: the two reproducible groups (draw, then reroll), with seed, steps, both sides' ids and pools
static func groups_md(samples: Array) -> String:
	var fresh: Dictionary = samples[0]
	var src: RunState = fresh["run"]
	var lv := LevelModule.of(src)
	var lines: Array[String] = ["# P07-1L 对照试抽 · 两组可复现", "",
		"由 `tools/p07/earth_pool_draw.gd -- --table=<out.md>` 生成。样例：`tools/p07/earth_pool.gd` 的 default 真实开局（种子 %d），升到 %d 级、拿过 `god_earth_rock`、质变位已选 1 次、可重选 %d 次；下一次是第 %d 级的普通选牌（抽牌计数 %d）。两边都是这份样例经存档格式复制出的独立副本，默认侧不改，禁用侧只把被禁的牌记进副本的本局移除（草稿来源，不占移除次数），再各自用 `LevelModule.offer()` / `reroll()`。" % [
			src.run_seed, lv.level(), lv.rerolls_left(), int(lv.current_pick().get("level", 0)), lv.draws]]
	for g in [[HIT, "组 1：默认首抽命中被禁的牌"], [SAME, "组 2：首抽两边相同"]]:
		var t := P07EarthPoolDraw.new(fresh, g[0])
		t.draw()
		lines.append("")
		lines.append("## %s（暂时禁用 `%s`）" % [g[1], g[0]])
		lines.append("")
		lines.append("| 操作 | 侧 | 实际 ID | 可抽集合 | 张数 / 应摆 | 越界 | 隐藏 | 重复 | 漏神牌 | 漏必出 | 被禁牌出现 | 两边 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for op in ["对照试抽", "再选一次"]:
			if op == "再选一次":
				t.reroll()
			for side in P07EarthPoolDraw.SIDES:
				var row: Dictionary = t.sides[side]
				var a := P07EarthPoolDraw.audit(t.level_of(side), row["now"], row["pool"], t.ban if side == P07EarthPoolDraw.BANNED else &"",
					row["before"] if bool(row["rerolled"]) else [])
				var both := "" if side == P07EarthPoolDraw.DEFAULT else ("相同" if bool(t.diff()["same"]) else "不同")
				lines.append("| %s | %s | `%s` | %d 张（%s） | %d / %d | %s | %s | %s | %s | %s | %s | %s |" % [op, side, ", ".join(PackedStringArray(row["now"])),
					(row["pool"] as Array).size(), "含被禁牌" if (row["pool"] as Array).has(t.ban) else "不含被禁牌", int(a["count"]), int(a["want"]),
					_yn(a["out_of_pool"]), _yn(a["hidden"]), _yn(a["dupes"]), "是" if a["missing_god"] else "否",
					"是" if a["missing_guaranteed"] else "否", "是" if a["banned_seen"] else "否", both])
		var d := t.diff()
		lines.append("")
		lines.append("再选一次后：两边各剩 %d 次；默认与从未打开演练的同种子局一致：%s。这一批%s。" % [int(t.sides[P07EarthPoolDraw.DEFAULT]["rerolls_left"]),
			"是" if P07EarthPoolDraw.control(src, 1)["now"] == t.sides[P07EarthPoolDraw.DEFAULT]["now"] else "**否**",
			"两边相同" if bool(d["same"]) else "默认独有 `%s`，禁用侧换来 `%s`" % [", ".join(PackedStringArray(d["gone"])), ", ".join(PackedStringArray(d["came"]))]])
		t.close()
	lines.append("")
	lines.append("## 每份样例能否试抽")
	lines.append("")
	lines.append("| 样例 | 结果 |")
	lines.append("|---|---|")
	for s in samples:
		var why := P07EarthPoolDraw.why_not(LevelModule.of(s["run"]))
		lines.append("| %s | %s |" % [s["key"], "可试抽" if why == "" else "只读：`%s`" % why])
	return "\n".join(lines) + "\n"


static func _yn(a: Variant) -> String:
	return "无" if (a as Array).is_empty() else "`%s`" % str(a)
#endregion
