## P07-1H earth card pool preview, standalone (no run to continue, no faith pick, no save):
##     godot --path . --script res://tools/p07/earth_pool_preview.gd                   <- open the preview, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_pool_preview.gd -- --replay [--lang=zh|en]
##                                                                                       <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_preview.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                       <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/earth_pool_preview.gd -- --table=<out.md>
##                                                                                       <- per sample: expected vs actual id difference of
##                                                                                          every option, protection and not-drawable reasons
## Samples come from tools/p07/earth_pool.gd (make: default / prereq / all_quals). Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched, 1 = a step did not match.
## Replay also checks that every sample's level state, run random streams, the global random stream
## and the pre-run BAN scope are untouched (button click sounds pick a random file from the global
## stream, so the replay mutes them; they are not preview state).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
const SAMPLES: Array[String] = ["default", "prereq", "all_quals"]
const STEPS: Array[String] = ["start", "pick_a", "again", "pick_a2", "replace_b", "restore", "pick_b",
	"protected", "to_prereq", "refine", "to_all_quals", "old_id", "generic", "close"]
const SEED := 20261215
## An id that is not in the card table (an old save or a typo)
const OLD_ID := &"god_earth_retired"

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := ""
var _w: P07EarthPoolPreviewWindow = null
var _opened := false
var _host: Control = null
var _runs: Array[RunState] = []
var _snap: Array[String] = []
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _a := &""
var _b := &""
var _default_after: Array = []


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


## Sample runs, in tab order: [{key, lv}]
static func make_samples(runs: Array[RunState]) -> Array:
	var out: Array = []
	for key in SAMPLES:
		var one := P.make(key)
		if one == null:
			return []
		runs.append(one)
		out.append({"key": key, "lv": LevelModule.of(one)})
	return out


## Everything a preview must not touch, as one string per sample
static func snapshot(runs: Array[RunState]) -> Array[String]:
	var out: Array[String] = []
	for one in runs:
		out.append(JSON.stringify([LevelModule.of(one).to_dict(), one.rng.to_dict(), one.run_seed]))
	return out


func _open() -> bool:
	var samples := make_samples(_runs)
	if samples.is_empty():
		push_error("sample run could not start")
		finish(1)
		return false
	if _table != "":
		var ok := store_text(_table, table_md(samples))
		print("WROTE " if ok else "FAILED ", _table)
		_dispose()
		finish(0 if ok else 1)
		return false
	_snap = snapshot(_runs)
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07EarthPoolPreviewWindow.open(_host, samples)
	if not _replay:
		_w.tree_exited.connect(func():
			_dispose()
			finish(0))
	var options: Array = _w.draft.info["options"]
	_a = options[0]
	_b = options[1]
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
		var path := "%s/p07_1h_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	var same := snapshot(_runs) == _snap
	_expect("sample level state and run random streams untouched", same)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("pre-run BAN scope still empty", EarthPool.BAN_SCOPE.is_empty())
	_mute(false)
	_dispose()
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


## The report holds this text (the longest fixed piece of a %-template)
func _has(key: String) -> bool:
	var best := ""
	for piece in P07EarthPoolPreviewWindow.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return _w._report.text.contains(best)


func _press(cid: StringName) -> void:
	var key: Button = _w.option_keys.get(cid, null)
	if key != null:
		key.pressed.emit()
	else:
		_w.pick(cid)


func _gone_is(ids: Array) -> bool:
	var res := _w.draft.result()
	var before: Array = res["before"]
	var after: Array = res["after"]
	var want := before.filter(func(c): return not ids.has(c))
	return res["gone"] == ids and (res["added"] as Array).is_empty() and after == want \
		and res["qual_after"] == res["qual_before"] and int(res["shown_after"]) == int(res["shown_before"])


