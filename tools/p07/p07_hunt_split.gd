## P07-L2-01 hunt split practice (nothing is saved, the real foe is never written):
##     godot --path . --script res://tools/p07/p07_hunt_split.gd                    <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_hunt_split.gd -- --replay [--lang=zh|en]
##                                                                                  <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_hunt_split.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                  <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_hunt_split.gd -- --table
##                                                                                  <- the comparison tables (markdown) on stdout
## Foes: [P07HuntSplitPractice] (two borrowed comparisons booked from written hits, six practice foes fought for real with
## the real hunt rule, items and battle rules, fixed seed). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 =
## every step matched. Replay also checks the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are untouched, and prints each fight's stages.
extends CliTool

const STEPS: Array[String] = ["start", "a1_fight", "a1_swap", "a1_tempo", "a1_bare", "bare_swap", "armored", "regen_tempo",
	"close", "short", "tempo_only", "dummy", "hand_pick", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07HuntSplitWindow = null
var _gone := false
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
var _par := {}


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


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = opts.has("table")
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	_par = P07HuntSplit.params()
	if _table:
		print(table())
		finish(0)
		return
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


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07HuntSplitWindow.open(_host)
	_w.tree_exited.connect(func(): _gone = true)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if _table:
		return true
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
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_l201_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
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


## The window's text holds this template's longest fixed piece
func _has(key: String) -> bool:
	var best := ""
	for piece in P07HuntSplitWindow.tx(key).split("%"):
		var bit := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if bit.length() > best.length():
			best = bit
	return (_w.list_text() + "\n" + _w.report_text()).contains(best)


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _fight() -> Dictionary:
	_w.fight_key.pressed.emit()
	for side in ["single", "split"]:
		var r: Dictionary = _w.result.get(side, {})
		print("   %s %s: %s" % [side, str(r.get("plan", {})), " | ".join(PackedStringArray(_w.stage_lines(r)))])
	return _w.result


#region expected numbers (the real definitions)
func _cut(base_fp: int, percent: int) -> int:
	return StatMath.mul(base_fp, StatMath.from_percent(percent))


func _regen_loss(regen_fp: int, percent: int) -> int:
	return StatMath.from_float(maxi(1, ceili(StatMath.to_float(StatMath.mul(regen_fp, StatMath.from_percent(percent))))))


func _stacks(axis: StringName, percent: int) -> int:
	var step := float(StatAxes.info(axis).get("step", 1.0))
	return maxi(1, roundi(float(percent) / step))


## The after-fight line the window should show for these parts
func _sum(parts: Array) -> String:
	var bits: Array = []
	for p in parts:
		var m := StringName(p[0])
		var key := "c_" + String(m)
		var shown: Variant = P07HuntSplitWindow.num(int(p[1])) if m in [P07HuntSplit.ARMOR, P07HuntSplit.REGEN] else str(int(p[1]))
		bits.append(P07HuntSplitWindow.tx(key).replace("%d", "%s") % shown)
	var joined := ("，" if UiText.lang == "zh" else ", ").join(PackedStringArray(bits))
	return P07HuntSplitWindow.tx("sum_line") % joined


func _stage_of(r: Dictionary, stage: int) -> Dictionary:
	for s in r.get("stages", []):
		if int((s as Dictionary)["stage"]) == stage:
			return s
	return {}
#endregion


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	var w1 := int(_par["weaken1"])
	var w2 := int(_par["weaken2"])
	var ten := StatMath.from_float(10.0)
	var hundred := StatMath.from_float(100.0)
	match step:
		"start":
			_expect("opens at the borrowed foe, marked as practice; recommendation armor, split armor then recovery",
				_w.title == P07HuntSplitWindow.tx("title") and _w.scene == P07HuntSplitPractice.SCENE_A1 and _w.single == &""
				and _w.first == P07HuntSplit.ARMOR and _w.then == P07HuntSplit.REGEN and _w._badge.text == P07HuntSplitWindow.tx("badge") and _has("e_none") and _has("f_borrowed"))
			_expect("three targets to choose from; Exposed is not one of them", _w.first_keys.size() == 3 and not _w.first_keys.has(P07HuntSplit.EXPOSED)
				and _w.single_keys.size() == 4 and _has("r_gone"))
		"a1_fight":
			var r := _fight()
			var one: Dictionary = r["single"]
			var two: Dictionary = r["split"]
			_expect("original: armor %s → %s → %s at points %d and %d" % [P07HuntSplitWindow.num(hundred), P07HuntSplitWindow.num(hundred - _cut(hundred, w1)),
				P07HuntSplitWindow.num(hundred - _cut(hundred, w2)), int(_par["stage1"]), int(_par["stage2"])],
				_stage_of(one, 1)["to"] == hundred - _cut(hundred, w1) and _stage_of(one, 2)["to"] == hundred - _cut(hundred, w2)
				and _stage_of(one, 2)["kind"] == P07HuntSplit.D_ORIGINAL and int(_stage_of(one, 2)["pt"]) == int(_par["stage2"]))
			_expect("split: armor once, then recovery's first stage instead", _stage_of(two, 1)["to"] == hundred - _cut(hundred, w1)
				and _stage_of(two, 2)["kind"] == P07HuntSplit.D_REPLACE and _stage_of(two, 2)["target"] == String(P07HuntSplit.REGEN)
				and _stage_of(two, 2)["to"] == ten - _regen_loss(ten, w1))
			var a := _sum([[P07HuntSplit.ARMOR, _cut(hundred, w2)]])
			var b := _sum([[P07HuntSplit.ARMOR, _cut(hundred, w1)], [P07HuntSplit.REGEN, _regen_loss(ten, w1)]])
			print("   %s / %s" % [a, b])
			_expect("after the fight, each apart: %s against %s" % [a, b], _says(a) and _says(b))
			_expect("the hint after the first stage, and the split's finding", _says(P07HuntSplitWindow.tx("c_next") % [P07HuntSplitWindow.tx("m_armor"), P07HuntSplitWindow.tx("m_regen")])
				and _says(P07HuntSplitWindow.tx("v_found") % [int(_par["stage2"]), P07HuntSplitWindow.tx("t_regen")]) and bool(two["discovered"]))
		"a1_swap":
			_w.swap_key.pressed.emit()
			var r := _fight()
			var two: Dictionary = r["split"]
			_expect("swapped: recovery first, then armor's first stage on full armor", _w.first == P07HuntSplit.REGEN and _w.then == P07HuntSplit.ARMOR
				and _stage_of(two, 1)["target"] == String(P07HuntSplit.REGEN) and _stage_of(two, 2)["target"] == String(P07HuntSplit.ARMOR)
				and _stage_of(two, 2)["to"] == hundred - _cut(hundred, w1) and bool(two["discovered"]))
		"a1_tempo":
			_press(_w.then_keys, P07HuntSplit.TEMPO)
			var r := _fight()
			var two: Dictionary = r["split"]
			_expect("recovery then attack tempo: Slow ×%d at the second stage, no weapon or shield named" % _stacks(StatAxes.ATTACK_SPEED, w1),
				_w.first == P07HuntSplit.REGEN and _stage_of(two, 2)["target"] == String(P07HuntSplit.TEMPO) and _stage_of(two, 2)["to"] == _stacks(StatAxes.ATTACK_SPEED, w1)
				and _says(_sum([[P07HuntSplit.REGEN, _regen_loss(ten, w1)], [P07HuntSplit.TEMPO, _stacks(StatAxes.ATTACK_SPEED, w1)]])))
		"a1_bare":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_A1_BARE)
			var r := _fight()
			_expect("no armor left: both of the original's stages take nothing", _says(P07HuntSplitWindow.tx("sum_line") % P07HuntSplitWindow.tx("sum_none"))
				and _stage_of(r["single"], 2)["to"] == 0 and _has("st_armor_empty"))
			_expect("the split's second stage really takes recovery: found", bool(r["split"]["discovered"]) and _says(_sum([[P07HuntSplit.REGEN, _regen_loss(ten, w1)]])))
		"bare_swap":
			_w.swap_key.pressed.emit()
			var r := _fight()
			_expect("recovery then armor on no armor: switched, nothing to take, not a discovery",
				_stage_of(r["split"], 2)["kind"] == P07HuntSplit.D_REPLACE and not bool(r["split"]["discovered"])
				and _says(P07HuntSplitWindow.tx("v_empty") % P07HuntSplitWindow.tx("t_armor")))
		"armored":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_ARMORED)
			var r := _fight()
			var one: Dictionary = r["single"]
			_expect("real fight: hits absorbed by armor count no point; the first stage finds the armor already gone",
				(one["hits"] as Array).any(func(h) -> bool: return h["why"] == P07HuntSplit.H_ZERO) and int(_stage_of(one, 1)["from"]) == 0 and _has("w_zero"))
			_expect("real fight: the split's second stage goes to recovery: found", bool(r["split"]["discovered"]) and _stage_of(r["split"], 2)["target"] == String(P07HuntSplit.REGEN))
		"regen_tempo":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_REGEN)
			var r := _fight()
			var one: Dictionary = r["single"]
			var after1 := ten - _regen_loss(ten, w1)
			_expect("original: recovery twice (%s → %s)" % [P07HuntSplitWindow.num(ten), P07HuntSplitWindow.num(after1 - _regen_loss(after1, w2 - w1))],
				_stage_of(one, 2)["to"] == after1 - _regen_loss(after1, w2 - w1))
			_expect("split: recovery once, then Slow", _stage_of(r["split"], 2)["target"] == String(P07HuntSplit.TEMPO) and bool(r["split"]["discovered"]))
		"close":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_CLOSE)
			var r := _fight()
			_expect("where the second stage goes changes how this fight ends (original %s at %s s, split %s at %s s)" % [r["single"]["winner"],
				P07HuntSplitWindow.secs(r["single"]["end"]), r["split"]["winner"], P07HuntSplitWindow.secs(r["split"]["end"])],
				r["single"]["winner"] != r["split"]["winner"] or r["single"]["end"] != r["split"]["end"])
		"short":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_SHORT)
			var r := _fight()
			_expect("the fight ends before the second stage: the same fight both ways", (r["single"]["stages"] as Array).size() == 1
				and r["single"]["sig"] == r["split"]["sig"] and _has("v_short"))
		"tempo_only":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_TEMPO)
			_expect("one target: no split keys, says so, the original still there", _w.first_keys.is_empty() and _w.swap_key == null
				and _has("n_one") and _has("n_look") and _w.single_keys.has(P07HuntSplit.TEMPO))
			var r := _fight()
			_expect("one target: the original fought, the split not set up", not bool(r["split"]["plan"]["split"]) and (r["single"]["stages"] as Array).size() >= 1
				and _says(P07HuntSplitWindow.tx("n_one")))
		"dummy":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_DUMMY)
			_expect("nothing to take apart: Exposed as the fallback only", _w.single_keys.size() == 1 and _has("n_exposed") and _w.first_keys.is_empty())
			var r := _fight()
			_expect("the original on Exposed: Vulnerable stacks", _stage_of(r["single"], 1)["target"] == String(P07HuntSplit.EXPOSED))
		"hand_pick":
			_press(_w.scene_keys, P07HuntSplitPractice.SCENE_ARMORED)
			_press(_w.single_keys, P07HuntSplit.REGEN)
			var r := _fight()
			_expect("the original with recovery picked by hand", _w.single == P07HuntSplit.REGEN and r["single"]["plan"]["primary"] == String(P07HuntSplit.REGEN)
				and _stage_of(r["single"], 1)["target"] == String(P07HuntSplit.REGEN))
		"restart":
			_w.restart_key.pressed.emit()
			_expect("start over: nothing fought, choices back to the first ones", _w.result.is_empty() and _w.single == &"" and _w.first == P07HuntSplit.ARMOR
				and _w.then == P07HuntSplit.REGEN and _has("e_none"))
		"close_window":
			_w.back_key.pressed.emit()
			_expect("back closes the practice", _w.is_closed() and (_gone or _w.is_queued_for_deletion()))


