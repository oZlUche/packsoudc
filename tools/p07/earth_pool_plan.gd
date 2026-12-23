## P07-1Q keep one earth card away before departing, practice only (no account, no real save, no pantheon):
##     godot --path . --script res://tools/p07/earth_pool_plan.gd                     <- open the window, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/earth_pool_plan.gd -- --replay [--lang=zh|en]
##                                                                                     <- auto replay through the window keys, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_plan.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                     <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/earth_pool_plan.gd -- --table=<out.md>
##                                                                                     <- the three same-seed groups batch by batch, the
##                                                                                        save / load check and the counter examples
## Sample: the real "default" start of tools/p07/earth_pool.gd (free mode, real card table and buff content,
## earth god, level 1, the opening qual slot owed). Built on top of it (constructed, said so in the table):
## [constant REROLLS] rerolls as the pantheon would give, levels set directly when no pick is owed, and the
## counter examples' table overlays / removed lists. Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Exit 0 = every step matched. The replay also checks that the sample, the global random stream, the
## card table, the files under user:// and the item uid counter are untouched (click sounds are muted).
extends CliTool

const P := preload("res://tools/p07/earth_pool.gd")
const L1 := preload("res://tools/p07/earth_pool_draw.gd")
const REROLLS := 2
## Shows in the default trip's first normal batch: the "hit" group keeps it away
const HIT := &"god_earth_thick"
## Needs Compress first: not drawable until Compress is taken, then kept away (the eligibility change)
const MISS := &"god_earth_refine"
## The draft after departing (only the next departure uses it)
const NEXT := &"god_earth_gem"
## An id that is not in the card table (an old save or a typo)
const OLD_ID := &"god_earth_retired"
## Pick policy: Compress when it is offered (it unlocks Refine), otherwise the first card
const PREFER: Array[StringName] = [&"god_earth_compress"]
const BATCHES := 8
## Batch (0-based) rerolled once in each group
const REROLL_AT := 2
## Batches played before the save / load check, and after it
const SAVE_AT := 3
const AFTER_SAVE := 3
const GROUPS: Array[String] = ["none", "hit", "miss"]
const STEPS: Array[String] = ["open", "choose_hit", "replace", "cancel", "protected", "choose_again", "depart", "batch_qual",
	"take_qual", "batch_hit", "reroll", "take", "draft_changed", "reload", "batch_after", "take_after", "batch_more", "pick_first",
	"take_more", "redepart", "restore", "close"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := ""
var _w: P07EarthPoolPlanWindow = null
var _opened := false
var _host: Control = null
var _src: RunState = null
var _snap := ""
var _files0 := {}
var _uid0 := 0
var _rules0 := ""
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _got: Variant = null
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


#region shared by the table and the tests
## The sample: a real earth start with [constant REROLLS] rerolls (null when no run starts)
static func make_sample() -> RunState:
	var one := P.make("default")
	if one != null:
		one.faith_rerolls = REROLLS
	return one


## Which card the policy takes from [param ids]
static func policy(ids: Array) -> int:
	for want in PREFER:
		var at := ids.find(String(want))
		if at < 0:
			at = ids.find(want)
		if at >= 0:
			return at
	return 0


## What the same state deals without any plan (the default original run): {dealt, draws, after (reroll), left}
static func control_of(src_run: RunState, reroll: bool) -> Dictionary:
	var c := P07EarthPoolPlan.copy_run(src_run)
	var cl := LevelModule.of(c)
	if cl.offer_ids.is_empty() and cl.pending() <= 0:
		P07EarthPoolPlan.level_up(cl)
	var dealt := P07EarthPoolPlan._strs(cl.offer())
	var out := {"dealt": dealt, "draws": cl.draws, "after": [], "left": cl.rerolls_left(), "removed": cl.removed.duplicate(), "removals": cl.removals_used}
	if reroll and cl.reroll():
		out["after"] = P07EarthPoolPlan._strs(cl.offer())
		out["draws"] = cl.draws
		out["left"] = cl.rerolls_left()
	c.dispose()
	return out


## Play [param n] batches of [param s]'s trip (reroll once at [param reroll_at], take by [method policy]).
## Returns one control row per batch ([method control_of] on the state just before it was dealt)
static func play(s: P07EarthPoolPlan, n: int, reroll_at: int = REROLL_AT) -> Array[Dictionary]:
	var controls: Array[Dictionary] = []
	for i in n:
		var lv := s.practice_level()
		if lv.offer_ids.is_empty() and lv.pending() <= 0:
			P07EarthPoolPlan.level_up(lv)
		controls.append(control_of(s.run, i == reroll_at))
		s.next_batch()
		if i == reroll_at:
			s.reroll_batch()
		s.choose_card(policy(lv.offer_ids))
	return controls


## A departed session for [param prefs] with [param n] batches played; the caller closes it
static func group(src: RunState, prefs: Dictionary, n: int = BATCHES) -> Array:
	var s := P07EarthPoolPlan.new(src, prefs)
	s.depart()
	var controls := play(s, n)
	return [s, controls]


static func prefs_of(key: String) -> Dictionary:
	match key:
		"hit":
			return {String(P07EarthPoolPlan.GOD): [String(HIT)]}
		"miss":
			return {String(P07EarthPoolPlan.GOD): [String(MISS)]}
	return {}


## Each batch against its control: [{same_dealt, same_draws, same_left, same_removed, plan_absent}]
static func compare(s: P07EarthPoolPlan, controls: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in mini(controls.size(), s.trip.batches.size()):
		var row: Dictionary = s.trip.batches[i]
		var c: Dictionary = controls[i]
		var rr: Array = row["rerolls"]
		var now: Array = rr[-1]["after"] if not rr.is_empty() else row["dealt"]
		var left := int(rr[-1]["left"][1]) if not rr.is_empty() else int(row["rerolls_left"])
		var draws := int(rr[-1]["draws"][1]) if not rr.is_empty() else int(row["draws"][1])
		var c_now: Array = c["after"] if not (c["after"] as Array).is_empty() else c["dealt"]
		var ban := String(s.trip.ban)
		out.append({"same_dealt": row["dealt"] == c["dealt"] and now == c_now, "same_draws": draws == int(c["draws"]), "same_left": left == int(c["left"]),
			"plan_absent": ban == "" or row["state"] != P07EarthPoolPlan.V_APPLIED or (not (row["dealt"] as Array).has(ban) and not now.has(ban))})
	return out
#endregion


#region window replay
func _open() -> bool:
	_files0 = L1.user_files()
	_src = make_sample()
	if _src == null:
		push_error("sample run could not start")
		finish(1)
		return false
	if _table != "":
		var ok := store_text(_table, table_md(_src))
		print("WROTE " if ok else "FAILED ", _table)
		_src.dispose()
		finish(0 if ok else 1)
		return false
	_snap = _sample_sig()
	_rules0 = _rules_sig()
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07EarthPoolPlanWindow.open(_host, _src)
	if not _replay:
		_w.tree_exited.connect(func():
			_src.dispose()
			finish(0))
	else:
		var lv := LevelModule.of(_src)
		print("SAMPLE default · seed %d · god %s · level %d · draws %d · rerolls %d · pick %s" % [_src.run_seed, lv.god(), lv.level(), lv.draws,
			lv.rerolls_left(), lv.current_pick()])
	return true


func _sample_sig() -> String:
	return JSON.stringify([LevelModule.of(_src).to_dict(), _src.rng.to_dict(), _src.run_seed, _src.selected_faith, _src.faith_rerolls])


func _rules_sig() -> String:
	var r := LevelModule.of(_src).rules()
	return JSON.stringify([r.cards, r.choices])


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
		var path := "%s/p07_1q_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("sample untouched (level state, random stream, seed, faith, rerolls)", _sample_sig() == _snap)
	_expect("card table untouched", _rules_sig() == _rules0)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), L1.user_files() == _files0)
	_mute(false)
	_src.dispose()
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _has(key: String) -> bool:
	var parts := P07EarthPoolPlanWindow.tx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return (_w.list_text() + "\n" + _w.report_text()).contains(best)