func _do(step: String) -> void:
	var got := {}
	match step:
		"pick_a", "again", "pick_a2":
			_press(_a)
		"replace_b", "pick_b":
			_press(_b)
		"restore":
			_w.restore_key.pressed.emit()
		"protected":
			got = _w.pick(EarthHeavenPerk.COMPRESS)
		"to_prereq":
			_w.tab_keys[1].pressed.emit()
		"refine":
			_press(EarthHeavenPerk.REFINE)
		"to_all_quals":
			_w.tab_keys[2].pressed.emit()
		"old_id":
			got = _w.pick(OLD_ID)
		"generic":
			got = _w.pick(&"card_hp_flat")
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	var d := _w.draft
	match step:
		"start":
			_default_after = d.result()["after"]
			_expect("default sample, nothing excluded, badge says preview only",
				d.ban == &"" and _w.at == 0 and _w._badge.text == P07EarthPoolPreviewWindow.tx("badge") and _has("r_no_draft"))
			_expect("options listed by name, compress protected because refine needs it",
				_w.option_keys.size() == (d.info["options"] as Array).size() and not _w.option_keys.has(EarthHeavenPerk.COMPRESS)
				and _w.list_text().contains(_w.card_name(EarthHeavenPerk.REFINE)))
		"pick_a", "pick_a2":
			_expect("excluding %s removes only that id" % _a, d.ban == _a and _gone_is([_a]) and (_w.option_keys[_a] as Button).button_pressed)
			_expect("report names the card and its effect", _w._report.text.contains(_w.effect_of(_a)) and _has("r_gone"))
		"again":
			_expect("second click cancels: default again", d.ban == &"" and d.result()["after"] == _default_after and _has("f_cancel"))
		"replace_b":
			_expect("another card replaces the draft (one at most)", d.ban == _b and _gone_is([_b]) and not (_w.option_keys[_a] as Button).button_pressed)
		"restore":
			_expect("restore default gives the identical set", d.ban == &"" and d.result()["after"] == _default_after and _w.restore_key.disabled)
		"pick_b":
			_expect("draft back on %s" % _b, d.ban == _b)
		"protected":
			_expect("compress refused (refine still needs it), draft kept",
				String(got.get("reason", "")) == P07EarthPoolPreview.R_PROTECTED and String(got.get("why", "")) == P07EarthPoolPreview.P_PREREQ
				and d.ban == _b and _w.flash.contains(_w.card_name(EarthHeavenPerk.REFINE)))
		"to_prereq":
			_expect("prereq sample: %s is still an option there, draft kept" % _b, _w.at == 1 and d.ban == _b and _gone_is([_b]))
		"refine":
			_expect("refine is an option once compress is taken", d.ban == EarthHeavenPerk.REFINE and _gone_is([EarthHeavenPerk.REFINE]))
		"to_all_quals":
			_expect("all-quals sample: refine is not drawable there, draft dropped (never moved to another card)",
				_w.at == 2 and d.ban == &"" and _has("f_dropped") and _has("r_qual_generic"))
		"old_id":
			_expect("unknown id refused, draft unchanged", String(got.get("reason", "")) == P07EarthPoolPreview.R_UNKNOWN and d.ban == &"" and _has("f_unknown"))
		"generic":
			_expect("generic card refused, draft unchanged", String(got.get("reason", "")) == P07EarthPoolPreview.R_NOT_EARTH_CARD and d.ban == &"")
		"close":
			_expect("closing destroys the draft", d.is_closed() and d.ban == &"" and d.lv == null and _w.is_closed())


## Markdown table: per sample, expected vs actual difference of every option, then the protected and
## not-drawable rows with their reasons (ids next to the real names)
static func table_md(samples: Array) -> String:
	var lines: Array[String] = ["# P07-1H 牌池预览 · 逐样例对照", "",
		"由 `tools/p07/earth_pool_preview.gd -- --table=<out.md>` 生成。期望 = 默认可抽减去这一张；实际 = 独立副本把这一张记成本局移除后重算的可抽（`LevelModule.eligible`）。"]
	for s in samples:
		var lv: LevelModule = s["lv"]
		var info := P07EarthPoolPreview.survey(lv)
		var normal: Array = info["normal"]
		lines.append("")
		lines.append("## %s · 奉 `%s` · 普通选牌可抽 %d 张（每次摆 %d 张）· 质变位 %d 张%s" % [s["key"], info["god"], normal.size(), int(info["choices"]),
			(info["qual"] as Array).size(), "" if lv.has_qual_pool() else "（改出通用牌）"])
		lines.append("")
		lines.append("| 可排除 | 名字 | 期望少掉 | 实际少掉 | 新增 | 每次摆出 | 质变位不变 | 一致 |")
		lines.append("|---|---|---|---|---|---|---|---|")
		for cid in info["options"]:
			var p := P07EarthPoolPreview.preview(lv, cid)
			var want := normal.filter(func(c): return c != cid)
			var same: bool = p["after"] == want and p["gone"] == [cid] and (p["added"] as Array).is_empty() and p["qual_after"] == p["qual_before"]
			lines.append("| `%s` | %s | `%s` | `%s` | %s | %d → %d | %s | %s |" % [cid, _name(lv, cid), cid, ", ".join(PackedStringArray(p["gone"])),
				"无" if (p["added"] as Array).is_empty() else str(p["added"]), int(p["shown_before"]), int(p["shown_after"]),
				"是" if p["qual_after"] == p["qual_before"] else "否", "是" if same else "**否**"])
		lines.append("")
		lines.append("| 不可排除 | 名字 | 状态 | 原因 | 还需要它的牌 |")
		lines.append("|---|---|---|---|---|")
		for row in info["rows"]:
			if String(row["state"]) == P07EarthPoolPreview.OPTION:
				continue
			lines.append("| `%s` | %s | %s | `%s` | %s |" % [row["id"], _name(lv, row["id"]), row["state"], row["reason"],
				", ".join(PackedStringArray(row["needed_by"])) if not (row["needed_by"] as Array).is_empty() else "-"])
		if String(info["note"]) != "":
			lines.append("")
			lines.append("整份样例：`%s`（保持默认）" % info["note"])
	return "\n".join(lines) + "\n"


static func _name(lv: LevelModule, cid: Variant) -> String:
	var def := lv.card_def(StringName(cid))
	return Names.of(def) if def != null else "?"
