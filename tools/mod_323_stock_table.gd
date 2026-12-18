extends SceneTree
## MOD-323 首批进货清单：几家真店（普通、写死的货架带同名和缺定义、满盘金银让位），分开列抽中、摆入、丢掉、让出和最后的清单，
## 并和真店逐件比。只读（真店开在临时节点上，不进任何存档）。
##     godot --headless --path . --script res://tools/mod_323_stock_table.gd -- <out.md>
const P := preload("res://core/run/mod_323/mod323_shop_stock.gd")
const T := preload("res://tests/run/test_mod_323_shop_stock.gd")

var _lines: Array[String] = []
var _bad := 0


func _shop(title: String, s: int, econ: EconomyRules, content: Dictionary, depth: float) -> void:
	var r := T._real(s, econ, T._items(), content, depth)
	var p: Dictionary = r[0]
	var same := (r[2] as Dictionary).is_empty()
	_bad += 0 if same and r[3] else 1
	_lines.append("## %s（种子 %d）" % [title, s])
	_lines.append("")
	_lines.append("要 %d 件，池 %d 件，差 %d 件；缺定义 %s" % [p["asked"], p["pool"], p["short"], JSON.stringify(p["missing"])])
	_lines.append("")
	_lines.append("抽中：" + ", ".join((p["drawn"] as Array).map(func(d): return "%d %s（%s，%d 格）" % [d["k"], d["id"], d["src"], d["area"]])))
	_lines.append("")
	_lines.append("摆入顺序：" + ", ".join((p["placed"] as Array).map(func(row): return "%d %s@%s" % [row["k"], row["id"], row["cell"]])))
	_lines.append("")
	_lines.append("丢掉：%s；金银：%s；让出：%s" % [JSON.stringify(p["dropped"]), JSON.stringify(p["gold"]), JSON.stringify(p["yielded"])])
	_lines.append("")
	_lines.append("| 最后清单 | 格 | 朝向 | 计价基准 | 售价 |")
	_lines.append("|---|---|---|---|---|")
	for row in p["final"]:
		_lines.append("| %s | %s | %d | %d | %d |" % [row["id"], row["cell"], row["rot"], row["basis"], row["price"]])
	_lines.append("")
	_lines.append("和真店逐件比：%s；核对不占正式编号：%s" % ["一样" if same else JSON.stringify(r[2]), "是" if r[3] else "否"])
	_lines.append("")


func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	_lines.append_array(["# MOD-323 首批进货清单", ""])
	var econ := T._econ()
	econ.shop_bag_slot_chance = 1.0
	econ.bullion_slot_chance = 1.0
	_shop("普通店：包和金银都上", 7, econ, {}, 0.5)
	_shop("写死的货架：同名三件、一条缺定义", 3, T._econ(), {ShopSession.FIXED_KEY: ["knife", "knife", "no_such_item_mod323", "longsword", "knife"]}, 0.0)
	var full := T._econ()
	full.shop_stock = 60
	full.bullion_slot_chance = 1.0
	for s in range(1, 31):
		var p := P.plan(T._node(s), full, T._items(), 0.5, T._pool())
		if p["gold"].get("how") == "room":
			_shop("满盘：普通货摆不下、金银让位", s, full, {}, 0.5)
			break
	_lines.append("对不上 %d 家。" % _bad)
	var text := "\n".join(_lines) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(1 if _bad > 0 else 0)
