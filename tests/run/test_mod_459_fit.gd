## MOD-459：批量购入前的容量试算与实放件数；原 room_for 与独立逐件扫描、原 try_add 实放对照
extends RefCounted

const X := preload("res://core/run/mod_459/mod459_fit.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod459Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod459Config.from({"market.quantity_fit_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod459Config.from({"market.quantity_fit_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod459Config.from({"market.quantity_fit_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod459Run.restore(JSON.parse_string(JSON.stringify(Mod459Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("空盘、碎片、须转向、禁用格、未覆盖、准入拒绝、上限为零 / 恰好 / 低于 / 超过容量")
	var by := {}
	for r: Dictionary in X.run_all():
		t.check(bool(r["ok"]), "%s：room_for %d mine %s host %s advanced %d sig %s" % [r["name"], r["room_for"], r["mine"], r["host"], r["advanced"], r["signals"]])
		t.check(bool(r["same_board"]) and not bool(r["temp_leak"]), "%s：原容器不变、没有试算号" % r["name"])
		by[String(r["name"]).split("（")[0]] = r
	t.eq(by["空盘"]["room_for"], 6, "空盘 4×3 收 6 件横两格")
	t.eq([by["空盘"]["mine"]["tries"], by["空盘"]["advanced"]], [7, 0], "空盘：试了 7 次（6 件 + 1 次放不下），正式号不推进")
	t.eq(by["须转向"]["room_for"], 2, "竖条只能竖着放 2 件")
	t.eq(by["须转向"]["mine"]["placed"][0][1], 1, "须转向：第一件用转过的朝向")
	t.eq(by["未覆盖"]["room_for"], 2, "只有包盖住的 2×2 能放")
	t.eq([by["准入拒绝"]["room_for"], by["准入拒绝"]["advanced"]], [0, 0], "准入拒绝：0 件，不取号")
	t.eq([by["上限为零"]["room_for"], by["上限为零"]["advanced"]], [0, 0], "上限为零：0 件，不取号")
	t.eq([by["上限恰为容量"]["room_for"], by["上限恰为容量"]["mine"]["tries"], by["上限恰为容量"]["advanced"], by["上限恰为容量"]["mine"]["first_miss"]], [6, 6, 0, -1], "上限恰为容量：不多试一次")
	t.eq([by["上限低于容量"]["room_for"], by["上限低于容量"]["mine"]["tries"], by["上限低于容量"]["advanced"]], [3, 3, 0], "上限低于容量：到上限停")
	t.eq([by["超过容量"]["room_for"], by["超过容量"]["mine"]["first_miss"]], [11, 12], "超过容量：收 11 件，第 12 件放不下")
