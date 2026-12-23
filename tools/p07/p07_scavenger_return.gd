## P07-L2-08 scavenger "pick it up on the way back" practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_scavenger_return.gd                     <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_scavenger_return.gd -- --replay [--lang=zh|en]
##                                                                                         <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_scavenger_return.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                         <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_scavenger_return.gd -- --table
##                                                                                         <- the tables (markdown) on stdout: pool, odds, the eight cards three ways
## Samples: [P07ScavengerReturnMaps] (one sample map, the item base and the standard node rules; two constructed
## variants; fixed seeds). Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = every step matched. Replay also
## checks the item uid counter, the global random stream and every file under user:// (logs and caches left out).
extends CliTool

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const W := preload("res://ui/game/p07_scavenger_return_window.gd")
const STEPS: Array[String] = ["start", "first_visits", "back_1", "pick_1", "put_1", "empty", "crowded", "crowded_pick",
	"trip_a", "a_first", "a_swap_view", "a_swap", "a_pick", "a_pass_9", "a_again_4", "a_again_miss_2", "a_redeem_1",
	"a_full", "a_ledger", "a_chapter_2", "a_pocket_2", "trip_b", "b_first", "b_walk", "b_walk_on", "b_split", "b_encounter",
	"b_encounter_end", "b_fight_8", "b_ledger", "restart", "close_window"]
const TRIP_A: Array[String] = ["07S2", "07S1", "07P2", "07P3", "07S4"]
const TRIP_B: Array[String] = ["07P1", "07P4", "07S3", "generic", "generic"]
## The seeds the replay uses: the default one, trip B's (hits at 4, 5 and 2; a green to split at 5), the crowded one
## (three items at 4)
const SEED_B := 663
const SEED_CROWDED := 34
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := false
var _w: P07ScavengerReturnWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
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
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = opts.has("table")
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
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
	_w = P07ScavengerReturnWindow.open(_host)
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
		if is_instance_valid(_w) and is_instance_valid(_w.ground_view):
			_w.ground_view.settle()     # the falling items at rest in the picture
		var path := "%s/p07_l208_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _press(keys: Dictionary, k: Variant) -> void:
	var b: Button = keys.get(k, null)
	if b != null and not b.disabled:
		b.pressed.emit()
	else:
		_expect("key %s on screen" % str(k), false)


func _says(text: String) -> bool:
	return _w.report_text().contains(text)


func _lists(text: String) -> bool:
	return _w.list_text().contains(text)


func _show() -> void:
	print("     ", _w.status_line())
	if _w.message != "":
		print("     ", _w.message)


func _steps(ids: Array) -> void:
	for id in ids:
		_press(_w.step_keys, int(id))


func _take(cards: Array[String]) -> void:
	for c in cards:
		_press(_w.card_keys, c)


func _restart_with(s: int) -> void:
	_w.seed_base = s
	_w.restart_key.pressed.emit()


func _ground(id: int) -> int:
	return _w.practice.ground_of(id).item_count() if _w.practice.grounds.has(id) else 0


