## MOD-482：换盘时套装进度与刷新通知；原 SetTracker 照跑，独立算件数 / 档位 / 该不该通知，逐次对照通知里读到的进度
extends RefCounted

const X := preload("res://core/run/mod_482/mod482_sets.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod482Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod482Config.from({"sets.progress_notice_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod482Config.from({"sets.progress_notice_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod482Config.from({"sets.progress_notice_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod482Run.restore(JSON.parse_string(JSON.stringify(Mod482Run.save(c)))).why(), "off", "存读回")


static func _got(r: Dictionary) -> Array:
	return (r["rows"] as Array).map(func(x: Dictionary) -> int: return (x["got"] as Array).size())


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：通知次数与通知里的进度、每步读数都与独立计算一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	var same: Dictionary = by["同定义多件"]
	t.eq((same["rows"] as Array)[-1]["now"]["m482_b"], [3, -1, true], "按实例：三件 b 都算，满两档")
	t.eq((same["rows"] as Array)[-1]["now"]["m482_a"], [1, 2, false], "不同定义：两件 a1 只算一件")
	t.eq(_got(same), [0, 1, 1, 1, 0, 1], "第二件同定义 a 没有通知（件数没变）")
	var bag: Dictionary = by["包和地面物"]
	t.eq(_got(bag), [0, 0, 0, 1, 0], "作包用的套装包、地上的套装件都不算、不通知；棋盘上放一件才通知")
	var order: Dictionary = by["乱序档位"]
	t.eq((order["rows"] as Array).map(func(x: Dictionary) -> Array: return x["now"]["m482_a"]),
		[[0, 2, false], [1, 2, false], [2, 4, true], [3, 4, true], [4, -1, true]], "档位 [4, 2]：下一档取最小的未达档")
	var cut: Dictionary = by["跨档撤件"]
	t.eq(_got(cut), [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0], "批量放四件 / 撤两件各只在末尾通知一次；撤一放一回到原数不通知")
	t.eq((cut["rows"] as Array)[5]["now"]["m482_a"], [0, 2, false], "批量中途读数还是批量前的")
	t.eq((cut["rows"] as Array)[10]["now"]["m482_a"], [2, 4, true], "跨档撤到 2：仍在 2 档")
	var none: Dictionary = by["无定义"]
	t.eq((none["rows"] as Array)[1]["now"]["m482_none"], [1, -1, false], "无定义：照计件数，没有下一档、不激活")
	t.eq(_got(none), [0, 1, 0, 1], "无套装的件不通知")
	var swap: Dictionary = by["同计数换盘"]
	t.eq(_got(swap), [0, 1, 1, 0, 0, 0, 0], "换到同件数的另一块盘：不通知")
	t.eq(swap["conn"], {"A": true, "B": false}, "只连着当前盘")
	var off: Dictionary = by["解绑"]
	t.eq(_got(off), [0, 1, 1, 1, 0, 0], "解绑发一次清零通知；解绑后改旧盘、再解绑都不通知")
	t.eq(off["conn"], {"A": false, "B": false}, "解绑后两块盘都断开")
	var re: Dictionary = by["反复绑定"]
	t.eq(_got(re), [0, 0, 0, 0, 0, 0, 0, 0, 1, 1], "反复绑定后旧盘 A 的变化不通知，新盘 B 每次件数变都通知")
	t.eq(re["conn"], {"A": false, "B": true}, "只连着最后绑定的 B")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