func _lv() -> LevelModule:
	return _w.plan.practice_level()


func _last() -> Dictionary:
	return _w.plan.trip.batches[-1] if _w.plan.trip != null and not _w.plan.trip.batches.is_empty() else {}


func _do(step: String) -> void:
	var s := _w.plan
	match step:
		"choose_hit", "choose_again":
			(_w.option_keys[HIT] as Button).pressed.emit()
		"replace":
			(_w.option_keys[NEXT] as Button).pressed.emit()
		"cancel":
			(_w.option_keys[NEXT] as Button).pressed.emit()
		"protected":
			_got = _w.choose(&"god_earth_compress")
		"depart":
			_w.depart_key.pressed.emit()
		"batch_qual", "batch_hit", "batch_after", "batch_more":
			if step == "batch_hit" or step == "batch_after":
				var lv := _lv()
				if lv.offer_ids.is_empty() and lv.pending() <= 0:
					P07EarthPoolPlan.level_up(lv)
				_st["control"] = control_of(s.run, step == "batch_hit")
			_w.next_key.pressed.emit()
		"take_qual", "take", "take_after", "take_more":
			_w.card_keys[policy(_lv().offer_ids)].pressed.emit()
		"reroll":
			_st["left0"] = _lv().rerolls_left()
			_w.reroll_key.pressed.emit()
		"draft_changed":
			(_w.option_keys[NEXT] as Button).pressed.emit()
		"reload":
			_st["twin"] = _continue_without_reload()
			_st["trip0"] = JSON.stringify(s.trip.to_dict())
			_w.reload_key.pressed.emit()
		"pick_first":
			_st["sig"] = JSON.stringify(_lv().to_dict())
			_got = _w.next_batch()
		"redepart":
			_w.depart_key.pressed.emit()
		"restore":
			_w.restore_key.pressed.emit()
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	_check(step)


