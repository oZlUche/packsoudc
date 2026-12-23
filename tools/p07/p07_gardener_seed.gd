## P07-L2-11 the gardener's "eat it or keep it" practice (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_gardener_seed.gd                    <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_gardener_seed.gd -- --replay [--lang=zh|en]
##                                                                                <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_gardener_seed.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_gardener_seed.gd -- --table
##                                                                                <- the tables (markdown) on stdout
## Samples: [P07GardenerSeedPractice] (sample points with scripted finds that the real standard search rules can give,
## the real plantable tag and raw-eating rule, constructed prices and starting pieces, cooking on the road as a sample)
## and [P07GardenerSeedFight] (a constructed gardener with a real shortsword and salve, a constructed foe). Text size:
## PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every replay step matched. Both check the
## item uid counter, the global random stream and every file under user:// (logs and caches left out).
extends CliTool

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")
const C := preload("res://core/run/faith/p07_gardener_seed_check.gd")
const W := preload("res://ui/game/p07_gardener_seed_window.gd")

const SRC_TEXT := {"natural": "自然点", "plain": "普通点", "own": "自带", "gift": "赠送", "shop": "购买", "made": "变形产物",
	"start": "开局"}
const WHY_TEXT := {"natural": "本章自然点采得", "p2": "留籽保留", "p3": "移苗计入", "s2": "收种移交", "s3": "借地",
	"s4": "接枝", "not_plant": "不可种", "source": "来源不计", "plain": "普通点（需移苗）", "old": "上章所得", "gone": "已不在手",
	"over": "超过四种"}
const VARIANT_TEXT := {"none": "无牌", "hold": "持牌不用", "use": "持牌使用"}
const METRIC_TEXT := {"hp": "剩余生命", "shield": "下战护盾", "xp": "尝鲜经验"}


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


const STEPS: Array[String] = ["start", "search_n2", "search_n3", "eat_bean", "eat_last", "cook_bean", "sell", "drop", "pick",
	"soup_pick", "soup_fight", "cancel", "save", "fight", "read_back", "undo", "keep", "soil_ask", "soil", "soil_swap",
	"soil_swap_yes", "graft_ask", "graft", "transplant", "cap", "hand_ask", "hand", "entrust", "fight_mix", "fight_full",
	"fight_soup", "fight_half", "fight_lethal", "eight", "restart", "close_window"]
const SEED := 20261216

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07GardenerSeedWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("table"):
		var files := user_files()
		var uid0 := ItemInstance._next_uid
		seed(SEED)
		var want := randi()
		seed(SEED)
		print(table())
		var same_rand := randi() == want
		var same_uid := ItemInstance._next_uid == uid0
		var same_files := user_files() == files
		print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
			"不变" if same_files else "有变"])
		finish(0 if same_rand and same_uid and same_files else 1)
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
	_w = P07GardenerSeedWindow.open(_host)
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
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_l211_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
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


func _last(act: String) -> Dictionary:
	var rows: Array = _w.practice.record["log"]
	for i in range(rows.size() - 1, -1, -1):
		if String(rows[i]["act"]) == act:
			return rows[i]
	return {}


func _uid(id: String, nth: int = 0) -> int:
	var found: Array = []
	for q in _w.practice.held_pieces():
		if String(q["id"]) == id:
			found.append(int(q["uid"]))
	return int(found[nth]) if nth < found.size() else 0


## Select [param uid] (pressing the selected piece again would let go of it)
func _sel(uid: int) -> void:
	if int(_w.pouch_st["sel"]) != uid:
		_w.select(uid)