func _do(step: String) -> void:
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"start":
			_show()
			_expect("the sample map, chapter 1, no find yet, at the start", _w.practice.chapter() == 1 and _w.practice.hits() == 0 and _w.practice.here() == 0)
			_expect("the pool reads standard.json and leaves treasure out", _lists("standard.json") and _lists("treasure"))
			_expect("five slots, none taken; eight cards and the generic fallback; four classes for Picky", _w.card_keys.size() == 9 and _w.prefer_keys.size() == 4)
		"first_visits":
			_steps([1, 4])
			_show()
			_expect("two first visits: nothing looked over", _w.practice.record["judged"].is_empty() and _w.message == W.tx("m_step") % [4, 1])
			_expect("1 has a gold ring now (a walk back looks it over)", P07ScavengerReturnMap.judge_now(_w.practice, 1) == R.J_OK)
		"back_1":
			_steps([1])
			_show()
			var names: Array = (_w.practice.batch(0)["uids"] as Array).map(func(u: int) -> String: return _w._name_of_uid(u))
			_expect("back at 1: found %d, it lies on 1's ground, the bag stays empty" % names.size(),
				_w.practice.hits() == 1 and _ground(1) == names.size() and _w.practice.bag.item_count() == 0)
			_expect("the note says what was found and that it lies on the ground", _w.message.contains(W.tx("m_found") % W.tx("join").join(PackedStringArray(names))))
			_expect("a pick-up key for each", _w.pick_keys.size() == names.size())
		"pick_1":
			var u := int(_w.pick_keys.keys()[0])
			_press(_w.pick_keys, u)
			_show()
			_expect("picked up: in the bag, a put-down key", _w.practice.bag.has_item(u) and _w.put_keys.has(u))
		"put_1":
			var u := int(_w.put_keys.keys()[0])
			_press(_w.put_keys, u)
			_show()
			_expect("put back on the ground where you stand", _w.practice.ground_of(1).has_item(u) and _w.practice.bag.item_count() == 0)
		"empty":
			_press(_w.sample_keys, M.EMPTY)
			_steps([1, 4, 1])
			_show()
			_expect("empty pool: 1 is looked over and there is nothing; no find used", _w.practice.hits() == 0 and _w.message.contains(W.tx("m_empty") % 1))
			_expect("1 counts as looked over", _says(W.tx("why_row") % [1, NodeText.label_of(&"search"), W.why_text(R.J_JUDGED)]))
		"crowded":
			_w.seed_base = SEED_CROWDED
			_press(_w.sample_keys, M.CROWDED)
			_steps([4, 0, 4])
			_show()
			_expect("crowded: three found at 4, two land, one waits", _ground(4) == 2 and (_w.practice.record["waiting"].get("4", []) as Array).size() == 1
				and _says(W.tx("ground_wait") % 1))
		"crowded_pick":
			_press(_w.pick_keys, int(_w.pick_keys.keys()[0]))
			_show()
			_expect("one picked up: the waiting one lands", _ground(4) == 2 and _w.practice.record["waiting"].is_empty() and _w.message.contains(W.tx("m_settle") % 1))
		"trip_a":
			_w.seed_base = SEED
			_press(_w.sample_keys, M.LOOP)
			_w.restart_key.pressed.emit()
			_take(TRIP_A)
			_show()
			_expect("five slots: Look Again, Swap the Lot, Mark the Way, Break It Down, Turn Out Pockets", _w.practice.held() == TRIP_A)
			_expect("all five slots taken; the pockets switch shows", _lists(W.tx("slots_full")) and _w.switch_keys.has("pocket"))
		"a_first":
			_steps([1, 2, 5, 9, 8, 4])
			_show()
			_expect("six first visits, time 6, fights at 2 and 8", _w.practice.clock() == 6 and _w.practice.record["battles"].size() == 2 and _w.practice.record["judged"].is_empty())
		"a_swap_view":
			_steps([5])
			_show()
			_expect("back at 5: found, it waits before landing; keep or swap, both shown", String(_w.practice.pending().get("kind", "")) == "batch"
				and _w.choice_keys.has("keep") and _w.choice_keys.has("swap") and _says(W.tx("swap_line") % W.item_name(_w.practice.swap_offer(0))) and _ground(5) == 0)
		"a_swap":
			var id := _w.practice.swap_offer(0)
			_press(_w.choice_keys, "swap")
			_show()
			_expect("swapped: one %s lands on 5" % id, _ground(5) == 1 and String(_w.practice.ground_of(5).items()[0].def.id) == id)
			_expect("the swapped ones are traced as gone", _says(W.tx("at_swapped")))
		"a_pick":
			_press(_w.pick_keys, int(_w.pick_keys.keys()[0]))
			_show()
			_expect("carried: Break It Down lightens it", _w.practice.cuts().size() == 1 and _says(W.tx("l_p3") % [W.card_name(K.P3), 1, int(_w.practice.cuts().values()[0])]))
		"a_pass_9":
			_steps([9])
			_show()
			_expect("nothing at 9: Look Again offered", _w.choice_keys.has("again") and _w.message.contains(W.tx("m_nothing") % 9))
			_press(_w.choice_keys, "pass")
			_expect("left it: one miss for Mark the Way", int(_w.practice.record["p2"]["count"].get("1", 0)) == 1)
		"a_again_4":
			_steps([5, 4])
			_show()
			_expect("5 is looked over already; nothing at 4 first", _w.choice_keys.has("again"))
			var t0 := _w.practice.clock()
			_press(_w.choice_keys, "again")
			_show()
			_expect("looked again: 1 more time, found; it waits for keep or swap", _w.practice.clock() == t0 + 1 and _w.practice.hits() == 2 and _w.choice_keys.has("keep"))
			_press(_w.choice_keys, "keep")
		"a_again_miss_2":
			_steps([5, 2])
			_press(_w.choice_keys, "again")
			_show()
			_expect("nothing at 2, nothing on the second look; Mark the Way stores one", _w.message.contains(W.tx("m_again_nothing"))
				and int(_w.practice.record["p2"]["stored"]) == 1)
		"a_redeem_1":
			_steps([1])
			var n := int(_w.practice.pending().get("batch", -1))
			_press(_w.choice_keys, "keep")
			_show()
			var how: Array = (_w.practice.batch(n)["uids"] as Array).map(func(u: int) -> String: return String(_w.practice.record["trace"][str(u)]["how"]))
			_expect("back at 1: the third find, with Mark the Way's white material", _w.practice.hits() == 3 and how.has("reserve"))
		"a_full":
			_press(_w.switch_keys, "pocket")
			_show()
			_expect("three finds: the pockets cannot be turned out", _w.message == W.tx("m_refuse") % W.why_text(P.X_FULL))
			_expect("every node reached says why a walk back does not look", _says(W.why_text(R.J_FULL)) or _says(W.why_text(R.J_JUDGED)))
		"a_ledger", "b_ledger":
			for c in _w._right.get_children():     # the account at the top, then the reasons and the trace
				if c is Label and (c as Label).text == W.tx("g_ledger"):
					(_w._right.get_parent() as ScrollContainer).scroll_vertical = int((c as Label).position.y)
			_expect("the account and the trace are on the right", _says(W.tx("g_ledger")) and _says(W.tx("g_trace")))
		"a_chapter_2":
			var left: Array = []
			for u in _w.practice.record["trace"]:
				if String(_w.practice.record["trace"][u]["where"]).begins_with("ground:"):
					left.append(u)
			_press({"k": _w.chapter_key}, "k")
			_show()
			var gone := 0
			for u in left:
				gone += int(String(_w.practice.record["trace"][u]["where"]).begins_with("left:"))
			_expect("chapter 2: another map; what lay on the ground stays behind (%d)" % left.size(), _w.practice.chapter() == 2 and _w.practice.hits() == 0 and gone == left.size())
		"a_pocket_2":
			_steps([1, 2, 1])
			_press(_w.choice_keys, "pass")
			_press(_w.switch_keys, "pocket")
			var t0 := _w.practice.clock()
			_steps([2])
			_show()
			_expect("pockets turned out before 2: 1 more time, found", _w.practice.clock() == t0 + 2 and _w.message.contains(W.tx("m_pocket")) and _w.practice.hits() == 1)
			_press(_w.choice_keys, "keep")
		"trip_b":
			_restart_with(SEED_B)
			_press(_w.prefer_keys, R.C_FOOD)
			_take(TRIP_B)
			_press(_w.switch_keys, "reduced")
			_show()
			_expect("Picky (ingredients), Old Ground, Split One and two generic", _w.practice.held() == [K.P1, K.P4, K.S3] and _w.practice.prefer() == R.C_FOOD)
			_expect("reduced motion on", _w.practice.reduced)
		"b_first":
			_steps([4, 5, 2, 1, 0])
			_show()
			_expect("first visits; the fight at 2 has no shield yet", int(_w.practice.record["battles"][0]["shield"]) == 0 and _w.practice.here() == 0)
		"b_walk":
			_press(_w.walk_keys, 5)
			_show()
			_expect("a walk to 5 stops at 4 where something landed; 5 still ahead", _w.practice.here() == 4 and _w.practice.walking() and _w.walk_keys.has("on"))
			_expect("reduced motion: placed, not dropped", (_w.practice.batch(0)["landed"] as Array).all(func(r: Dictionary) -> bool: return not bool(r["fall"])))
			_expect("Old Ground: one return, +2", _w.practice.shield_now() == 2)
		"b_walk_on":
			_press(_w.walk_keys, "on")
			_show()
			_expect("on to 5: found, a green may be split", _w.practice.here() == 5 and String(_w.practice.pending().get("kind", "")) == "batch" and _w.choice_keys.size() >= 2)
		"b_split":
			var n := int(_w.practice.pending()["batch"])
			var u := int(_w.practice.split_offers(n).keys()[0])
			var price := R.sell_of(_w.practice.things[u].def, M.econ())
			var pair: Array = _w.practice.split_offers(n)[u]
			_press(_w.choice_keys, u)
			_show()
			_expect("split: the green for two whites of its class, sold together for no more",
				R.sell_of(M.items().get_def(StringName(String(pair[0]))), M.econ()) + R.sell_of(M.items().get_def(StringName(String(pair[1]))), M.econ()) <= price
				and _says(W.tx("at_split")))
		"b_encounter":
			_press(_w.switch_keys, "encounter")
			_steps([2])
			_show()
			_expect("an encounter at 2 first: nothing on the ground yet, nothing said about a find", _w.practice.travel().is_holding() and _ground(2) == 0
				and _w.choice_keys.has("end") and not _w.message.contains(W.tx("m_found").split("%")[0]) and _w.practice.batch(2)["state"] == "held")
		"b_encounter_end":
			_press(_w.choice_keys, "end")
			_show()
			_expect("over: the same items land on 2", _ground(2) == (_w.practice.batch(2)["uids"] as Array).size() and _w.message.contains(W.tx("m_over")))
		"b_fight_8":
			_press(_w.walk_keys, 8)
			_show()
			var b: Dictionary = _w.practice.record["battles"].back()
			_expect("a walk to 8: the fight there has Old Ground's shield %d" % _w.practice.shield_now(), int(b["id"]) == 8 and int(b["shield"]) == _w.practice.shield_now() and _w.practice.shield_now() >= 6)
		"restart":
			_w.restart_key.pressed.emit()
			_show()
			_expect("back to no cards, chapter 1", _w.practice.picks.is_empty() and _w.practice.chapter() == 1)
		"close_window":
			_w.back_key.pressed.emit()
			_expect("back closes the practice", _w.is_closed())


