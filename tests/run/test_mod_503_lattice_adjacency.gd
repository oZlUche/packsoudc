## MOD-503：格阵禁邻规则与实际改型；独立按无序类型对扫边表、同种子重放改型，与 _enforce_adjacency 和最终校验对照
extends RefCounted

const X := preload("res://core/run/mod_503/mod503_adjacency.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod503Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod503Config.from({"map.adjacency_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod503Config.from({"map.adjacency_detail": 0})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod503Config.from({"map.adjacency_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod503Run.restore(JSON.parse_string(JSON.stringify(Mod503Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：改型、随机消耗、残留边与最终校验和独立重放一致；存读不变")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		t.check(bool(r["reload_same"]), "%s 存读后类型与校验不变" % r["name"])
		by[r["name"]] = r
	t.eq(by["同型相邻"]["residual"], [], "同型相邻：解决")
	t.check(bool(by["同型相邻"]["valid"]), "同型相邻：校验通过")
	t.eq(by["禁邻对反写"]["conflicts"], [[1, 2], [3, 4]], "反写的禁邻对两个方向都认")
	t.eq(by["禁邻对反写"]["residual"], [], "反写：都解决")
	t.eq(by["两端固定"]["residual"], [[1, 2]], "两端固定：残留")
	t.check(not bool(by["两端固定"]["valid"]), "两端固定：分配结束但校验不过")
	t.eq(String(by["终点端固定改起点"]["after"][2]), "elite", "终点端固定：终点不动")
	t.check(String(by["终点端固定改起点"]["after"][1]) != "elite", "改的是起点端")
	t.eq(String(by["只有一个合法替代"]["after"][2]), "random", "唯一合法替代 random")
	var all: Dictionary = by["所有替代仍冲突"]
	t.eq(all["residual"], [[1, 2]], "所有替代仍冲突：残留")
	t.eq(String(all["after"][2]), String((all["steps"][0]["tried"] as Array).back()), "停在最后试的候选上，不还原")
	t.check(not bool(all["valid"]), "校验不过")
	t.eq(by["连续相邻链"]["residual"], [], "连续相邻链：一轮解决")
	t.eq(by["连续相邻链"]["quota_after"], {"1:elite": 2, "2:shop": 1}, "链：精英与商店各少了")
	var one: Dictionary = by["单向边只查顺向邻居"]
	t.eq(int(one["rounds"]), 3, "单向边：三轮都改同一点")
	t.eq(one["residual"], [[1, 2]], "单向边：残留")
	var q: Dictionary = by["改型后配额不足"]
	t.eq(q["residual"], [], "配额不足例：禁邻解决")
	t.check(not bool(q["valid"]), "但配额校验不过")
	t.eq(q["fails"].size(), 1, "只报一层配额")


static func run_real(t: TestCase) -> void:
	t.begin("正式沙漏图：固定点类型对，生成后无禁邻残留；注入同型精英后重放一致")
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], "种子 %d" % r["seed"])
		t.eq(r["gen_residual"], [], "种子 %d 生成后无残留" % r["seed"])
		t.check(bool(r["gen_valid"]), "种子 %d 生成后校验通过" % r["seed"])
		t.eq((r["injected"] as Array).size(), 4, "注入两对")
		t.eq(r["residual"], [], "注入后解决")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
