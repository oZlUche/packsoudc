## P07-L2-11 the gardener's "eat it or keep it" practice (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_gardener_seed.gd -- --table
##                                                                                <- the tables (markdown) on stdout
## Samples: [P07GardenerSeedPractice] (sample points with scripted finds that the real standard search rules can give,
## the real plantable tag and raw-eating rule, constructed prices and starting pieces, cooking on the road as a sample)
## and [P07GardenerSeedFight] (a constructed gardener with a real shortsword and salve, a constructed foe). Exit 0 =
## the tables were written; the uid counter, the global random stream and user:// are checked at the end.
extends CliTool

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")
const C := preload("res://core/run/faith/p07_gardener_seed_check.gd")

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


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		printerr("usage: -- --table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	print(table())
	var clean := randi() == want and ItemInstance._next_uid == uid0 and user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if clean else "有变", "不变" if ItemInstance._next_uid == uid0 else "有变",
		"不变" if user_files() == files else "有变"])
	finish(0 if clean else 1)


static func table() -> String:
	var parts: Array[String] = ["# P07-L2-11 采集与留籽演练 · A1 表", pool_table(), pouch_table(), source_table(),
		eat_table(), fight_table(), three_table()]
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
	p.buy("s1", ["cabbage"])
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