#region tables
static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _first(s: int, id: int, c: int = 1) -> float:
	return R.stream(s, c, id, "first").randf()


static func _seed(ok: Callable) -> int:
	for s in range(1, 30000):
		if bool(ok.call(s)):
			return s
	return -1


## Picky (ingredients) draws another batch at 4 than no card for seed [param x]
static func _prefer_differs(x: int, pool: Dictionary) -> bool:
	var a := R.draw_batch(pool, R.stream(x, 1, 4, "batch"))
	var b := R.draw_batch(pool, R.stream(x, 1, 4, "batch"), R.C_FOOD)
	return JSON.stringify(a) != JSON.stringify(b)


## A green in [param b] has two whites to split into
static func _splittable(b: Array, pool: Dictionary) -> bool:
	for y in b:
		var price := R.sell_of(M.items().get_def(StringName(String(y["id"]))), M.econ())
		if int(y["rarity"]) == 1 and not R.split_for(y["cls"], price, pool, M.items(), M.econ(), RandomNumberGenerator.new()).is_empty():
			return true
	return false


static func _names(ids: Array) -> String:
	return "、".join(PackedStringArray(ids.map(func(x: Variant) -> String: return W.item_name(String(x)))))


static func _ground_ids(p: P, id: int) -> Array:
	return p.ground_of(id).items().map(func(i: ItemInstance) -> String: return String(i.def.id))