func _do(step: String) -> void:
	var w := _w
	print("%02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
			_expect("the pouch half, three pieces brought along or given, nothing counts", w.half == W.POUCH and w.practice.pieces().size() == 3 and w.practice.shield_now() == 0)
		"search_n2":
			w.search_at("n2")
			_expect("three black beans: one kind, 3", w.practice.shield_now() == 3 and int(w.practice.pouch()["kinds"]) == 1)
		"search_n3":
			w.search_at("n3")
			_expect("four kinds, 12, mix +12 shown", w.practice.shield_now() == 12 and w.report_text().contains(W.tx("mix_now") % [W.card_name("06P1"), 12]))
		"eat_bean":
			_sel(4)
			w.do_sel("eat")
			_expect("a black bean is not eaten raw: refused, nothing changed", w.message == W.why_text(R.X_NOT_EDIBLE) and w.practice.piece(4)["held"] == true)
		"eat_last":
			_sel(9)
			w.do_sel("eat")
			var d := _last("eat")
			_expect("the only honeydew eaten: kept by 06P2, 3 experience by 06P4, still 12", bool(d["kept"]) and int(d["xp"]) == 3 and w.practice.shield_now() == 12)
		"cook_bean":
			_sel(5)
			w.do_sel("cook")
			_expect("a bean cooked (sample): its kind kept as the second", R.kept(w.practice.record, 1) == ["honeydew", "black_bean"] and w.practice.shield_now() == 12)
		"sell":
			_sel(8)
			w.do_sel("sold")
			_expect("the scallion sold: 3 kinds, 9, a coin in", w.practice.shield_now() == 9 and w.practice.gold() == PT.GOLD + PT.SELL)
		"drop":
			_sel(7)
			w.do_sel("drop")
			_expect("the yam put down: 6, it is on the ground here", w.practice.shield_now() == 6 and w.floor_keys.has(7))
		"pick":
			w.pick_up(7)
			_expect("the same yam picked up: 9 again", w.practice.shield_now() == 9 and not w.floor_keys.has(7))
		"soup_pick":
			_sel(4)
			w.toggle_soup()
			_sel(7)
			w.toggle_soup()
			var pv := w.preview()
			_expect("soup preview: bean 4 and yam 7, the yam's kind would go (06P2 has two already), 9 → 6", String(pv["why"]) == "" and pv["diff"]["lose"] == ["mountain_yam"] and int(pv["diff"]["shield_to"]) == 6)
			_expect("the preview changed nothing", w.practice.shield_now() == 9 and w.practice.piece(7)["held"] == true)
		"soup_fight":
			w.confirm()
			var f: Dictionary = w.practice.record["fights"][0]
			_expect("soup, then the fight: 2 kinds, shield 6, soup +24, mix +4 on it", int(f["kinds"]) == 2 and int(f["shield"]) == 6 and int(f["souped"]) == StatMath.from_float(24.0) and int(f["mix"]) == StatMath.from_float(4.0))
		"cancel":
			_sel(6)
			w.toggle_soup()
			var before := w.practice.to_dict()
			w.cancel()
			_expect("cancelled: nothing changed", w.practice.to_dict() == before and w.message == W.tx("m_cancel") and (w.pouch_st["pending"] as Dictionary).is_empty())
		"save":
			w.save_now()
			_expect("saved", not w.saved.is_empty())
		"fight":
			w.fight_now()
			_expect("a second fight: 2 kinds, 6", (w.practice.record["fights"] as Array).size() == 2 and int(w.practice.record["fights"][1]["shield"]) == 6)
		"read_back":
			w.load_saved()
			_expect("read back as saved: one fight", w.message == W.tx("m_loaded") and (w.practice.record["fights"] as Array).size() == 1)
		"undo":
			w.undo()
			_expect("undo the soup fight: the bean and the yam in hand again, 9", w.practice.piece(4)["held"] == true and w.practice.piece(7)["held"] == true and w.practice.shield_now() == 9)
		"keep":
			w.fresh(["06P3", "06S2", "06S3", "06S4"])
			_expect("the keep cards, nothing done", w.practice.held() == ["06P3", "06S2", "06S3", "06S4"] and w.practice.shield_now() == 0)
		"soil_ask":
			w.buy_one("m1", "black_bean")
			var bean := _uid("black_bean", 1)
			w.ask("soil", bean)
			_expect("borrowed soil preview: the bean would count, nothing lapses", w.preview()["diff"]["gain"] == ["black_bean"] and int(w.preview()["lapse"]) == 0)
		"soil":
			w.confirm()
			_expect("borrowed soil on the bean: 3", w.practice.shield_now() == 3)
		"soil_swap":
			w.buy_one("m1", "honey_pomelo")
			w.ask("soil", _uid("honey_pomelo", 1))
			_expect("preview: the bean would lapse", int(w.preview()["lapse"]) == _uid("black_bean", 1) and w.report_text().contains(W.tx("pv_lapse") % [_uid("black_bean", 1), W.item_name("black_bean")]))
		"soil_swap_yes":
			w.confirm()
			_expect("only the last one counts: the pomelo, still 3", w.practice.shield_now() == 3 and R.kind_counts(w.practice.pouch(), "honey_pomelo") and not R.kind_counts(w.practice.pouch(), "black_bean"))
		"graft_ask":
			w.search_at("n2")
			_sel(3)
			var give := int(w.practice.event()["uids"][1])
			w.ask("graft", give, 3)
			_expect("graft preview: a fresh bean given up, the pear that was a gift would count, 6 → 9", w.preview()["diff"]["gain"] == ["mountain_pear"] and int(w.preview()["diff"]["shield_to"]) == 9)
		"graft":
			w.confirm()
			_expect("grafted: beans, pomelo, pear: 9", w.practice.shield_now() == 9)
		"transplant":
			w.search_at("o2")
			_expect("06P3: cabbage and mint from an ordinary point count, rice does not; four kinds, 12", w.practice.shield_now() == 12 and not R.kind_counts(w.practice.pouch(), "rice_sack") and R.plain_first(w.practice.record, 1) == ["cabbage", "mint_bundle"])
		"cap":
			w.search_at("n3")
			_expect("eight kinds counted, four kept: 12; the rest past four", w.practice.shield_now() == 12 and (w.practice.pouch()["over"] as Array).size() >= 3)
		"hand_ask":
			var dew := _uid("honeydew")
			_sel(dew)
			w.ask("hand", dew)
			_expect("hand-on preview: next chapter the honeydew alone, 3", int(w.preview()["next"]["shield"]) == 3)
		"hand":
			w.confirm()
			_expect("chapter 2, the honeydew handed on: 3", w.practice.chapter() == 2 and w.practice.shield_now() == 3)
		"entrust":
			_sel(_uid("honeydew"))
			w.do_sel("entrusted")
			_expect("entrusted: 0", w.practice.shield_now() == 0)
		"fight_mix":
			w.pick_scene("a1_mix")
			_expect("mix: the salve 45, then 12 more", int(w.fight_out["mix"]["got"]) == StatMath.from_float(12.0) and w.half == W.FIGHT)
		"fight_full":
			w.pick_scene("a1_mix_full")
			_expect("a heal at full Health first: not effective, the mix waits", w.report_text().contains(W.tx("fired_full") % "1.0") and int(w.fight_out["mix"]["t"]) == StatMath.from_float(6.0))
		"fight_soup":
			w.pick_scene("a1_soup")
			_expect("soup below half: 24", int(w.fight_out["soup"]["got"]) == StatMath.from_float(24.0))
		"fight_half":
			w.pick_scene("a1_soup_half")
			_expect("exactly half: nothing", (w.fight_out["soup"] as Dictionary).is_empty())
		"fight_lethal":
			w.pick_scene("a1_soup_lethal")
			_expect("lethal: the soup does nothing", String(w.fight_out["soup"]["act"]) == E.A_SOUP_DEAD)
		"eight":
			(w._right.get_parent() as ScrollContainer).scroll_vertical = 100000
			_expect("the eight ids: tested 8, diff empty", w.report_text().contains(W.tx("eight_diff") % [8, W.tx("none")]))
		"restart":
			w.restart()
			_expect("start over: the pouch half, nothing done", w.half == W.POUCH and (w.pouch_st["acts"] as Array).is_empty())
		"close_window":
			w.close_window()
			_expect("back closes the window", w.is_closed())


static func table() -> String:
	var parts: Array[String] = ["# P07-L2-11 采集与留籽演练 · A1 / A2 表", pool_table(), pouch_table(), source_table(),
		eat_table(), keep_table(), fight_table(), three_table()]
	return "\n\n".join(parts)


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func yes(b: bool) -> String:
	return "是" if b else "否"


static func pool_table() -> String:
	var c := PT.pool_check()
	var rows: Array[String] = ["## 真实采集池（标准节点规则）",
		"林地自有类别里的可种物：%s。真实规则下每次林地搜索每件有 1/4 机会改从普通池抽，其余作物只能这样出现在自然点。" % "、".join(
			(c["grove_plants"] as Array).map(func(x: Variant) -> String: return R.name_of(String(x)))),
		"", "|点|类型|脚本收获|可种|林地自有类别|普通池|生吃|可下锅|", "|---|---|---|---|---|---|---|---|"]
	for key in PT.ORDER:
		var pt := PT.point(key)
		if String(pt["kind"]) == PT.KIND_SHOP:
			continue
		for f in pt["finds"]:
			var id := String(f)
			var r: Dictionary = c["rows"][id]
			rows.append("|%s|%s|%s|%s|%s|%s|%s|%s|" % [key, SRC_TEXT[PT.source_of(key)], R.name_of(id), yes(bool(r["plant"])),
				yes(bool(r["kind"])), yes(bool(r["share"])), yes(R.is_edible(id)), yes(R.is_ingredient(id))])
	rows.append("")
	rows.append("每件都能在它那类点上出现：%s" % yes(bool(c["ok"])))
	return "\n".join(rows)


static func pouch_table() -> String:
	var rows: Array[String] = ["## 百草囊对照（开战时快照）", "|携带|种类|护盾|", "|---|---:|---:|"]
	var p := P.open()
	rows.append("|开局：自带%s、自带%s、赠送%s|%d|%d|" % [R.name_of("black_bean"), R.name_of("honey_pomelo"),
		R.name_of("mountain_pear"), p.pouch()["kinds"], p.shield_now()])
	for key in ["n2", "n3", "n4"]:
		p.search(key)
		var got: Array = (PT.point(key)["finds"] as Array).map(func(x: Variant) -> String: return R.name_of(String(x)))
		rows.append("|+ %s 的%s|%d|%d|" % [key, "、".join(got), p.pouch()["kinds"], p.shield_now()])
	return "\n".join(rows)


static func source_table() -> String:
	var p := P.open()
	p.search("o1")
	p.buy("m1", ["cabbage"])
	p.search("n1")
	var rows: Array[String] = ["## 每件来源与计入（开局 → 普通点 o1 → 商店买卷心菜 → 自然点 n1）", "|编号|物品|来源|在手|计入|原因|",
		"|---:|---|---|---|---|---|"]
	for r in p.piece_rows():
		rows.append("|%d|%s|%s|%s|%s|%s|" % [int(r["uid"]), R.name_of(String(r["id"])), SRC_TEXT.get(String(r["src"]), r["src"]),
			yes(bool(r["held"])), yes(bool(r["counts"])), WHY_TEXT.get(String(r["why"]), r["why"])])
	rows.append("")
	rows.append("下战护盾 %d" % p.shield_now())
	return "\n".join(rows)


static func eat_table() -> String:
	var rows: Array[String] = ["## 吃掉最后一份（n3 后吃掉唯一的%s；对照吃自带%s）" % [R.name_of("honeydew"), R.name_of("honey_pomelo")], "|路线|牌|下战护盾|留籽保留|尝鲜经验|",
		"|---|---|---:|---|---:|"]
	for route in ["eat_last", "eat_own"]:
		for v in P.VARIANTS:
			var p := P.run_route(route, v, {"cards": ["06P2", "06P4"]})
			var kept := R.kept(p.record, 1).map(func(x: Variant) -> String: return R.name_of(String(x))) if p.holds("06P2") else []
			rows.append("|%s|%s|%d|%s|%d|" % [route, VARIANT_TEXT[v], p.shield_now(), "、".join(kept) if not kept.is_empty() else "—",
				int(p.record["xp"])])
	var soup: Array[String] = ["", "## 熬汤与留籽（n3 后用%s、%s熬汤再开战）" % [R.name_of("mountain_yam"), R.name_of("honeydew")], "|牌|开战种类|护盾|留籽保留|汤回复|"
		, "|---|---:|---:|---|---:|"]
	for cards in [["06S1"], ["06S1", "06P2"]]:
		var p := P.open(cards)
		p.search("n3")
		var yam := 0
		var dew := 0
		for q in p.held_pieces():
			if String(q["id"]) == "mountain_yam":
				yam = int(q["uid"])
			if String(q["id"]) == "honeydew":
				dew = int(q["uid"])
		var f := p.fight({"soup": [yam, dew]})
		var row: Dictionary = p.record["fights"][0]
		soup.append("|%s|%d|%d|%s|%s|" % ["+".join(cards), int(row["kinds"]), int(row["shield"]),
			"、".join((row["kept"] as Array).map(func(x: Variant) -> String: return R.name_of(String(x)))) if not (row["kept"] as Array).is_empty() else "—",
			n(int((f["out"]["soup"] as Dictionary).get("got", 0)))])
	return "\n".join(rows + soup)


## A2: the four keep routes, no card / card held but not used / used (the card each route needs)
static func keep_table() -> String:
	var need := {"plain": "06P3", "natural": "06P3", "hand_on": "06S2", "soil": "06S3", "graft": "06S4"}
	var rows: Array[String] = ["## A2 给哪一种留位置（样本路线：o1 普通点 / n2 自然点 / n3 后章末移交 / m1 买黑豆借地 / n2 接枝留山梨）",
		"|路线|牌|持牌|章|下战护盾|计入种类|", "|---|---|---|---:|---:|---|"]
	for route in ["plain", "natural", "hand_on", "soil", "graft"]:
		for v in P.VARIANTS:
			var p := P.run_route(route, v, {"cards": [need[route]]})
			var kinds: Array = []
			for r in p.pouch()["rows"]:
				kinds.append(R.name_of(String(r["id"])))
			rows.append("|%s|%s|%s|%d|%d|%s|" % [route, need[route], VARIANT_TEXT[v], p.chapter(), p.shield_now(),
				"、".join(kinds) if not kinds.is_empty() else "—"])
	return "\n".join(rows)


static func fight_table() -> String:
	var rows: Array[String] = ["## A1 战斗（构造的 220 生命角色，真短剑、真伤药；构造对手）",
		"|场景|种类|持牌|护盾吸收|治疗（时刻·来源·量）|混种|熬汤|结束生命|", "|---|---:|---|---:|---|---:|---|---:|"]
	for s in F.SCENE_ORDER:
		var row := F.row_of(s)
		var out := F.play(s)
		var heals: Array[String] = []
		for h in out["heals"]:
			heals.append("%s·%s·%s" % [n(int(h["t"])), String(h["by"]), n(int(h["amount"]))])
		var soup := "—"
		if not (out["soup"] as Dictionary).is_empty():
			soup = "+%s" % n(int(out["soup"]["got"])) if String(out["soup"]["act"]) == E.A_SOUP else "致死无效"
		rows.append("|%s|%d|%s|%s|%s|%s|%s|%s|" % [s, int(row.get("kinds", 0)), "+".join(row.get("held", [])) if not (row.get("held", []) as Array).is_empty() else "—",
			n(F.shield_total(out)), "；".join(heals) if not heals.is_empty() else "—",
			n(int((out["mix"] as Dictionary).get("got", 0))), soup, n(int(out["my_hp"]))])
	return "\n".join(rows)


static func three_table() -> String:
	var e := C.eight_ids(true)
	var rows: Array[String] = ["## 八个 ID：无牌 / 持牌未用 / 使用", "|牌|指标|未用场景 无牌|持牌未用|使用场景 无牌|使用|",
		"|---|---|---:|---:|---:|---:|"]
	for r in e["rows"]:
		var m := String(r["metric"])
		var f := func(v: int) -> String: return n(v) if m == "hp" else str(v)
		rows.append("|%s|%s|%s|%s|%s|%s|" % [r["card"], METRIC_TEXT[m], f.call(int(r["none_unused"])), f.call(int(r["held_unused"])),
			f.call(int(r["none_used"])), f.call(int(r["used"]))])
	rows.append("")
	rows.append("应测 %s · 实测 %s · 差集 %s" % [",".join(e["expected"]), ",".join(e["tested"]), "空" if (e["diff"] as Array).is_empty() else ",".join(e["diff"])])
	return "\n".join(rows)
