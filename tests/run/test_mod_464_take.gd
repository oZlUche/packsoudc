## MOD-464：批量拾取时首选与备用容器的分流；原 transfer_all_prefer 照跑，按 UID 重建去向与手算对照
extends RefCounted

const X := preload("res://core/run/mod_464/mod464_take.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod464Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod464Config.from({"loot.take_prefer_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod464Config.from({"loot.take_prefer_detail": "1"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod464Config.from({"loot.take_prefer_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod464Run.restore(JSON.parse_string(JSON.stringify(Mod464Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("首选仅容一件、筛标签、备用已满、两边都拒、包与散件混排、无首选")
	var res := X.run_all()
	var by := {}
	for r: Dictionary in res["rows"]:
		t.check(bool(r["ok"]), "%s：res %s got %s want %s" % [r["name"], r["res"], r["got"], r["want"]])
		t.check(bool(r["unique"]) and int(r["lost"]) == 0, "%s：每件只在一个容器里，没有丢" % r["name"])
		by[r["name"]] = r
	t.eq(by["首选仅容一件"]["res"], {"board": 1, "storage": 3}, "首选仅容一件：1 / 3")
	t.eq(by["首选筛标签"]["got"]["board"], ["W1", "W2"], "首选只收带标签的")
	t.eq(by["备用已满"]["res"], {"board": 1, "storage": 0}, "备用已满：放不下的留在来源")
	t.eq(by["两边都拒"]["got"]["remain"], ["A", "B"], "两边都拒：全留在来源")
	var mix: Dictionary = by["带内容的包和散件混排"]
	t.eq(mix["first_dot_before"], false, "拾取前首选（要包、没有包）放不下单格")
	t.eq(mix["got"]["board"], ["L2", "P", "p2"], "包先进首选，再按占格数放进两件横两格")
	t.eq(mix["res"], {"board": 3, "storage": 2}, "包与包上的东西各算一件")
	t.eq(by["无首选"]["res"], {"board": 0, "storage": 2}, "无首选：全进备用")
	var ag: Dictionary = res["again"]
	t.check(bool(ag["ok"]), "再次拾取：%s" % [ag["res"]])
	t.eq(ag["res"], {"board": 0, "storage": 1}, "再次拾取只数这一次新搬的")
