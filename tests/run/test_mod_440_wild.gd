## MOD-440：同一批通用实物在普通与魔兽棋盘的定义选择、附加来源、邻接；实战首次命中；交换编译先后
extends RefCounted

const X := preload("res://core/run/mod_440/mod440_wild.gd")


static func _all(t: TestCase, res: Dictionary, prefix: String) -> void:
	for c: Dictionary in res["checks"]:
		if String(c["id"]).begins_with(prefix):
			t.check(bool(c["ok"]), "%s  got=%s want=%s" % [c["id"], c["got"], c["want"]])


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod440Config.from({})).has("checks"), "缺省开")
	t.eq(String(X.look(Mod440Config.from({"combat.wild_profile_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod440Config.from({"combat.wild_profile_detail": []})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod440Config.from({"combat.wild_profile_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod440Run.restore(JSON.parse_string(JSON.stringify(Mod440Run.save(c)))).why(), "off", "存读回")


static func run_faces(t: TestCase) -> void:
	t.begin("按 UID：双定义选对面、缺 wild 回落普通面、applies 与 wild_applies 分侧、邻接只在普通侧")
	var res := X.run_all()
	_all(t, res, "normal.")
	_all(t, res, "wild.")
	_all(t, res, "board.")
	_all(t, res, "loads.")
	var w: Dictionary = res["wild"]
	t.eq(w["mod440_no_wild"]["face"], "combat", "缺 wild：魔兽侧仍用普通面")
	t.eq((w["mod440_no_wild"]["attached"] as Array).size(), 1, "缺 wild 但写了 wild_applies：魔兽侧照挂")
	t.eq((w["mod440_giver"]["attached"] as Array).size(), 0, "仅普通侧有附加：魔兽侧不挂")
	t.eq(w["mod440_dual"]["linked"], [], "魔兽侧无邻接")


static func run_order(t: TestCase) -> void:
	t.begin("交换编译先后：结果相同；先前副本与原定义不变；附加规则每次各自复制")
	var res := X.run_all()
	_all(t, res, "swap.")
	_all(t, res, "earlier_copy.")
	_all(t, res, "def.")
	_all(t, res, "attached.")


static func run_fight(t: TestCase) -> void:
	t.begin("实战首次命中：伤害与随后施加的状态按选用的一面")
	var res := X.run_all()
	_all(t, res, "fight.")