## The batch the trip would deal next with no save / load in between (a copy of the run and the trip as they are)
func _continue_without_reload() -> Dictionary:
	var twin := P07EarthPoolPlan.new(_src)
	twin.run = P07EarthPoolPlan.copy_run(_w.plan.run)
	twin.trip = P07EarthPoolPlan.Trip.restore(_w.plan.trip.to_dict(), LevelModule.of(_src).rules())
	twin.next_batch()
	var row: Dictionary = twin.trip.batches[-1]
	var out := {"dealt": row["dealt"], "state": row["state"], "reason": row["reason"], "draws": row["draws"]}
	twin.close()
	return out


func _check(step: String) -> void:
	var s := _w.plan
	var row := _last()
	match step:
		"open":
			_expect("departure page: earth normal options, Compress protected (Refine needs it), default / draft / not departed, nothing drawn",
				_w.option_keys.has(HIT) and not _w.option_keys.has(&"god_earth_compress") and _has("h_prep") and _has("l_default")
				and _has("l_draft_none") and _has("l_no_trip") and _has("h_not_here") and LevelModule.of(_src).draws == 0 and s.run == null
				and LevelModule.of(_src).offer_ids.is_empty())
		"choose_hit":
			_expect("click %s: the draft keeps it away; still nothing drawn, no future cards shown" % HIT,
				s.draft() == HIT and (_w.option_keys[HIT] as Button).button_pressed and _has("l_draft") and LevelModule.of(_src).draws == 0 and _w.card_keys.is_empty())
		"replace":
			_expect("click %s: replaces the draft (one card at most)" % NEXT, s.draft() == NEXT and not (_w.option_keys[HIT] as Button).button_pressed)
		"cancel":
			_expect("click it again: cancelled, back to default", s.draft() == &"" and _has("f_cancel") and _w.restore_key.disabled)
		"protected":
			_expect("Compress refused: protected (Refine needs it first), draft unchanged",
				String((_got as Dictionary)["reason"]) == P07EarthPoolPlan.N_PROTECTED and s.draft() == &"" and _has("f_refused"))
		"choose_again":
			_expect("%s chosen again" % HIT, s.draft() == HIT)
		"depart":
			_expect("depart: a copy of the sample, the trip copied from the draft (%s), the sample untouched" % HIT,
				s.run != null and s.trip.ban == HIT and _has("l_trip") and _has("f_departed") and _sample_sig() == _snap and _w.card_keys.is_empty())
		"batch_qual":
			_expect("first batch is the opening qual slot: it keeps its own rules", row["state"] == P07EarthPoolPlan.V_KIND and row["reason"] == P07EarthPoolPlan.K_QUAL
				and _w.card_keys.size() == (row["dealt"] as Array).size() and _has("v_kind"))
		"take_qual":
			_expect("took a card: the module took it (real pick)", String(row["picked"]) != "" and _lv().count_of(StringName(String(row["picked"]))) == 1)
		"batch_hit":
			var c: Dictionary = _st["control"]
			_expect("normal batch: %s kept away; the default original run shows it in the same state" % HIT,
				row["state"] == P07EarthPoolPlan.V_APPLIED and not (row["dealt"] as Array).has(String(HIT)) and (c["dealt"] as Array).has(String(HIT))
				and not (row["legal"] as Array).is_empty() and (row["legal"] as Array).has(String(HIT)) and _has("v_applied"))
			_expect("same draw counter as the default (one draw, no redraw)", int(row["draws"][1]) == int(row["draws"][0]) + 1)
		"reroll":
			var rr: Array = row["rerolls"]
			var c: Dictionary = _st["control"]
			_expect("reroll: %d → %d left, still without %s, draw counter as the default reroll" % [int(_st["left0"]), int(_st["left0"]) - 1, HIT],
				rr.size() == 1 and int(rr[0]["left"][0]) == int(_st["left0"]) and int(rr[0]["left"][1]) == int(_st["left0"]) - 1
				and not (rr[0]["after"] as Array).has(String(HIT)) and int(rr[0]["draws"][1]) == int(c["draws"]) and int(rr[0]["left"][1]) == int(c["left"])
				and _has("b_reroll"))
		"take":
			_expect("took a card; the run's own removed list has no trace of the plan", String(row["picked"]) != "" and _lv().removed.is_empty() and _lv().removals_used == 0)
		"draft_changed":
			_expect("draft changed to %s during the trip: the trip still keeps %s away, the page says so" % [NEXT, HIT],
				s.draft() == NEXT and s.trip.ban == HIT and _has("l_differs"))
		"reload":
			_expect("save and load: the trip as it was (%s, every batch), the draft not re-read" % HIT,
				s.trip.ban == HIT and JSON.stringify(s.trip.to_dict()) == String(_st["trip0"]) and s.draft() == NEXT and _has("f_reloaded"))
		"batch_after":
			var twin: Dictionary = _st["twin"]
			_expect("next batch after loading: the same cards, verdict and draw counter as going on without the save / load",
				row["dealt"] == twin["dealt"] and row["state"] == twin["state"] and row["reason"] == twin["reason"]
				and row["draws"] == twin["draws"] and row["state"] != P07EarthPoolPlan.V_DEALT)
		"take_after", "take_more":
			_expect("took a card", String(row["picked"]) != "")
		"batch_more":
			_expect("another batch dealt and listed", (row["dealt"] as Array).size() > 0 and _w.card_keys.size() == (row["dealt"] as Array).size())
		"pick_first":
			_expect("next batch while one is on display: refused, nothing drawn", String((_got as Dictionary)["reason"]) == P07EarthPoolPlan.X_PICK_FIRST
				and JSON.stringify(_lv().to_dict()) == String(_st["sig"]) and _has("f_pick_first"))
		"redepart":
			_expect("depart again: a new trip from the sample with the draft now (%s), the old trip gone" % NEXT,
				s.trip.ban == NEXT and s.trip.batches.is_empty() and _lv().draws == 0 and _w.card_keys.is_empty())
		"restore":
			_expect("restore default: the draft keeps nothing away; the trip on its way keeps %s" % NEXT, s.draft() == &"" and s.trip.ban == NEXT and _has("f_restored"))
		"close":
			_expect("closing drops the draft, the trip and its copy", _w.is_closed() and s.is_closed() and s.run == null and s.trip == null)
