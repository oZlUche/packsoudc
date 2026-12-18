## MOD-73 负重移动只读持牌接口的对照表（L2-10 负重演练真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_73_load_view.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const V := preload("res://core/run/mod_73/mod73_load_view.gd")
const T := preload("res://tests/run/test_mod_73_load_view.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const SEED := 20261773
const ALL4 := ["03P1", "03P2", "03S1", "03S2"]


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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _cards(p: P07BrutusLoadPractice) -> String:
	return "·".join(p.held())


static func table() -> String:
	var off := Mod20Config.from({"load.light": false, "load.dash": false, "guard.shield": false})
	var lines: Array[String] = ["## 三处观察（关轻装、疾走、开场盾；负重 32 / 64）", "", "| 时点 | 真持牌槽 | 存档持牌 | 有效视图 | 结果 |", "|---|---|---|---|---|"]
	var p := P.open(ALL4, {"carry": T.kit(32)})
	var mid: Array = []
	var peek := func() -> int:
		mid.append(p.held().size())
		return 0
	Mod20Move._with(p, off, peek)
	lines.append("| 对照：MOD-20 `_with` 调用中 | %d 张 | %s | — | 槽被临时换掉 |" % [int(mid[0]), _cards(P.restore(p.to_dict()))])
	var q := V.look(p, 1, off, {"s2": true})
	lines.append("| 报价 | %s | %s | %s | 时 %d、费 %d、off %s |" % [_cards(p), _cards(P.restore(p.to_dict())), "·".join(V.held(p, off)),
		int(q["time"]), int(q["fee"]), JSON.stringify(q.get("off", {}))])
	var g0 := p.gold()
	var s := V.step_to(p, 1, off, {"s2": true})
	lines.append("| 扣费 | %s | %s | %s | 走了 %s、扣 %d 金 |" % [_cards(p), _cards(P.restore(p.to_dict())), "·".join(V.held(p, off)),
		str(s["made"]), g0 - p.gold()])
	V.step_to(p, 2, off)
	var f: Dictionary = (p.record["fights"] as Array)[0]
	lines.append("| 入战 | %s | %s | %s | 负重 %d、盾 %d |" % [_cards(p), _cards(P.restore(p.to_dict())), "·".join(V.held(p, off)),
		int(f["weight"]), int(f["shield"])])
	lines.append_array(["", "## 入战时 03P1 开场盾（容量 64）", "", "| 负重 | 货 | 全开 | 关盾 |", "|---|---|---|---|"])
	for w in [31, 32, 51, 52]:
		var cells: Array = []
		for raw in [{}, {"guard.shield": false}]:
			var c := Mod20Config.from(raw)
			var x := P.open(ALL4, {"carry": T.kit(w)})
			V.step_to(x, 1, c)
			V.step_to(x, 2, c)
			cells.append(int((x.record["fights"] as Array)[0]["shield"]))
		lines.append("| %d | %s | %d | %d |" % [w, "、".join(T.kit(w)), int(cells[0]), int(cells[1])])
	lines.append_array(["", "## 轻装存次、疾走与超载付费（先走 4、5、9 存一次，再看 9 → 8）", "",
		"| 情形 | 配置 | 请求 | 能否走 | 时 | 费 | 存次结果 | 疾走 | 超载付费 | 存次 / 已用 |", "|---|---|---|---|---|---|---|---|---|---|"])
	for row in [[31, {}, {"s2": true}], [31, {"load.dash": false}, {"s2": true}], [31, {"load.light": false}, {}], [32, {}, {"s2": true}],
			[32, {}, {}]]:
		var c := Mod20Config.from(row[1])
		var x := P.open(ALL4, {"carry": T.kit(int(row[0]))})
		for id in [4, 5, 9]:
			V.step_to(x, id, Mod20Config.from({}))
		var b := V.step_to(x, 8, c, row[2])
		lines.append("| 负重 %d | %s | %s | %s | %d | %d | %s | %s | %s | %d / %d |" % [int(row[0]), JSON.stringify(row[1]), JSON.stringify(row[2]),
			"是" if bool(b["made"]) else String(b["why"]), int(b["time"]), int(b["fee"]), "兑现" if String(b["p2"]["why"]) == "" else String(b["p2"]["why"]), String(b["s2"].get("why", "")),
			String(b["s1"].get("why", "")), int(x.p2()["stored"]), int(x.p2()["used"])])
	for w in [R.hard_cap(64), R.hard_cap(64) + 1]:
		var x := P.open(ALL4, {"carry": T.kit(w)})
		var g := x.gold()
		var b := V.step_to(x, 1, Mod20Config.from({}), {"s1": true})
		lines.append("| 负重 %d（硬上限 %d） | {} | {\"s1\":true} | %s | %d | %d | %s | — | %s | 扣 %d 金 |" % [w, R.hard_cap(64),
			"是" if bool(b["made"]) else String(b["why"]), int(b["time"]), int(b["fee"]), String(b.get("p2", {}).get("why", "")),
			String(b.get("s1", {}).get("why", "")), g - x.gold()])
	return "\n".join(lines)
