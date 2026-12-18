## MOD-267 合成判定对照表（真配方、真道具库、真神表）：
##     godot --headless --path . --script res://tools/mod_267_fusion_verdict.gd -- --table
## 退出 0 = 表写完了，每行判定和原解析一致、交换左右结论一样，且道具库条数、物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_267/mod267_fusion_verdict.gd")
const T := preload("res://tests/run/test_mod_267_fusion_verdict.gd")
const B := preload("res://tests/run/test_blessed_fusion_312.gd")
const SEED := 20262670

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原解析 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _o(o: Dictionary) -> String:
	if o.is_empty():
		return "（空）"
	var s := "%s · %s" % [o["status"], o["output_id"] if String(o["output_id"]) != "" else "—"]
	if String(o.get("reason", "")) != "":
		s += " · " + String(o["reason"])
	return s


static func _f(v: Variant) -> String:
	return String(v) if String(v) != "" else "—"


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var s := B._run()
	var n0 := s.items.size()
	var rows: Array[String] = ["| 两件 | 当前信仰 | 原解析 | 结论码 | 成品 | 留 | 丢 | 依据 | 警告 | 换左右一样 |", "|---|---|---|---|---|---|---|---|---|---|"]
	var cases := [[&"knife", &"knife", &""], [&"knife_brute", &"knife", &""], [&"knife_brute", &"knife_brute", &""],
		[&"cleaver_brute", &"beast_fang_nature", &""], [&"cleaver_brute", &"beast_fang_nature", &"earth"],
		[&"cleaver_brute", &"beast_fang_nature", &"brute"], [&"cleaver_brute", &"beast_fang_nature", &"nature"],
		[&"shortbow", &"antler_nature", &""], [&"knife_brute", &"knife_sun", &"brute"], [&"knife", &"smoked_fish", &""]]
	for c in cases:
		var v := T.ex(s, c[0], c[1], c[2])
		var w := T.ex(s, c[1], c[0], c[2])
		var o := T.orig(s, c[0], c[1], c[2])
		var swap: bool = T.brief(v) == T.brief(w) and v["sig"] == w["sig"]
		var agree: bool = o.is_empty() == (v["code"] == Q.NO_RECIPE) and (o.is_empty() or o["output_id"] == v["output_id"])
		all_ok = all_ok and swap and agree
		rows.append("| %s + %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [c[0], c[1], _f(c[2]), _o(o), v["code"], _f(v["output_id"]),
			_f(v["kept_faith"]), _f(v["dropped_faith"]), v["pick_by"], ", ".join(v["warnings"]) if not (v["warnings"] as Array).is_empty() else "—", "是" if swap else "否"])
	var r := (CraftingModule.of(s).recipes as Array).filter(func(x): return (x as RecipeDef).id == &"fuse_twin_blades")
	var bogus := (r[0] as RecipeDef).duplicate() as RecipeDef
	bogus.output = &"no_such_output"
	var miss := Q.explain([bogus], s.items.get_def(&"knife"), s.items.get_def(&"knife"), s.items, T.faiths(s))
	var unk := Q.explain(CraftingModule.of(s).recipes, s.items.get_def(&"knife_brute"), s.items.get_def(&"knife"), s.items, [])
	var none := Q.explain(CraftingModule.of(s).recipes, null, s.items.get_def(&"knife"), s.items, T.faiths(s))
	rows.append_array(["", "| 构造 | 原解析 | 结论码 |", "|---|---|---|",
		"| 配方成品改成库里没有的 id | %s | %s |" % [_o(FusionResolve.resolve([bogus], s.items.get_def(&"knife"), s.items.get_def(&"knife"), s.items, T.faiths(s))), miss["code"]],
		"| 神表给空（赐福匕首查不到来源神） | %s | %s |" % [_o(FusionResolve.resolve(CraftingModule.of(s).recipes, s.items.get_def(&"knife_brute"), s.items.get_def(&"knife"), s.items, [])), unk["code"]],
		"| 少一件 | %s | %s |" % [_o(FusionResolve.resolve(CraftingModule.of(s).recipes, null, s.items.get_def(&"knife"), s.items, T.faiths(s))), none["code"]]])
	var a := B._put(s, &"cleaver_brute", Vector2i(0, 0))
	var b := B._put(s, &"beast_fang_nature", Vector2i(2, 0))
	s.selected_faith = &"brute"
	var shown := Q.for_run(s, a.def, b.def)
	s.selected_faith = &"nature"
	var c2 := Q.check(shown, Q.for_run(s, a.def, b.def))
	rows.append_array(["", "| 预览后改信（棋盘上蛮神切肉刀 + 自然神兽牙） | 预览 | 确认时 | 变了的项 |", "|---|---|---|---|",
		"| 蛮神 → 自然神 | %s（留 %s） | %s（留 %s） | %s |" % [shown["output_id"], shown["kept_faith"], (c2["now"] as Dictionary)["output_id"],
			(c2["now"] as Dictionary)["kept_faith"], ", ".join(c2["changed"])]])
	all_ok = all_ok and s.items.size() == n0
	rows.append_array(["", "道具库 %d 条 → %d 条；局内记下的配方 %d 条。" % [n0, s.items.size(), s.lore.recipes.size()]])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
