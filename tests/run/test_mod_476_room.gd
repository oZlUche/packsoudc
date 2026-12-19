## MOD-476：留白词条候选与背包真实容纳；原 room_possible / candidates 照跑，独立轮廓枚举 + 原盘 can_place_def 复核
extends RefCounted

const X := preload("res://core/run/mod_476/mod476_room.gd")

## 情形 → [原式, 真实, candidates 里 room 是否合法]
const WANT := {
	"矩形": [true, true, true], "凹形": [true, false, true], "同面积缺关键格": [true, false, true],
	"同面积矩形对照": [true, true, true], "必须旋转": [true, true, true], "余量恰好": [true, true, true],
	"余量差一": [false, false, false], "标签拒收": [false, false, false], "材质准入": [false, true, false],
	"封存与独一包": [false, false, false], "无数据库": [false, false, true],
}


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod476Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod476Config.from({"affix.room_fit_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod476Config.from({"affix.room_fit_detail": 0})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod476Config.from({"affix.room_fit_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod476Run.restore(JSON.parse_string(JSON.stringify(Mod476Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：原式、包围盒重述、真实轮廓、原盘复核")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		by[r["name"]] = r
		t.check(bool(r["model_ok"]), "%s：包围盒重述 = 原式，轮廓枚举 = 原盘复核（%s）" % [r["name"], r["geom_bad"]])
		var w: Array = WANT[r["name"]]
		t.eq([r["host"], r["real"], r["cand_ok"]], w, String(r["name"]))
	t.eq(by["凹形"]["first"], "mod476_b_ring：原式 成立，真实 不成立", "凹形：首个差异")
	t.eq(int(by["凹形"]["rows"][0]["board"]), 0, "凹形：原盘上 2×2 一处都放不下")
	t.eq(int(by["同面积矩形对照"]["rows"][0]["board"]), 2, "同面积矩形：横三格两处")
	t.eq(int(by["同面积缺关键格"]["rows"][0]["board"]), 0, "缺关键格：一处都没有")
	t.eq(int(by["必须旋转"]["rows"][0]["board"]), 3, "必须旋转：竖放三处")
	t.eq(String(by["余量差一"]["rows"][0]["why"]), "占格 4 < 需要 5", "差一：占格不够")
	t.eq(String(by["标签拒收"]["rows"][0]["why"]), "收货标签不含它（只看标签）", "标签拒收")
	t.eq(int(by["标签拒收"]["rows"][0]["board"]), 0, "标签拒收：原盘也放不进")
	t.eq(by["材质准入"]["first"], "mod476_b_herb：原式 不成立，真实 成立", "材质准入：原式只看标签，原盘按材质收下")
	t.eq((by["封存与独一包"]["rows"] as Array).map(func(r: Dictionary) -> String: return r["why"]), ["封存", "独一"], "封存与独一包：排除原因")
	t.eq(String(by["无数据库"]["cand_why"]), "", "无数据库：candidates 不查留白，room 仍算合法")


static func run_content(t: TestCase) -> void:
	t.begin("实装通用数据：可得词条的道具，原式与真实轮廓是否分歧")
	var db := ItemDatabase.new()
	db.load_dir()
	var c := X.content(db)
	t.check(int(c["items"]) > 0 and int(c["bags"]) > 0, "能得词条的 %d 件、包 %d 个" % [c["items"], c["bags"]])
	t.eq(int(c["free"]), 2, "实装余量 2")
	t.check(c["diffs"] is Array, "分歧 %d 件（明细见证据表）" % (c["diffs"] as Array).size())


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致；关明细时原 room_possible 照旧")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
	var s: Dictionary = X.scene("凹形")
	var before: bool = X.run(s)["host"]
	X.look(Mod476Config.from({"affix.room_fit_detail": false}))
	t.eq(X.run(s)["host"], before, "关明细不改原结果")
