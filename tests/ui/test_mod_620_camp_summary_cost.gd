## MOD-620：营地 CampPiece → RestSummary 真实渲染这一路的汇总、悬停与点下去的实扣。真实游戏屏，自由模式种子 9 起点 1，走到最近的休息点。
## 进阶取整、没有倒计时、暂停是构造情况。逐行表与截图见工具。
extends RefCounted

const T := preload("res://tools/mod_620_camp_summary_cost.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 camp.cost_sync：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod620Config.from({}).why(), "", "缺省开")
	t.eq(Mod620Config.from({Mod620Config.KEY: false}).why(), "off", "关")
	t.eq(Mod620Config.from({Mod620Config.KEY: 1}).why(), "invalid", "非布尔只停本项")
	var c := Mod620Config.from({Mod620Config.KEY: true, "a.b": 3})
	t.eq(int(c.unknown["a.b"]), 3, "未知键留着")
	t.eq(Mod620Run.restore(Mod620Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod620Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod620Run.look(Mod620Config.from({Mod620Config.KEY: "on"}), null, 0)["why"]), "invalid", "坏值只回原因、不读局面")


static func test_parse(t: TestCase) -> void:
	t.begin("原文里读扣时、回体力（中英）；本卡一行：禁用先写原因、满了写截断、暂停 / 没有倒计时单写")
	t.eq(Mod620Cost.label_countdown("倒计时 −2，回 2 点体力"), 2, "中文扣时")
	t.eq(Mod620Cost.label_restore("倒计时 −2，回 2 点体力"), 2, "中文回体力")
	t.eq(Mod620Cost.label_countdown("Countdown −1, restore 1 Vitality"), 1, "英文扣时")
	t.eq(Mod620Cost.label_restore("Countdown −1, restore 1 Vitality"), 1, "英文回体力")
	t.eq(Mod620Cost.label_countdown("这一份用过了"), -1, "没写 -1")
	var q := {"ok": true, "why": "", "cd": {"has": true, "paused": false, "cost": 3}, "vit": {"nominal": 2, "real": 1}}
	t.eq(Mod620Cost.line("帐篷", q, "zh"), "帐篷 · 倒计时 −3，回 1 点体力（满了，原本 2）", "实扣 + 截断")
	t.eq(Mod620Cost.line("Tent", q, "en"), "Tent · Countdown −3, restore 1 Vitality (capped, 2 listed)", "英文")
	q["cd"] = {"has": true, "paused": true, "cost": 0}
	t.check(Mod620Cost.line("帐篷", q, "zh").contains("暂停"), "暂停单写")
	q["cd"] = {"has": false, "paused": false, "cost": 0}
	t.check(Mod620Cost.line("帐篷", q, "zh").contains("没有倒计时"), "没有倒计时单写")
	q["ok"] = false
	q["why"] = "这一份用过了"
	t.eq(Mod620Cost.line("帐篷", q, "zh"), "帐篷 · 这一份用过了", "禁用先写原因")
	var cm := Mod620Cost.compare({"cd": {"has": true, "cost": 2}, "vit": {"real": 1}}, "倒计时 −1，回 1 点体力")
	t.check(not bool(cm["countdown_ok"]) and bool(cm["restore_ok"]), "对照：扣时不符、回体力相符")


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("同一起点：汇总 = 悬停效果，副本 = 点下去；原文在帐篷近满、满体力、进阶取整、没有倒计时、暂停时与点下不符（观察）")
	var mk := T.make_game(root)
	var rows := {}
	for id in T.SCENES:
		rows[id] = T.scene(mk, id)
		t.check(bool(rows[id]["camp"]), "%s 走到营地" % id)
	for id in rows:
		var j: Dictionary = rows[id]["judge"]
		t.check(bool(j["summary_has_effect"]) and bool(j["hover_has_effect"]), "%s 汇总行与悬停写同一效果" % id)
		t.check(bool(j["plan_cd_vs_click"]) and bool(j["plan_vit_vs_click"]), "%s 副本扣时、回体力 = 点下去" % id)
		t.check(bool(j["actions_vs_clock"]), "%s 行动点 = 行动钟" % id)
		t.check(bool(j["heard_once"]), "%s 休息、结算、原地等各一次" % id)
	for id in ["fire", "tent_low", "a7_plain"]:
		t.check(bool(rows[id]["judge"]["label_cd_vs_click"]) and bool(rows[id]["judge"]["label_vit_vs_click"]), "%s 原文 = 点下" % id)
	t.check(not bool(rows["tent"]["judge"]["label_vit_vs_click"]), "帐篷差 1 点满：原文回 2、实回 1")
	t.eq(int(rows["tent"]["click"]["d_vit"]), 1, "帐篷实回 1")
	t.eq(int(rows["full"]["click"]["d_vit"]), 0, "满体力实回 0")
	t.eq(int(rows["a7_fire"]["click"]["d_left"]), 2, "进阶 7 个位 9：篝火实扣 2（原文 1）")
	t.eq(int(rows["a7_tent"]["click"]["d_left"]), 3, "进阶 7 个位 9：帐篷实扣 3（原文 2）")
	t.eq(int(rows["a7_plain"]["click"]["d_left"]), 1, "进阶 7 个位不是 9：篝火实扣 1")
	t.eq(int(rows["nocd"]["click"]["d_left"]), 0, "没有倒计时：不扣（原文照写 −1）")
	t.eq(int(rows["pause"]["click"]["d_left"]), 0, "暂停：不扣（原文照写 −2）")
	t.eq(int(rows["pause"]["click"]["d_clock"]), 2, "暂停：行动钟照走 2")
	t.check(String(rows["a7_fire"]["look"]["fire"]["mine"]).contains("−2"), "本卡一行写实扣 −2")


static func frame_flows(t: TestCase, root: Window) -> void:
	t.begin("已用份额、旧屏与重复点、收背包重画、读盘、切英文、用后读盘")
	var mk := T.make_game(root)
	var u := T.flow_row(mk, "used")
	t.check(not bool(u["after"]["fire_enabled"]) and not bool(u["after"]["tent_enabled"]), "点篝火后两件都禁用（同一份）")
	t.eq(String(u["after"]["tent_hover"]), "帐篷\n这一份用过了", "悬停写原因")
	t.check(String(u["after"]["summary"]).begins_with("篝火 · 这一份用过了\n帐篷 · 这一份用过了"), "汇总写原因")
	t.check(String(u["after"]["summary"]).contains("体力 +1"), "额外告示（歇完那一行）留着")
	t.check(not bool(u["click_tent"]["ok"]) and int(u["click_tent"]["d_clock"]) == 0, "再点帐篷不动")
	var s := T.flow_row(mk, "stale")
	t.check(bool(s["new_screen"]), "点完营地重开成新屏")
	for k in ["stale_tent", "stale_fire", "again_fire"]:
		t.check(not bool(s[k]["ok"]) and int(s[k]["d_clock"]) == 0 and int(s[k]["d_left"]) == 0 and int(s[k]["d_heard"]["rested"]) == 0, "%s 不重复扣" % k)
	var ro := T.flow_row(mk, "reopen")
	t.eq(ro["reopen_before"], ro["before"], "用前重画：汇总、悬停不变")
	t.eq(ro["reopen_after"], ro["used"], "用后重画：汇总（含额外告示）、悬停不变")
	t.eq(int(ro["reopen_after"]["count"]), 1, "汇总面板只有一个")
	var rl := T.flow_row(mk, "reload")
	t.eq(rl["reloaded"], rl["before"], "读盘后汇总、悬停同读盘前")
	t.eq(int(rl["click_fire"]["d_left"]), 1, "读盘后点篝火实扣 1")
	var en := T.flow_row(mk, "reload_en")
	t.eq(String(en["reloaded"]["lang"]), "en", "读盘后英文")
	t.check(String(en["reloaded"]["summary"]).begins_with("Campfire · Countdown −1, restore 1 Vitality"), "英文汇总")
	t.check(String(en["reloaded"]["tent_hover"]).ends_with("Countdown −2, restore 2 Vitality"), "英文悬停同汇总")
	t.eq(int(en["click_tent"]["d_vit"]), 1, "英文下帐篷实回 1")
	var le := T.flow_row(mk, "live_en")
	t.eq(le["en"]["summary"], en["reloaded"]["summary"], "局内切英文 = 读盘英文")
	t.eq(le["zh_back"], le["before"], "切回中文与切前一致、无旧值残留")
	var lu := T.flow_row(mk, "live_en_used")
	var en_lines := String(lu["en"]["summary"]).split("\n")
	t.eq(en_lines[0], "Campfire · Already used", "用后切英文：造物行换成英文原因")
	t.eq(en_lines[2], "体力 +1，现在 3 / 3", "额外告示还是切前的中文（残留旧值，观察）")
	t.eq(String(lu["en"]["tent_mine"]), "Tent · Already used", "本卡一行：禁用写原因")
	t.eq(lu["zh_back"], lu["used"], "切回中文与切前一致")
	var ra := T.flow_row(mk, "reload_after")
	t.eq(String(ra["screen"]), "map", "用后读盘停在地图（营地不再开）")
	t.check(int(ra["d_clock"]) == 0 and int(ra["d_vit"]) == 0 and int(ra["d_left"]) == 0, "读盘不重复扣时、不重复回体力")