#region tables
func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


func _stages_text(stages: Array) -> String:
	var parts: PackedStringArray = []
	for raw in stages:
		var s := raw as Dictionary
		var from := int(s.get("from", s.get("before", 0)))
		var to := int(s.get("to", s.get("after", 0)))
		parts.append("%ss 第%d点 %s %s %s→%s%s" % [P07HuntSplitWindow.secs(int(s["t"])), int(s["pt"]), String(s["kind"]), String(s["target"]),
			_v(String(s["target"]), from), _v(String(s["target"]), to), (" (" + String(s["why"]) + ")") if String(s["why"]) != "" else ""])
	return "<br>".join(parts) if not parts.is_empty() else "—"


func _v(target: String, v: int) -> String:
	return P07HuntSplitWindow.num(v) if StringName(target) in [P07HuntSplit.ARMOR, P07HuntSplit.REGEN] else str(v)


func _cuts_text(cuts: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in cuts:
		parts.append("%s %s→%s" % [k, _v(String(k), int(cuts[k][0])), _v(String(k), int(cuts[k][1]))])
	return ", ".join(parts) if not parts.is_empty() else "—"


## The comparison tables: the borrowed A1 by the judgement, the real fights, the A2 edges
func table() -> String:
	var out: PackedStringArray = []
	var par := _par
	out.append("## 数字（真实狩猎恩赐第 0 部分）")
	out.append("")
	out.append("间隔 %s 秒 · 第一档 %d 点 · 第二档 %d 点 · 削弱 %d%% / %d%% · 暴露 %d%% / %d%%" % [str(par["gap"]), par["stage1"], par["stage2"], par["weaken1"], par["weaken2"], par["exposed1"], par["exposed2"]])
	out.append("")
	out.append("## 借物对照（构造命中，P07HuntSplit.judge）")
	out.append("")
	out.append(_row(["对手", "打法", "档位（时间 点数 决定 目标 前→后）", "战后各项", "发现"]))
	out.append(_row(["---", "---", "---", "---", "---"]))
	for scene in P07HuntSplitPractice.BORROWED:
		for c in [[P07HuntSplit.ARMOR, &""], [P07HuntSplit.ARMOR, P07HuntSplit.REGEN], [P07HuntSplit.REGEN, P07HuntSplit.ARMOR],
				[P07HuntSplit.REGEN, &""], [P07HuntSplit.REGEN, P07HuntSplit.TEMPO], [P07HuntSplit.TEMPO, P07HuntSplit.REGEN]]:
			var r := P07HuntSplitPractice.run(scene, c[0], c[1])
			out.append(_row([scene, "%s%s" % [c[0], (" → " + String(c[1])) if c[1] != &"" else "（专拆）"], _stages_text(r["stages"]), _cuts_text(r["cuts"]), r["discovered"]]))
	out.append("")
	out.append("## 真实对战（演练对手，种子 %d，%d 秒）" % [P07HuntSplitPractice.SEED, int(P07HuntSplitPractice.SECONDS)])
	out.append("")
	out.append(_row(["对手", "打法", "有效点 / 不算", "档位", "战后各项", "结局", "发现"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---"]))
	for scene in P07HuntSplitPractice.SCENES:
		var ts := P07HuntSplit.targets(P07HuntSplitPractice.foe_facts(scene))
		var plans: Array = [[&"", &""]]
		for a in ts:
			plans.append([a, &""])
			for b in ts:
				if b != a:
					plans.append([a, b])
		for c in plans:
			var r := P07HuntSplitPractice.run(scene, c[0], c[1])
			var counted := (r["hits"] as Array).filter(func(h) -> bool: return h["why"] == P07HuntSplit.H_POINT).size()
			var whys := {}
			for h in r["hits"]:
				if h["why"] != P07HuntSplit.H_POINT and h["why"] != P07HuntSplit.H_NOT_MINE:
					whys[h["why"]] = int(whys.get(h["why"], 0)) + 1
			var plan_text := "推荐（%s）" % r["plan"]["primary"] if c[0] == &"" else ("%s%s" % [c[0], (" → " + String(c[1])) if c[1] != &"" else "（专拆）"])
			if c[1] != &"" and not bool(r["plan"]["split"]):
				plan_text += "（%s）" % r["plan"]["reason"]
			var ending := ("打满 %ss" % P07HuntSplitWindow.secs(int(r["end"]))) if int(r["winner"]) < 0 else ("%s胜 %ss" % ["你" if int(r["winner"]) == 0 else "对手", P07HuntSplitWindow.secs(int(r["end"]))])
			ending += " · 对手剩 %s" % P07HuntSplitWindow.num(maxi(0, int(r["foe_hp"])))
			out.append(_row([scene, plan_text, "%d / %s" % [counted, str(whys)], _stages_text(r["stages"]), _cuts_text(r["cuts"]), ending, r["discovered"]]))
	out.append("")
	out.append("## A2 边界（构造，P07HuntSplit.judge / points）")
	out.append("")
	var gap := StatMath.from_float(float(par["gap"]))
	var f := P07HuntSplitPractice.borrowed_facts(P07HuntSplitPractice.SCENE_A1)
	var hits: Array = []
	for i in int(par["stage2"]):
		hits.append({"t": i * gap, "from": 0, "on": 1, "uid": 1, "route": DamagePacket.Route.ATTACK, "cancelled": false, "amount": StatMath.from_float(6.0)})
	var edge := [
		["两下恰好隔满间隔", str(P07HuntSplit.points([hits[0], hits[1]], 0, float(par["gap"])).map(func(r): return r["why"]))],
		["差一刻", str(P07HuntSplit.points([hits[0], {"t": gap - 1, "from": 0, "on": 1, "uid": 1, "route": 0, "cancelled": false, "amount": 6}], 0, float(par["gap"])).map(func(r): return r["why"]))],
	]
	var cases := [
		["主副相同", P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.ARMOR, f), f, {}],
		["仅暴露", P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.REGEN, {"armor_max": 0, "regen": 0, "rules": 0}), {"armor_max": 0, "armor": 0, "regen": 0, "rules": 0, "slow": 0, "vuln": 0}, {}],
		["副目标第二档前消失", P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.REGEN, f), f, {str(int(par["stage2"])): {"regen": 0}}],
		["当前甲已空（甲→恢复）", P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.REGEN, f), P07HuntSplitPractice.borrowed_facts(P07HuntSplitPractice.SCENE_A1_BARE), {}],
		["当前甲已空（恢复→甲）", P07HuntSplit.plan(P07HuntSplit.REGEN, P07HuntSplit.ARMOR, f), P07HuntSplitPractice.borrowed_facts(P07HuntSplitPractice.SCENE_A1_BARE), {}],
	]
	out.append(_row(["边界", "结果"]))
	out.append(_row(["---", "---"]))
	for e in edge:
		out.append(_row(e))
	for c in cases:
		var j := P07HuntSplit.judge(par, c[1], hits, 0, c[2], c[3])
		out.append(_row([c[0], "plan %s / %s · %s · 战后 %s · 发现 %s" % [c[1]["reason"] if String(c[1]["reason"]) != "" else "ok", c[1]["split"], _stages_text(_with_from(j["stages"])), _cuts_text(j["cuts"]), j["discovered"]]]))
	var many: Array = []
	for i in int(par["stage2"]) * 4:
		many.append({"t": i * gap, "from": 0, "on": 1, "uid": 1, "route": 0, "cancelled": false, "amount": 6})
	var jm := P07HuntSplit.judge(par, P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.REGEN, f), many, 0, f)
	out.append(_row(["点数涨到 %d" % many.size(), "档位 %d 个 · %s" % [(jm["stages"] as Array).size(), _cuts_text(jm["cuts"])]]))
	var replay := hits.duplicate(true)
	replay.append_array(hits.duplicate(true))
	var jr := P07HuntSplit.judge(par, P07HuntSplit.plan(P07HuntSplit.ARMOR, P07HuntSplit.REGEN, f), replay, 0, f)
	out.append(_row(["同一串命中重放再进入", "档位 %d 个 · 重放部分 %s" % [(jr["stages"] as Array).size(), str((jr["rows"] as Array).slice(hits.size()).map(func(r): return r["why"]))]]))
	return "\n".join(out)


func _with_from(stages: Array) -> Array:
	var out: Array = []
	for raw in stages:
		var s := (raw as Dictionary).duplicate()
		s["from"] = s["before"]
		s["to"] = s["after"]
		out.append(s)
	return out
#endregion