static func table() -> String:
	var out: Array = []
	var pool := M.pool_of(M.LOOP)
	out.append("## 物品池（standard 搜索排除 %s）\n" % ", ".join(PackedStringArray(M.exclude_tags())))
	out.append(_row(["类", "白", "绿", "权重"]))
	out.append(_row(["---", "---", "---", "---"]))
	for c in R.CLASSES:
		out.append(_row([c, (pool[c][0] as Array).size(), (pool[c][1] as Array).size(), R.CLASS_WEIGHTS[c]]))
	out.append("\n## 抽 6000 批（第 1 章 4 号的流，种子 0..5999）\n")
	out.append(_row(["偏好", "1 件", "2 件", "3 件", "工料", "食材", "药品", "矿物", "绿"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	for pref in ["", R.C_FOOD]:
		var counts := [0, 0, 0]
		var cls := {}
		var green := 0
		var items := 0
		for s in 6000:
			var b := R.draw_batch(pool, R.stream(s, 1, 4, "batch"), pref)
			counts[b.size() - 1] += 1
			for row in b:
				cls[row["cls"]] = int(cls.get(row["cls"], 0)) + 1
				green += int(row["rarity"])
				items += 1
		var cells: Array = ["无" if pref == "" else "挑拣·食材"]
		for i in 3:
			cells.append("%.1f%%" % (100.0 * counts[i] / 6000.0))
		for c in R.CLASSES:
			cells.append("%.1f%%" % (100.0 * int(cls.get(c, 0)) / float(items)))
		cells.append("%.1f%%" % (100.0 * green / float(items)))
		out.append(_row(cells))
	out.append("\n## 八张牌：无牌 / 持牌未用 / 使用（同一种子同一路线）\n")
	out.append(_row(["牌", "无牌", "持牌未用", "使用"]))
	out.append(_row(["---", "---", "---", "---"]))
	for c in K.ALL:
		var three := three_way(c)
		out.append(_row([c, three[0], three[1], three[2]]))
	return "\n".join(out)


## One card, three ways; the route of each is the card's own sample (0 → 4 → 0 → 4 unless said)
static func three_way(card: String) -> Array:
	var out: Array = []
	var pool := M.pool_of(M.LOOP)
	var hit := func(s: int) -> bool: return _first(s, 4) < R.CHANCE
	for mode in ["none", "idle", "used"]:
		var with: Array = [] if mode == "none" else [{"card": card, "prefer": R.C_FOOD}]
		match card:
			K.P1:
				var s := _seed(func(x: int) -> bool: return _first(x, 4) < R.CHANCE and _prefer_differs(x, pool))
				if mode == "idle":
					s = _seed(func(x: int) -> bool: return _first(x, 4) >= R.CHANCE)
				var p := P.open(M.LOOP, with, {"seed": s})
				for id in [4, 0, 4]:
					p.step_to(id)
				out.append("种子 %d：%s" % [s, _names(_ground_ids(p, 4)) if p.hits() > 0 else "4 号没找到"])
			K.P2:
				var s := _seed(func(x: int) -> bool: return _first(x, 1) >= R.CHANCE and _first(x, 4) >= R.CHANCE and _first(x, 5) < R.CHANCE)
				var p := P.open(M.LOOP, with, {"seed": s})
				for id in ([1, 4, 0, 4] if mode == "idle" else [1, 4, 0, 4, 0, 1, 4, 5, 4, 5]):
					p.step_to(id)
				out.append("落空 %d 处，5 号 %d 件" % [(p.record["misses"].get("1", []) as Array).size(), _ground_ids(p, 5).size()])
			K.P3:
				var s := _seed(hit)
				var p := P.open(M.LOOP, with, {"seed": s})
				for id in [4, 0, 4]:
					p.step_to(id)
				if mode != "idle":
					for i in p.ground_of(4).items().duplicate():
						p.pick((i as ItemInstance).uid)
				out.append("带 %d 件，移动计重 %d" % [p.bag.item_count(), p.move_weight()])
			K.P4:
				var p := P.open(M.LOOP, with, {"seed": 1})
				for id in ([1, 2, 3] if mode == "idle" else [1, 4, 1, 2]):
					p.step_to(id)
				out.append("回访 %d 处，2 号开场盾 %d" % [(p.record["returns"].get("1", []) as Array).size(), int(p.record["battles"].back()["shield"])])
			K.S1, K.S3:
				var s := _seed(func(x: int) -> bool: return _first(x, 4) < R.CHANCE and _splittable(R.draw_batch(pool, R.stream(x, 1, 4, "batch")), pool))
				var p := P.open(M.LOOP, [] if mode == "none" else [card], {"seed": s})
				for id in [4, 0, 4]:
					p.step_to(id)
				if mode == "idle":
					p.keep_batch()
				elif mode == "used":
					if card == K.S1:
						p.swap_batch()
					else:
						p.split_item(int(p.split_offers(0).keys()[0]))
				out.append("4 号地上：%s" % _names(_ground_ids(p, 4)))
			K.S2:
				var s := _seed(func(x: int) -> bool: return _first(x, 4) >= R.CHANCE and R.stream(x, 1, 4, "again").randf() < R.AGAIN_CHANCE)
				var p := P.open(M.LOOP, [] if mode == "none" else [card], {"seed": s})
				for id in [4, 0, 4]:
					p.step_to(id)
				if mode == "idle":
					p.pass_again()
				elif mode == "used":
					p.again()
				out.append("时间 %d，找到 %d 次" % [p.clock(), p.hits()])
			K.S4:
				var s := _seed(func(x: int) -> bool: return _first(x, 4) >= R.CHANCE and _first(x, 4) < R.POCKET_CHANCE)
				var p := P.open(M.LOOP, [] if mode == "none" else [card], {"seed": s})
				p.step_to(4)
				p.step_to(0)
				p.step_to(4, {"pocket": mode == "used"})
				out.append("时间 %d，找到 %d 次" % [p.clock(), p.hits()])
	return out
#endregion