#endregion


#region table
## Markdown: the three same-seed groups batch by batch, save / load, counter examples
static func table_md(src: RunState) -> String:
	var lv := LevelModule.of(src)
	var r := lv.rules()
	var lines: Array[String] = ["# P07-1Q 出征前暂避一张大地牌 · 整趟演练记录", "",
		"由 `tools/p07/earth_pool_plan.gd -- --table=<out.md>` 生成。", "",
		"**真实部分**：`tools/p07/earth_pool.gd` 的 default 开局（自由模式、真实牌表与 buff 内容，种子 %d，奉 `%s`，第 %d 级，欠开局质变位）；发牌、重选、拿牌都走真实 `LevelModule`（资格、权重、保底、抽牌计数）；存读走 `RunSave.to_text` / `RunSave.from_text`。" % [
			src.run_seed, lv.god(), lv.level()],
		"**构造部分**：重选次数设为 %d（相当于万神院给的）；不欠选牌时直接把经验设到下一级；拿牌按固定规则（有 `god_earth_compress` 就拿它，否则拿第一张）；第 %d 批重选一次；反例里的牌表覆盖、本局移除列表和改信写在各节标题里。每批的「默认原局」是同一状态的另一份副本、不带暂避直接发牌（同一抽牌计数）。" % [REROLLS, REROLL_AT + 1],
		"牌表现有大地普通牌 %d 张可暂避、%d 张受保护；每次摆 %d 张。下面的张数都是运行时读出来的。" % [P07EarthPoolPlan.options(r).size(),
			P07EarthPoolPlan.prep_rows(r).size() - P07EarthPoolPlan.options(r).size(), r.choices]]
	for key in GROUPS:
		var g := group(src, prefs_of(key), BATCHES)
		var s: P07EarthPoolPlan = g[0]
		lines.append("")
		lines.append("## 组 %s：%s" % [key, {"none": "无配置", "hit": "配置命中（暂避 `%s`）" % HIT, "miss": "配置未命中（暂避 `%s`，要先拿 `god_earth_compress`）" % MISS}[key]])
		lines.append("")
		lines.append_array(_batch_table(s, g[1]))
		s.close()
	lines.append("")
	lines.append("## 存读演练快照：当趟不变，下趟才更新（组 hit）")
	lines.append("")
	lines.append_array(_save_load(src))
	lines.append("")
	lines.append("## 反例")
	lines.append_array(_counters(src))
	return "\n".join(lines) + "\n"


