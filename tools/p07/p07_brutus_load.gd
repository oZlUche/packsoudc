## P07-L2-10 Brutus's load practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_brutus_load.gd                      <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_brutus_load.gd -- --replay [--lang=zh|en]
##                                                                                <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brutus_load.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_brutus_load.gd -- --table
##                                                                                <- the tables (markdown) on stdout
## Samples: [P07BrutusLoadPractice] (Brutus's real capacity 64 and the card's constructed 100, real goods with their
## real settled weights, the game's own load levels, a sample map with two constructed long roads and a portal, a sample
## hard cap) and [P07BrutusLoadFight] (the real Brutus with real goods, a constructed foe). Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every replay step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out).
extends CliTool

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")
const W := preload("res://ui/game/p07_brutus_load_window.gd")

const ROAD: Array = ["03P1", "03P2", "03S1", "03S2"]
const VARIANT_TEXT := {"none": "无牌", "hold": "持牌不用", "use": "持牌使用"}
const ROUTE_TEXT := {"carry": "扛着走（丢下铁钉桶，155）", "light": "轻装绕行（卸到 28，回起点再扛 155）"}
const STEPS: Array[String] = ["start", "over_hard", "drop_keg", "shoulder", "cancel", "save", "fight", "read_back", "undo",
	"light_use", "carry_none", "portal", "back", "chapter", "cap_card", "slots_full", "keep", "unload", "unload_fight", "both",
	"edges", "shield", "endure_40", "endure_below", "endure_lethal", "endure_cross", "trip", "no_book", "trip_real", "restart",
	"close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07BrutusLoadWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _left0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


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
	if opts.has("table"):
		print(table())
		finish(0)
		return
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


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07BrutusLoadWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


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
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 4 and _i < STEPS.size() and REVEAL.has(STEPS[_i]):
		_reveal()
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		if REVEAL.has(STEPS[_i]):
			_expect("shot shows the run of fights and the 03S3 book key", _shown(_trip_head()) and _shown(_w.trip_keys.get("book", null)))
		var path := "%s/p07_l210_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		if REVEAL.has(STEPS[_i]):
			_unreveal()
		_i += 1
	return false


## QA-Brutus-Replay: the run-of-fights steps are judged by the lower half of both columns ("The run of fights" on the right,
## the 03S3 book key on the left); scroll both there before the shot (the window keeps the left scroll through _keep_left)
const REVEAL: Array[String] = ["trip", "no_book", "trip_real"]


func _reveal() -> void:
	_left0 = _w._keep_left
	var head := _trip_head()
	if head != null:
		(_w._right.get_parent() as ScrollContainer).scroll_vertical = int(head.global_position.y - _w._right.global_position.y) - 8
	var key: Control = _w.trip_keys.get("book", null)
	if key != null:
		var sc := _w._list.get_parent() as ScrollContainer
		var y := int(key.global_position.y - _w._list.global_position.y + key.size.y) - int(sc.size.y) + 24
		_w._keep_left = maxi(y, 0)
		sc.scroll_vertical = _w._keep_left


## Back to the left scroll the step had, so later steps shoot as before
func _unreveal() -> void:
	_w._keep_left = _left0
	(_w._list.get_parent() as ScrollContainer).scroll_vertical = _left0


## The "The run of fights" heading in the report column
func _trip_head() -> Control:
	for c in _w._right.get_children():
		if c is Label and (c as Label).text == W.tx("g_trip"):
			return c
	return null


## Wholly inside its scroll view
func _shown(c: Control) -> bool:
	if c == null:
		return false
	var p := c.get_parent()
	while p != null and not p is ScrollContainer:
		p = p.get_parent()
	return p != null and (p as ScrollContainer).get_global_rect().encloses(c.get_global_rect())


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


func _has(text: String, part: String) -> bool:
	return text.find(part) >= 0


func _last(act: String) -> Dictionary:
	var rows: Array = _w.practice.record["log"]
	for i in range(rows.size() - 1, -1, -1):
		if String(rows[i]["act"]) == act:
			return rows[i]
	return {}


func _do(step: String) -> void:
	var w := _w
	var p := w.practice
	match step:
		"start":
			_expect("travel half, all eleven goods: weight 167 over the sample hard cap 160", w.half == W.ROAD and p.weight() == 167 and p.hard() == 160)
			_expect("every bill says over the hard cap", _has(w.report_text(), W.why_text(R.W_OVER_HARD)))
		"over_hard":
			w.move_to(1)
			_expect("refused, no time, no gold", w.practice.here() == 0 and w.practice.clock() == 0 and w.practice.gold() == 10 and _has(w.message, W.why_text(R.W_OVER_HARD)))
		"drop_keg":
			w.drop_good("keg")
			_expect("the keg on the ground at 0, weight 155 (the game's heaviest level: one more time a road)", p.ground_of(0) == ["keg"] and p.weight() == 155 and int(p.look(1)["time"]) == 2)
		"shoulder":
			w.toggle_ask("s1")
			w.move_to(1)
			_expect("03S1: 1 gold, the extra 1 taken off: time 1, gold 9", p.here() == 1 and p.clock() == 1 and p.gold() == 9)
		"cancel":
			w.toggle_ask("s2")
			w.move_to(2)
			_expect("03S2 asked overweight: refused, nothing charged", p.here() == 1 and p.clock() == 1 and p.gold() == 9 and _has(w.message, W.why_text(R.W_NOT_LIGHT)))
			w.toggle_ask("s2")
		"save":
			w.save_now()
			_expect("saved at 1", not w.saved.is_empty() and _has(w.message, str(1)))
		"fight":
			w.move_to(2)
			var f := _last("fight")
			_expect("the fight at 2 at weight 155: 03P1 shield 24", p.here() == 2 and int(f.get("shield", -1)) == 24)
		"read_back":
			w.load_saved()
			_expect("read back at 1 with time 1 and gold 9, the fight not there", w.practice.here() == 1 and w.practice.clock() == 1 and w.practice.gold() == 9 and (w.practice.record["fights"] as Array).is_empty() and w.message == W.tx("m_loaded"))
		"undo":
			w.undo()
			_expect("undo the 03S1 move: back at 0, time 0, gold 10, the keg still down", w.practice.here() == 0 and w.practice.clock() == 0 and w.practice.gold() == 10 and w.practice.weight() == 155)
		"light_use":
			w.pick_route("light", "use")
			var r := w.practice.result()
			_expect("drop, loop, pick up, cards used: time 12, gold 7, heaviest 155 under 160", [r["time"], r["fee"], r["peak"]] == [12, 7, 155])
		"carry_none":
			w.pick_route("carry", "none")
			var r := w.practice.result()
			_expect("carry it all, no card: time 10, nothing paid", [r["time"], r["fee"]] == [10, 0])
		"portal":
			w.restart()
			for k in ["maul", "plate", "tower", "keg", "mortar", "cabbage"]:
				w.drop_good(k)
			for id in [4, 5, 9]:
				w.move_to(id)
			var stored := int(w.practice.p2()["stored"])
			w.move_to(3)
			var s := _last("step")
			_expect("light first arrivals 4, 5, 9: one stored; the portal 9 → 3 neither cashes nor counts", stored == 1 and int(w.practice.p2()["stored"]) == 1 and String(s["p2"]) == R.P_NOT_NORMAL and String(s["count"]) == R.C_NOT_WALK)
		"back":
			w.move_to(2)
			var s := _last("step")
			w.move_to(5)
			var s2 := _last("step")
			_expect("walking 3 → 2 cashes the store (time 0); back to 5 counts nothing (reached before)", String(s["p2"]) == R.P_OK and int(s["time"]) == 0 and String(s2["count"]) == R.C_SEEN)
		"chapter":
			var count := int(w.practice.p2()["count"])
			w.next_chapter()
			_expect("chapter 2: a fresh map at 0, the count kept, six goods left behind", w.practice.chapter() == 2 and w.practice.here() == 0 and int(w.practice.p2()["count"]) == count and (w.practice.record["left"] as Array).size() == 6)
		"cap_card":
			w.set_cap(M.CAP_CARD)
			_expect("the card's constructed 100: the same moves, weight 28 of 100", w.practice.cap() == 100 and w.practice.weight() == 28 and w.practice.chapter() == 2)
		"slots_full":
			w.toggle_card("03P3")
			w.toggle_card("03P4")
			_expect("five cards held, the sixth is refused", (w.road["cards"] as Array).size() == 5 and w.message == W.tx("m_full"))
		"keep":
			w.pick_half(W.KEEP)
			_expect("keep half, ballast: three items of 4 cells or more, block +3 before 6 s", w.half == W.KEEP and int(w.fight_out["plan"]["p4_block"]) == 3 and not w.guard_lines().is_empty())
		"unload":
			w.pick_scene("a2_unload")
			_expect("unload the steel: +2 before 4 s, still carried", int(w.fight_out["plan"]["s4_block"]) == 2 and (w.fight_out["pieces"] as Array).size() > 0)
		"unload_fight":
			w.pick_scene("a2_unload_fight")
			_expect("the tower shield is not a good: refused", String(w.fight_out["plan"]["s4_why"]) == R.U_FIGHT and _has(w.report_text(), W.why_text(R.U_FIGHT)))
		"both":
			w.pick_scene("a2_both")
			_expect("ballast and unload in one layer", int(w.fight_out["plan"]["p4_block"]) > 0 and int(w.fight_out["plan"]["s4_block"]) == 2)
		"edges":
			w.pick_scene("a2_edges")
			var blocks: Array = []
			for h in w.fight_out["taken"]:
				blocks.append(roundi(StatMath.to_float(int(h["block"]))))
			_expect("hits at 2 / 4 / 6 s meet block 10 / 8 / 5", blocks.slice(0, 3) == [10, 8, 5])
		"shield":
			w.pick_scene("a2_shield")
			_expect("108 of 64 at the start: opening shield 24", int(w.fight_out["plan"]["shield"]) == 24)
		"endure_40":
			w.pick_scene("a2_endure_40")
			_expect("exactly 40%: nothing back", (w.fight_out["endure"] as Dictionary).is_empty())
		"endure_below":
			w.pick_scene("a2_endure_below")
			_expect("below 40% alive: 10 back (two layers)", int(w.fight_out["endure"].get("got", 0)) == StatMath.from_float(10.0))
		"endure_lethal":
			w.pick_scene("a2_endure_lethal")
			_expect("from above 40% to 0: nothing back", String(w.fight_out["endure"].get("act", "")) == E.A_ENDURE_DEAD)
		"endure_cross":
			w.pick_scene("a2_endure_cross")
			_expect("crossing 40% again: once only", P07BrutusLoadFight.line(w.fight_out, E.A_ENDURE).size() > 0 and _count(w.fight_out, E.A_ENDURE) == 1)
		"trip":
			w.pick_scene("a2_endure_below")
			w.toggle_card("03S3")
			var rows := w.trip_rows
			_expect("(constructed) an elite loss of 3 with 03S3 booked: 2 lost, two layers, then 10 back in each later fight", int(rows[1]["lost"]) == 2 and int(rows[1]["layers_out"]) == 2 and int(rows[5]["endure"].get("got", 0)) == StatMath.from_float(10.0))
		"no_book":
			w.toggle_book()
			_expect("not booked: 3 lost, three layers", int(w.trip_rows[1]["lost"]) == 3 and int(w.trip_rows[1]["layers_out"]) == 3)
		"trip_real":
			w.toggle_book()
			w.pick_trip(F.TRIP_REAL)
			_expect("the real elite 2 → 1, the real battle 1 stays 1", int(w.trip_rows[0]["lost"]) == 1 and int(w.trip_rows[1]["lost"]) == 1)
			_expect("eight ids: the difference is empty", (W._eight["diff"] as Array).is_empty() and _has(w.report_text(), W.tx("eight_diff") % [8, W.tx("none")]))
		"restart":
			w.restart()
			_expect("start over: the travel half, nothing done", w.half == W.ROAD and (w.road["acts"] as Array).is_empty() and w.practice.weight() == 167)
		"close_window":
			w.close_window()
			_expect("closed", w.is_closed())
	print("%02d %s · %s" % [_i + 1, step, (w.report_text().split("\n")[0] if not w.is_closed() else "-")])


func _count(out: Dictionary, act: String) -> int:
	var c := 0
	for l in out["lines"]:
		if String((l as Dictionary)["act"]) == act:
			c += 1
	return c


static func table() -> String:
	var out: PackedStringArray = []
	out.append(goods_table())
	out.append(tier_table())
	out.append(load_table())
	out.append(bill_table())
	out.append(route_table())
	out.append(step_table("light", "use"))
	out.append(step_table("carry", "use"))
	out.append(edge_table())
	out.append(fight_table())
	out.append(trip_table())
	out.append(three_table())
	return "\n\n".join(out)


## 03P2's word for a bill: cashed, nothing stored, or why it waits
static func p2_text(why: String) -> String:
	return "兑现" if why == R.P_OK else ("-" if why == R.P_NONE else why)


static func count_text(why: String) -> String:
	return "计入" if why == R.C_OK else why


static func goods_table() -> String:
	var rows: PackedStringArray = ["### 货物（真实物品、结算原重）", "", "| 键 | 物品 | 重 | 格 | 战斗件 |", "|---|---|---:|---:|---|"]
	for k in M.all_goods():
		var g := M.good(k)
		rows.append("| %s | %s（`%s`） | %d | %d | %s |" % [k, g["name"], g["id"], int(g["weight"]), int(g["cells"]),
			"是" if bool(g["fight"]) else "-"])
	rows.append("")
	rows.append("合计 %d；布鲁图斯负重上限 %d（角色数据，未计科技）。" % [M.weight_of(M.all_goods()), M.brutus_cap()])
	return "\n".join(rows)


static func tier_table() -> String:
	var rows: PackedStringArray = ["### 03P1 以身护货（整数比较，不按显示百分比）", "",
		"| 上限 | 负重 | 显示 | 档 | 开场盾 |", "|---:|---:|---:|---:|---:|"]
	for pair in [[100, [49, 50, 79, 80, 99, 100, 130]], [64, [31, 32, 51, 52, 63, 64, 155]]]:
		var cap := int(pair[0])
		for w in pair[1]:
			rows.append("| %d | %d | %d%% | %d | %d |" % [cap, int(w), roundi(float(w) * 100.0 / float(cap)),
				R.tier_of(int(w), cap), R.shield_of(int(w), cap)])
	return "\n".join(rows)


static func load_table() -> String:
	var rows: PackedStringArray = ["### 负重档与移动（上限 64；附加耗时按实局标准负重规则，硬上限为样本）", "",
		"| 负重 | 实局档 | 走一步倍数 | 低于半载 | 03P1 盾 | 过硬上限 %d |" % R.hard_cap(64), "|---:|---|---:|---|---:|---|"]
	var r := R.rules()
	for w in [28, 31, 32, 52, 64, 77, 103, 140, 141, 155, 160, 161, 167]:
		var lv := R.level_of(w, 64)
		rows.append("| %d | %s | %d | %s | %d | %s |" % [w, r.name_of(lv) if r != null else str(lv), R.travel_mult(w, 64),
			"是" if R.half_light(w, 64) else "-", R.shield_of(w, 64), "是" if R.over_hard(w, 64) else "-"])
	return "\n".join(rows)


static func _bill_row(label: String, m: Dictionary) -> String:
	var full := {"kind": "step", "base": 1, "weight": 28, "cap": 64, "gold": 10, "held": ROAD, "stored": 0, "cashed": 0}
	full.merge(m, true)
	var b := R.bill(full)
	var why := String(b["why"]) if String(b["why"]) != "" else "-"
	return "| %s | %s | %d | %d | %d | %s | %d | %d | %s |" % [label, String(full["kind"]), int(full["base"]),
		int(full["weight"]), int(b["old"]), why, int(b["time"]), int(b["fee"]), p2_text(String(b["p2"]["why"]))]


static func bill_table() -> String:
	var rows: PackedStringArray = ["### 单步账单（先验硬上限，再看牌；拒绝时不扣钱、不走时间）", "",
		"| 情形 | 方式 | 基础 | 负重 | 原耗时 | 拒绝 | 实耗 | 加付金 | 存次 |", "|---|---|---:|---:|---:|---|---:|---:|---|"]
	rows.append(_bill_row("03S1 长路超重", {"base": 2, "weight": 155, "s1": true}))
	rows.append(_bill_row("03S1 短路超重", {"weight": 155, "s1": true}))
	rows.append(_bill_row("03S1 未到加时档", {"weight": 140, "s1": true}))
	rows.append(_bill_row("03S1 没钱", {"weight": 155, "s1": true, "gold": 0}))
	rows.append(_bill_row("03S1 传送", {"weight": 155, "s1": true, "kind": "teleport"}))
	rows.append(_bill_row("过硬上限再要 03S1", {"base": 2, "weight": 165, "s1": true}))
	rows.append(_bill_row("03S2 长路轻装", {"base": 2, "s2": true}))
	rows.append(_bill_row("03S2 短路（已是 1）", {"s2": true}))
	rows.append(_bill_row("03S2 恰好半载 32", {"base": 2, "weight": 32, "s2": true}))
	rows.append(_bill_row("03S2 只有 2 金", {"base": 2, "s2": true, "gold": 2}))
	rows.append(_bill_row("存 1 次 + 03S2 同步", {"base": 2, "s2": true, "stored": 1}))
	rows.append(_bill_row("存 1 次 长路", {"base": 2, "stored": 1}))
	rows.append(_bill_row("存 1 次 短路", {"stored": 1}))
	rows.append(_bill_row("存 1 次 本章已兑 3", {"stored": 1, "cashed": 3}))
	rows.append(_bill_row("存 1 次 半载以上", {"weight": 40, "stored": 1}))
	rows.append(_bill_row("存 1 次 传送", {"stored": 1, "kind": "teleport"}))
	return "\n".join(rows)


static func route_table() -> String:
	var rows: PackedStringArray = ["### 两条路线（同一组货，上限 64，样本钱袋 10 金）", "",
		"| 路线 | 牌 | 实耗时间 | 无牌原耗 | 付金 | 步数 | 战斗（点·负重·开场盾） | 用牌 | 最重 / 硬上限 |",
		"|---|---|---:|---:|---:|---:|---|---|---|"]
	for route in P.ROUTE_KEYS:
		for v in P.VARIANTS:
			var r := P.run_route(route, v).result()
			var fights: PackedStringArray = []
			for f in r["fights"]:
				fights.append("%d·%d·%d" % [int(f[0]), int(f[1]), int(f[2])])
			var uses: PackedStringArray = []
			for c in ["03P2", "03S1", "03S2"]:
				if (r["uses"] as Dictionary).has(c):
					uses.append("%s×%d" % [c, int(r["uses"][c])])
			rows.append("| %s | %s | %d | %d | %d | %d | %s | %s | %d / %d |" % [ROUTE_TEXT[route], VARIANT_TEXT[v],
				int(r["time"]), int(r["old"]), int(r["fee"]), int(r["moves"]), "，".join(fights),
				"、".join(uses) if not uses.is_empty() else "-", int(r["peak"]), int(r["hard"])])
	return "\n".join(rows)


static func step_table(route: String, variant: String) -> String:
	var p := P.run_route(route, variant)
	var rows: PackedStringArray = ["### 逐步：%s · %s" % [ROUTE_TEXT[route], VARIANT_TEXT[variant]], "",
		"| 时刻 | 动作 | 负重 | 原耗 | 实耗 | 付金 | 存次 | 计数 | 存着 |", "|---:|---|---:|---:|---:|---:|---|---|---:|"]
	for row in p.record["log"]:
		match String(row["act"]):
			"drop", "pick":
				rows.append("| %d | %s %s @%d | %d | | | | | | |" % [int(row["t"]), "放下" if String(row["act"]) == "drop" else "拾起",
					String(row["key"]), int(row["at"]), int(row["weight"])])
			"step":
				rows.append("| %d | %d → %d（%s） | | %d | %d | %d | %s | %s | %d |" % [int(row["t"]), int(row["from"]),
					int(row["to"]), String(row["kind"]), int(row["old"]), int(row["time"]), int(row["fee"]),
					p2_text(String(row["p2"])), count_text(String(row["count"])), int(row["stored"])])
			"fight":
				rows.append("| %d | 战斗 @%d | %d | | | | | | 盾 %d |" % [int(row["t"]), int(row["node"]), int(row["weight"]),
					int(row["shield"])])
	return "\n".join(rows)


static func edge_table() -> String:
	var rows: PackedStringArray = ["### 原地、传送、折返、读回、跨章", "", "| 情形 | 结果 |", "|---|---|"]
	var light: Array[String] = ["log", "copper", "ore", "steel", "hide"]
	var p := P.open(ROAD, {"carry": light})
	for id in [4, 5, 9]:
		p.step_to(id)
	rows.append("| 轻装首次步行到 4、5、9 | 存 %d 次，计数 %d |" % [int(p.p2()["stored"]), int(p.p2()["count"])])
	var keep := p.p2().duplicate(true)
	p.wait(2)
	rows.append("| 原地等 2 | 时间 +2，存次与计数%s |" % ("不变" if p.p2() == keep else "变了"))
	var saved := JSON.stringify(p.to_dict())
	var tp := p.step_to(3)
	rows.append("| 传送 9 → 3 | %s，存次 %s，计数 %s，仍存 %d |" % [String(tp["kind"]), p2_text(String(tp["p2"]["why"])),
		count_text(String(tp["counted"])), int(p.p2()["stored"])])
	var back := P.restore(JSON.parse_string(saved))
	var bb := back.step_to(5)
	rows.append("| 读回（传送前）后折返 9 → 5 | 实耗 %d（%s），计数 %s，本章已兑 %d |" % [int(bb["time"]), p2_text(String(bb["p2"]["why"])),
		count_text(String(bb["counted"])), back.cashed()])
	var q := P.open(ROAD, {"carry": light})
	for id in [4, 5, 9]:
		q.step_to(id)
	q.drop("hide")
	q.next_chapter()
	var c2 := q.step_to(1)
	rows.append("| 存着进下一章 | 第 2 章首步实耗 %d（%s），计数 %s，留在上一章地上：%s |" % [int(c2["time"]), p2_text(String(c2["p2"]["why"])),
		count_text(String(c2["counted"])),
		"、".join(PackedStringArray(q.record["left"]))])
	return "\n".join(rows)


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func t_of(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


static func fight_table() -> String:
	var rows: PackedStringArray = ["### A2 战斗场景（真实布鲁图斯与真实货物，对手构造：借普通短剑，标明伤害与冷却）", "",
		"| 场景 | 持牌 | 负重 | 开场盾 | 03P4 计入 / 格挡 | 03S4 / 格挡 | 03P3 层 | 结果 | 生命剩 | 生命与护甲共失（无牌 → 有牌） | 每击（秒 原始/格挡/盾/护甲 → 扣血） | 03P3 |",
		"|---|---|---:|---:|---|---|---:|---|---:|---|---|---|"]
	for sc in F.SCENE_ORDER:
		var out := F.play(sc)
		var bare := F.play(sc, {"held": [], "s4": "", "layers": 0})
		var plan: Dictionary = out["plan"]
		var hits: PackedStringArray = []
		for h in out["taken"]:
			if hits.size() >= 5:
				hits.append("…")
				break
			hits.append("%s %s/%s/%s/%s→%s" % [t_of(int(h["t"])), n(int(h["raw"])), n(int(h["block"])), n(int(h["shield"])),
				n(int(h["armor"])), n(int(h["amount"]))])
		var e: Dictionary = out["endure"]
		var endure := "-"
		if not e.is_empty():
			endure = "%s 秒 %s/%s +%s" % [t_of(int(e["t"])), n(int(e["hp"])), n(int(e["max"])), n(int(e.get("got", 0)))] if String(e["act"]) == E.A_ENDURE else "%s 秒归零" % t_of(int(e["t"]))
		var w := int(out["winner"])
		rows.append("| %s | %s | %d / %d | %d | %s / +%d | %s / +%d | %d | %s | %s | %s → %s | %s | %s |" % [sc, "、".join(PackedStringArray(plan["held"])) if not (plan["held"] as Array).is_empty() else "-",
			int(plan["weight"]), int(plan["cap"]), int(plan["shield"]), "、".join(PackedStringArray(plan["counted"])) if not (plan["counted"] as Array).is_empty() else "-",
			int(plan["p4_block"]), (String(plan["s4"]) + ("" if String(plan["s4_why"]) == "" else "（%s）" % String(plan["s4_why"]))) if String(plan["s4"]) != "" else "-",
			int(plan["s4_block"]), int(plan["layers"]), "胜" if w == 0 else ("败" if w == 1 else "时间到"), n(int(out["my_hp"])),
			n(F.through(bare)), n(F.through(out)), "；".join(hits), endure])
	return "\n".join(rows)


static func trip_table() -> String:
	var rows: PackedStringArray = ["### A2 一路几战（探索体力 %d；持 03P3 + 03S3）" % F.VITALITY, "",
		"| 样本 | 预约喘息 | 战 | 种类 | 结果 | 应扣 | 减（来源） | 实扣 | 体力剩 | 层 | 03P3 回复 |", "|---|---|---:|---|---|---:|---|---:|---:|---|---|"]
	for key in F.TRIP_ORDER:
		for book in [true, false]:
			for r in F.trip_sample(key, ["03P3", "03S3"], book):
				var e: Dictionary = r["endure"]
				rows.append("| %s | %s | %d | %s | %s | %d | %d（%s） | %d | %d | %d → %d | %s |" % [key, "是" if book else "否", int(r["n"]),
					String(r["kind"]), "胜" if int(r["winner"]) == 0 else ("败" if int(r["winner"]) == 1 else "时间到"), int(r["cost"]),
					int(r["cut"]), String(r["by"]) if String(r["by"]) != "" else "-", int(r["lost"]), int(r["vit"]), int(r["layers_in"]),
					int(r["layers_out"]), "+" + n(int(e.get("got", 0))) if not e.is_empty() and String(e["act"]) == E.A_ENDURE else "-"])
	return "\n".join(rows)


static func three_table() -> String:
	var ids := F.eight_ids()
	var rows: PackedStringArray = ["### 八张牌：无牌、持牌未用与使用", "",
		"| 牌 | 量 | 用不上处：无牌 | 持牌未用 | 用得上处：无牌 | 使用 | 未用 = 无牌 | 使用有差 |", "|---|---|---:|---:|---:|---:|---|---|"]
	for r in ids["rows"]:
		rows.append("| %s | %s | %d | %d | %d | %d | %s | %s |" % [String(r["card"]), String(r["metric"]), int(r["none_unused"]),
			int(r["held_unused"]), int(r["none_used"]), int(r["used"]), "是" if bool(r["held_same"]) else "否",
			"是" if bool(r["used_differs"]) else "否"])
	rows.append("")
	rows.append("应测 %d 个：%s；实测 %d 个；差集：%s" % [(ids["expected"] as Array).size(), ", ".join(PackedStringArray(ids["expected"])),
		(ids["tested"] as Array).size(), ", ".join(PackedStringArray(ids["diff"])) if not (ids["diff"] as Array).is_empty() else "无"])
	return "\n".join(rows)
