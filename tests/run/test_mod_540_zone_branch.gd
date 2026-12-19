## MOD-540：高危区岔出候选、收尾吸收与作废，作废区遗留的保护标记及其影响（与只摘标记的副本对照）
extends RefCounted

const X := preload("res://core/run/mod_540/mod540_zone.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod540Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod540Config.from({"map.zone_branch_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod540Config.from({"map.zone_branch_detail": "x"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod540Config.from({"map.zone_branch_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod540Run.restore(JSON.parse_string(JSON.stringify(Mod540Run.save(c)))).why(), "off", "存读回")
	t.check(X.look().has("rows"), "开时出明细")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：岔出候选、试连次序、收尾结果与原方法一致；遗留标记与副本对照")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(by["路线禁生"]["spawn"]["why"], {"路线禁生": 1}, "搜索路线不岔")
	t.check((by["路线禁生"]["spawn"]["options"] as Array).all(func(o: Array) -> bool: return int(o[2]) == 1), "候选只来自允许的路线")
	t.eq(by["路线额度已满"]["spawn"]["why"], {"路线额度已满": 1}, "片数已满的路线不岔")
	t.eq(by["入口和终点排除"]["spawn"]["why"], {"锚点是出生点": 1, "锚点是路线尽头": 1}, "出生点与尽头不当锚点")
	t.check(not (by["入口和终点排除"]["spawn"]["options"] as Array).any(func(o: Array) -> bool: return int(o[1]) == 208), "出生点 208 不当首点")
	var ns: Dictionary = by["首点没有第二步"]["spawn"]
	t.eq(ns["options"], [], "唯一的首点旁边没有第二个空点")
	t.check(not bool(ns["made"]), "没岔出")
	var cx: Dictionary = by["首边冲突换选"]["spawn"]
	t.check(int(cx["failed"]) >= 1 and bool(cx["made"]), "第一次试连撞交叉，换下一个岔出")
	var ab: Dictionary = by["吸收锚点才达下限"]["finalize"]
	t.eq(String(ab["rows"][0]["out"]), "吸收锚点才够", "两点区吸收锚点成三点")
	var op: Dictionary = by["可选区作废"]
	t.eq(String(op["finalize"]["rows"][1]["out"]), "作废（锚点是出生点）", "锚点是出生点 → 作废")
	t.eq([int(op["finalize"]["missing"]), int(op["finalize"]["skipped"])], [0, 1], "可选的：跳过 1")
	t.eq(op["leftover"], ["207:208", "208:209"], "作废区的岔出边和生长边标记都还在")
	var rq: Dictionary = by["必需区不足"]["finalize"]
	t.eq([int(rq["missing"]), int(rq["skipped"])], [1, 0], "必需的：缺 1")
	var sa: Dictionary = by["同锚两区：后者作废，岔出边成了前者的口"]
	t.eq(String(sa["effects"][0]["class"]), "存活区边界", "遗留的岔出边挨着存活区")
	t.check(bool(sa["effects"][0]["is_gate"]), "被隔离强制留成口")
	t.eq(String(sa["compare"]["first"]), "隔离后的口", "副本摘标记后口不同")
	t.eq(sa["gates"], [{1: [206]}, {1: [204]}], "原图 206，副本 204")


static func run_real(t: TestCase) -> void:
	t.begin("实图：岔出与收尾逐次重放一致；遗留标记改变拆弧的随机流")
	var r := X.real(5353)
	t.eq(r["bad"], [], "5353 一致")
	var row: Dictionary = r["rows"][0]
	t.eq(row["leftover"], ["47:48"], "作废区留下一条同环边标记")
	t.eq(String(row["effects"][0]["class"]), "区外同环边", "挨着区外")
	t.eq(String(row["compare"]["first"]), "拆弧后的边", "副本到拆弧才分叉")
	t.check(not bool(r["final"]["types"]), "成图点类型也不同")
	var l := X.real(5304, "large")
	t.eq(l["bad"], [], "5304 large 12 次尝试一致")
	t.eq(l["rows"][6]["leftover"], ["93:94"], "第 7 次：吸收锚点后仍不足而作废")
	t.eq(l["attempts"], [12, 12], "两份出图次数相同")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
