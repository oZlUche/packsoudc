## MOD-209：初次领取起始包与包架实收对照（真实 MetaState / BagRack；原 grant_starting_bags 对照，合成标识与清单）。
##
##     godot --headless --path . --script res://tools/mod_209_bag_grant.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_209_grant.gd")
const P := preload("res://core/run/mod_209/mod209_grant.gd")


func _uids(m: MetaState) -> String:
	return ",".join(m.rack.items().map(func(x: ItemInstance) -> String: return str(x.uid)))


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._c()
	var d := T._defs(c)
	var out: Array[String] = ["# MOD-209 初次领取起始包（本层 Mod209Grant.grant vs 原 MetaState.grant_starting_bags，同一份新档）", "",
		"包 A = %s，包 B = %s，非包 = %s；每格两份新档各跑一次。" % [d["bag_a"], d["bag_b"], d["not_bag"]], "",
		"| 情形 | 本层结果 | 本层包架 UID | 本层已领 | 原入口包架 UID | 原入口已领 | 包架、UID 计数、已领与原一致 |", "|---|---|---|---|---|---|---|"]
	var cases := [["A×2 + B", [d["bag_a"], d["bag_a"], d["bag_b"]], 0, {}], ["A + 缺定义 + 非包", [d["bag_a"], "mod209_no_such_bag", d["not_bag"]], 0, {}],
		["缺定义 + 非包（发不了）", ["mod209_no_such_bag", d["not_bag"]], 0, {}], ["包架只收 2（副本插不全）", [d["bag_a"], d["bag_a"], d["bag_b"]], 2, {}],
		["真包架插 1 只后失败", [d["bag_a"], d["bag_a"], d["bag_b"]], 0, {"fail_after": 1}]]
	for cs in cases:
		var a := T._meta(c)
		var b := T._meta(c)
		if int(cs[2]) > 0:
			a.rack.capacity = int(cs[2])
			b.rack.capacity = int(cs[2])
		var r := P.grant(a, c.items, Mod209Config.from({}), P.new_book(), &"mod209_t", cs[1], "g1", cs[3])
		b.grant_starting_bags(T._ref(&"mod209_t", cs[1]), c.items)
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [cs[0], String(r["why"]) if String(r["why"]) != "" else "发 %d 只" % int(r["receipt"]["given"]),
			_uids(a) if _uids(a) != "" else "—", "是" if a.bag_grants.has(&"mod209_t") else "否", _uids(b) if _uids(b) != "" else "—",
			"是" if b.bag_grants.has(&"mod209_t") else "否", "一样" if T._m(a) == T._m(b) else "不同"])
	out.append_array(["", "差异都在「没发全」的三格（最后一格的失败是测试注入，原入口没有注入照常发完）：原入口先记已领再发，插不进的丢掉、资格已耗；本层整批成功才记，插不全不发或退回，资格留着。"])
	var text := "\n".join(out) + "\n"
	if path != "":
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print(text)
	quit(0)