static func _batch_table(s: P07EarthPoolPlan, controls: Array[Dictionary]) -> Array[String]:
	var lines: Array[String] = ["| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var cmp := compare(s, controls)
	var prev_by := {}
	var legal_lines: Array[String] = []
	for i in mini(s.trip.batches.size(), controls.size()):
		var row: Dictionary = s.trip.batches[i]
		var c: Dictionary = controls[i]
		var rr: Array = row["rerolls"]
		var rtxt := "—"
		if not rr.is_empty():
			rtxt = "`%s` → `%s` · %d → %d" % [", ".join(PackedStringArray(rr[0]["before"])), ", ".join(PackedStringArray(rr[0]["after"])), int(rr[0]["left"][0]), int(rr[0]["left"][1])]
		var draws: Array = rr[-1]["draws"] if not rr.is_empty() else row["draws"]
		var c_txt := ", ".join(PackedStringArray(c["dealt"])) + ("（→ %s）" % ", ".join(PackedStringArray(c["after"])) if not (c["after"] as Array).is_empty() else "")
		var same: Dictionary = cmp[i]
		lines.append("| %d | %d | %s | %s | %s | %d | %s | `%s` | %s | `%s` | %d → %d | `%s` | %s | %s |" % [int(row["n"]), int(row["level"]), row["kind"], row["state"],
			("`%s`" % row["reason"]) if String(row["reason"]) != "" else "—", (row["legal"] as Array).size(), ("`%s`" % ", ".join(PackedStringArray(row["excluded"]))) if not (row["excluded"] as Array).is_empty() else "—",
			", ".join(PackedStringArray(row["dealt"])), rtxt, row["picked"], int(draws[0]) if rr.is_empty() else int(row["draws"][0]), int(draws[1]), c_txt,
			"是" if same["same_draws"] and same["same_left"] else "**否**",
			"是" if same["same_dealt"] else ("否（暂避生效，`%s` 不在）" % s.trip.ban if same["plan_absent"] and row["state"] == P07EarthPoolPlan.V_APPLIED else "**否**")])
		var legal: Array = row["legal"]
		var kind := String(row["kind"])
		var prev: Array = prev_by.get(kind, [])
		if not prev_by.has(kind) or legal != prev:
			var add := legal.filter(func(x): return not prev.has(x))
			var gone := prev.filter(func(x): return not legal.has(x))
			var change: Array[String] = []
			if not add.is_empty():
				change.append("多了 `%s`" % ", ".join(PackedStringArray(add)))
			if not gone.is_empty():
				change.append("少了 `%s`" % ", ".join(PackedStringArray(gone)))
			legal_lines.append("- 第 %d 批（%s）合法 %d 张：%s" % [int(row["n"]), kind, legal.size(),
				("`%s`" % ", ".join(PackedStringArray(legal))) if not prev_by.has(kind) else "比上一个同类批次" + "，".join(change)])
		prev_by[kind] = legal
	lines.append("")
	lines.append("合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：")
	lines.append("")
	lines.append_array(legal_lines)
	lines.append("")
	var lv := s.practice_level()
	lines.append("本趟结束：本局移除 `%s`、禁用次数 %d、重选已用 %d；暂避只记在本趟快照里（`%s`）。" % [str(lv.removed), lv.removals_used, lv.rerolls_used, s.trip.ban])
	return lines


static func _save_load(src: RunState) -> Array[String]:
	var lines: Array[String] = []
	var a := P07EarthPoolPlan.new(src, prefs_of("hit"))
	a.depart()
	play(a, SAVE_AT)
	var saved := a.save()
	var b := P07EarthPoolPlan.new(src, {String(P07EarthPoolPlan.GOD): [String(NEXT)]})
	var got := b.load_save(saved)
	var keep := b.trip.ban
	play(a, AFTER_SAVE, -1)
	play(b, AFTER_SAVE, -1)
	var same := true
	for i in a.trip.batches.size():
		same = same and a.trip.batches[i]["dealt"] == b.trip.batches[i]["dealt"] and a.trip.batches[i]["draws"] == b.trip.batches[i]["draws"]
	lines.append("- 出发时草稿 `%s`，玩到第 %d 批后存档；读档的那边草稿已经改成 `%s`。读回：%s，本趟暂避仍是 `%s`。" % [HIT, SAVE_AT, NEXT,
		"成功" if String(got["reason"]) == "" else "失败", keep])
	lines.append("- 之后各玩 %d 批：读档的那趟和没存读的那趟每批发牌、抽牌计数%s。" % [AFTER_SAVE, "完全一致" if same else "**不一致**"])
	b.depart()
	lines.append("- 读档那边重新出发：新的一趟暂避 `%s`（下趟才更新）。" % b.trip.ban)
	a.close()
	b.close()
	return lines


## One counter example: a fresh trip on [param shaped] (the same overlay on the control), [param n] batches
static func _counter(title: String, shaped: RunState, prefs: Dictionary, n: int, trip_dict: Variant = null) -> Array[String]:
	var s := P07EarthPoolPlan.new(shaped, prefs)
	s.depart()
	if trip_dict != null:
		var d := s.save()
		d["trip"] = JSON.stringify(trip_dict)
		s.load_save(d)
	var controls := play(s, n, -1)
	var lines: Array[String] = ["", "### " + title, ""]
	if not s.trip.notes.is_empty():
		lines.append("读回或出发时的提示：`%s`；本趟暂避 `%s`。" % [str(s.trip.notes), s.trip.ban])
		lines.append("")
	lines.append_array(_batch_table(s, controls))
	s.close()
	return lines


static func _counters(src: RunState) -> Array[String]:
	var lines: Array[String] = []
	var r := LevelModule.of(src).rules()
	var keep_cards: Dictionary = r.cards.duplicate(true)
	var keep_choices := r.choices
	# 1 definition changed: the saved trip names a card the table no longer has
	lines.append_array(_counter("变更定义（构造：存档里的暂避是牌表里没有的 `%s`）" % OLD_ID, src, {}, 3,
		{"v": 1, "god": "earth", "ban": String(OLD_ID), "notes": [], "left": false, "batches": []}))
	var s0 := P07EarthPoolPlan.sanitize(P07EarthPoolPlan.GOD, [String(OLD_ID), String(HIT), String(HIT), String(NEXT), "god_earth_rock", "card_vitality", "god_earth_compress"], r)
	lines.append("")
	lines.append("偏好输入回退（构造）：`%s` → 保留 `%s`，提示 `%s`。" % [str([OLD_ID, HIT, HIT, NEXT, "god_earth_rock", "card_vitality", "god_earth_compress"]), str(s0["ban"]), str(s0["notes"])])
	# 2 prerequisite: an old trip names Compress while Refine still needs it
	lines.append_array(_counter("前置（构造：旧存档的暂避是 `god_earth_compress`，`god_earth_refine` 还要先拿到它）", src, {}, 4,
		{"v": 1, "god": "earth", "ban": "god_earth_compress", "notes": [], "left": false, "batches": []}))
	# 3 short pool: one normal pick shows as many cards as the pool holds
	var short := P07EarthPoolPlan.copy_run(src)
	P07EarthPoolPlan.level_up(LevelModule.of(short))
	LevelModule.of(short).qual_done = 1
	r.choices = (P07EarthPoolPreview.pools_of(LevelModule.of(short))["normal"] as Array).size()
	lines.append_array(_counter("短池（构造：牌表覆盖每次摆 %d 张，正好等于合法张数；开局质变位记为已选）" % r.choices, short, prefs_of("hit"), 1))
	r.choices = keep_choices
	short.dispose()
	# 4 last earth card: every other earth normal card already removed in this run
	var last := P07EarthPoolPlan.copy_run(src)
	var ll := LevelModule.of(last)
	ll.qual_done = 1
	P07EarthPoolPlan.level_up(ll)
	for cid in P07EarthPoolPreview.pools_of(ll)["normal"]:
		if r.god_of(cid) == EarthPool.GOD and cid != HIT:
			ll.removed.append(String(cid))
	lines.append_array(_counter("最后一张（构造：本局移除列表里放进其余大地普通牌，只剩 `%s`；开局质变位记为已选）" % HIT, last, prefs_of("hit"), 2))
	last.dispose()
	# 5 guaranteed: a taken card guarantees the kept-away card in every normal pick
	(r.cards[String(HIT)] as Dictionary)["guaranteed_by"] = "god_earth_camp"
	var guard := P07EarthPoolPlan.copy_run(src)
	LevelModule.of(guard).qual_done = 1
	LevelModule.of(guard).taken["god_earth_camp"] = 1
	P07EarthPoolPlan.level_up(LevelModule.of(guard))
	lines.append_array(_counter("保底（构造：牌表覆盖 `%s` 由 `god_earth_camp` 保底，且已拿 `god_earth_camp`）" % HIT, guard, prefs_of("hit"), 2))
	r.cards = keep_cards.duplicate(true)
	guard.dispose()
	# 6 faith change: the trip converts to another god after two batches; repicks keep their count and order
	lines.append_array(_convert_case(src))
	# 7 earth repick owed: protected kind
	var rep := P07EarthPoolPlan.copy_run(src)
	LevelModule.of(rep).qual_done = 1
	LevelModule.of(rep).god_state[LevelModule.REPICK_BASE] = 1
	lines.append_array(_counter("改信补选（构造：奉大地时还欠一次基础牌重选）", rep, prefs_of("hit"), 2))
	rep.dispose()
	r.cards = keep_cards
	r.choices = keep_choices
	return lines


static func _convert_case(src: RunState) -> Array[String]:
	var s := P07EarthPoolPlan.new(src, prefs_of("hit"))
	s.depart()
	var controls := play(s, 3, -1)
	var c := P07EarthPoolPlan.copy_run(s.run)
	var cs := P07EarthPoolPlan.new(c)
	cs.run = P07EarthPoolPlan.copy_run(c)
	cs.trip = P07EarthPoolPlan.Trip.new()
	s.convert_to(&"brute")
	cs.convert_to(&"brute")
	var lv := s.practice_level()
	var before := [lv.repicks_left(), lv.god_state.duplicate()]
	var kinds: Array[String] = []
	for i in 4:
		var cl := cs.practice_level()
		if cl.offer_ids.is_empty() and cl.pending() <= 0:
			P07EarthPoolPlan.level_up(cl)
		var b := cs.next_batch()
		s.next_batch()
		controls.append({"dealt": P07EarthPoolPlan._strs(b["ids"]), "draws": cl.draws, "after": [], "left": cl.rerolls_left()})
		kinds.append("%s/%s" % [s.trip.batches[-1]["kind"], s.trip.batches[-1]["state"]])
		var at := policy(lv.offer_ids)
		s.choose_card(at)
		cs.choose_card(at)
	var lines: Array[String] = ["", "### 改信（构造：第 3 批之后像神坛一样改奉 `brute`，同一状态的默认原局也一样改）", ""]
	lines.append_array(_batch_table(s, controls))
	lines.append("")
	lines.append("改信时欠的重选 `%s`（质变先、基础牌后）；改信后这一局的神是 `%s`。之后 4 批的类型 / 判定：`%s`；本趟快照标记离开大地：%s。" % [str(before),
		lv.god(), ", ".join(PackedStringArray(kinds)), s.trip.left])
	cs.close()
	c.dispose()
	s.close()
	return lines
#endregion
