## MOD-484：物品自带和套装解锁的掉落效果次序；原 SetTracker / RunState._loot_context 照跑，独立排来源、用不交换的掉落修改核终值
extends RefCounted

const X := preload("res://core/run/mod_484/mod484_order.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod484Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod484Config.from({"loot.scope_order_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod484Config.from({"loot.scope_order_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod484Config.from({"loot.scope_order_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod484Run.restore(JSON.parse_string(JSON.stringify(Mod484Run.save(c)))).why(), "off", "存读回")


static func _last(r: Dictionary) -> Dictionary:
	return (r["rows"] as Array)[-1]["got"]


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：物品 / 套装 / 合并 / 地图四路来源、终值与连续查询都与独立计算一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(_last(by["放入次序与 UID 相反"])["all"], ["ia", "ib", "shared", "ix", "a1a"], "按 UID 升序，不按放入次序；后接套装")
	var two: Dictionary = by["两套同时跨档"]
	t.eq((two["rows"] as Array)[-2]["got"]["sets"], [], "批量中途：物品已在、套装还是批量前")
	t.eq((two["rows"] as Array)[-2]["got"]["items"], ["ia", "ia", "ib", "ib"], "批量中途物品自带照读当前盘")
	t.eq(_last(two)["sets"], ["a3a", "a3b", "a1a", "b2a", "shared"], "套装按编号、档位按表序 [3, 1]、档内按顺序；地图效果不混入")
	t.eq(_last(two)["map"], ["ib_o", "ib_o", "a3o"], "地图作用域只取地图效果")
	t.eq(_last(by["同一效果两个来源"])["all"], ["shared", "ix", "ib", "ib", "b2a", "shared"], "同一资源挂在物品和套装上：两处各算一次")
	t.eq(_last(by["单件未成套"])["all"], ["ib"], "单件未成套：只有物品自带")
	t.eq((by["撤档"]["rows"] as Array).map(func(x: Dictionary) -> Array: return x["got"]["sets"]),
		[[], ["a1a"], ["a1a"], ["a3a", "a3b", "a1a"], ["a1a"], ["a1a"], []], "撤档：三件 → 两件退回 1 档 → 清空")
	t.eq(_last(by["地面物"])["all"], ["ia", "a1a"], "地上的不算")
	t.eq(_last(by["作包用的"])["all"], ["pack", "baga", "ia", "a1a"], "作包用的包自带效果照算，套装件数不算包")
	t.eq((by["空追踪器"]["rows"] as Array).map(func(x: Dictionary) -> int: return (x["got"]["all"] as Array).size()), [0, 0, 2, 0, 0], "未绑定 / 解绑后为空")
	t.eq(_last(by["无套装库"])["all"], ["ia", "ib", "ib"], "无套装库：只有物品自带")
	t.eq(int(by["两套同时跨档"]["reuse"]), 18, "同一上下文施两次会翻倍（原入口每次新建，所以不累积）")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
