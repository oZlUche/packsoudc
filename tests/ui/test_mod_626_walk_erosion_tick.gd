## MOD-626：连走按真实行动时钟逐步推进侵蚀带。纯算（推进前一拍 / 同拍 / 后一拍、最终档、可能扣光后的未知路径、倒计时、道具耗尽、误报与漏报）
## 与真实游戏屏（自由模式、进阶九、种子 7、出生点 1）八个场景：悬停、逐步表、实走逐步核、预览与不预览对照。
extends RefCounted

const T := preload("res://tools/mod_626_walk_erosion_tick.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 map.erosion_tick_detail：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod626Config.from({}).why(), "", "缺省开")
	t.eq(Mod626Config.from({Mod626Config.KEY: false}).why(), "off", "关")
	t.eq(Mod626Config.from({Mod626Config.KEY: "on"}).why(), "invalid", "非布尔只停本项")
	var c := Mod626Config.from({Mod626Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod626Run.restore(Mod626Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod626Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod626Run.look(Mod626Config.from({Mod626Config.KEY: 1}), null, [] as Array[int])["why"]), "invalid", "坏值只回原因、不读局面")


## 纯数据走法：每步 1 行动，落脚点侵蚀带 [param bands]；效果 = 进阶九（体力 1 + 深度、道具起始层 2）+ 可选
static func _sp(bands: Array, eroded: int, next_at: int, extra: Array = [], vit: int = 9999, lefts: Array = [3, 3]) -> Dictionary:
	var steps: Array = []
	for i in bands.size():
		steps.append({"id": i + 1, "acts": 1, "stops": [{"id": i + 1, "band": bands[i]}], "revisit": false})
	var eff: Array = [
		{"kind": "vitality", "enabled": true, "from_depth": 0, "only_total": false, "chance": 1.0, "amount": 1, "per_depth": 1},
		{"kind": "layer", "enabled": true, "from_depth": 2, "only_total": false, "chance": 1.0, "amount": 0, "per_depth": 0}]
	eff.append_array(extra)
	return {"ok": true, "total": 0, "steps": steps, "effects": eff, "on": true, "bands": eroded, "next_at": next_at, "max_band": 4, "interval": 12, "e_skip": 0,
		"vit": vit, "resist": 0, "money": 100, "cd": false, "cd_left": -1, "cd_spent": [], "lefts": lefts}


static func test_ticks(t: TestCase) -> void:
	t.begin("推进前一拍 / 同拍 / 后一拍：推进在结算之前，同拍算落脚前扩散，后一拍下一步才深")
	var bands := [1, 2, 3]
	var b := Mod626Tick.walk(_sp(bands, 2, 0))
	var s := Mod626Tick.walk(_sp(bands, 2, 1))
	var a := Mod626Tick.walk(_sp(bands, 2, 2))
	t.eq(String(b["rows"][0]["timing"]), Mod626Tick.AT_BEFORE, "前一拍：第 1 步推进（已过点）")
	t.eq(int(b["rows"][0]["lag"]), 1, "前一拍：推进早落脚 1 拍")
	t.eq(String(s["rows"][0]["timing"]), Mod626Tick.AT_SAME, "同拍")
	t.eq(String(a["rows"][0]["timing"]), Mod626Tick.AT_AFTER, "后一拍：第 1 步不推进")
	t.eq(int(a["rows"][0]["lag"]), 1, "后一拍：下一推进点离落脚 1 拍")
	t.eq(int(a["rows"][1]["pushes"]), 1, "后一拍：第 2 步推进")
	t.eq(int(b["rows"][0]["stops"][0]["depth"]), 2, "前一拍：第 1 步落脚深度 2")
	t.eq(int(s["rows"][0]["stops"][0]["depth"]), 2, "同拍：第 1 步落脚深度 2")
	t.eq(int(a["rows"][0]["stops"][0]["depth"]), 1, "后一拍：第 1 步落脚仍是深度 1")
	t.eq([int(b["sure"]), int(s["sure"]), int(a["sure"])], [1, 1, 0], "道具侵蚀次数 1 / 1 / 0")
	t.eq([int(b["miss_hits"]), int(s["miss_hits"]), int(a["miss_hits"])], [1, 1, 0], "冻结起始档漏报 1 / 1 / 0")
	t.eq(int(s["rows"][0]["next_after"]), 13, "同拍后下一推进点 = 1 + 12")


static func test_final(t: TestCase) -> void:
	t.begin("最终档：推进到 4 之后不再推进，「仅终局」从那一刻生效；冻结起始档漏报")
	var money := {"kind": "money", "enabled": true, "from_depth": 0, "only_total": true, "chance": 1.0, "amount": 10, "per_depth": 0}
	var q := Mod626Tick.walk(_sp([1, 2, 3], 3, 1, [money]))
	t.check(bool(q["rows"][0]["final"]), "第 1 步到最终档")
	t.eq(int(q["rows"][0]["next_after"]), -1, "最终档没有下一推进点")
	t.eq(String(q["rows"][1]["timing"]), Mod626Tick.AT_FINAL, "之后的步标最终档")
	t.eq(int(q["money"]), 30, "三步各扣 10 金币")
	t.eq(int(q["frozen_money"]), 0, "冻结起始档以为没到终局：不扣")
	t.eq(int(q["sure"]), 2, "深度 3 / 2 两次道具侵蚀")
	t.eq(int(q["frozen_sure"]), 1, "冻结只算一次")
	var en := Mod626Tick.row_line(q["rows"][0], "en")
	t.check(en.contains("final band") and en.contains("coins −10"), "英文逐步一行说最终档与金币")


static func test_stops(t: TestCase) -> void:
	t.begin("停点：体力一定扣光就截断；只有「可能」扣光时之后的路未知、只算可能；倒计时；道具耗尽")
	var q := Mod626Tick.walk(_sp([2, 1, 0], 2, 1, [], 5))
	t.eq(int(q["stop"]), 2, "逐步：第 2 步体力扣光")
	t.eq(int(q["frozen_stop"]), 3, "冻结：第 3 步才扣光")
	t.eq(String(q["rows"][2]["status"]), Mod626Tick.ROW_CUT, "停点之后不走")
	t.eq(int(q["false_hits"]), 1, "冻结在停点之后报的一次 = 误报")
	t.eq(int(q["miss_hits"]), 1, "逐步更深的那一次 = 漏报")
	t.eq(Mod626Tick.row_line(q["rows"][2], "zh"), "第 3 步 · 行动 1 · 不会走到", "停点之后一行")
	var maybe_vit := {"kind": "vitality", "enabled": true, "from_depth": 0, "only_total": false, "chance": 0.5, "amount": 50, "per_depth": 0}
	var u := Mod626Tick.walk(_sp([2, 1, 0], 2, 1, [maybe_vit], 52))
	t.eq(int(u["unknown_from"]), 2, "第 1 步可能扣光：第 2 步起未知")
	t.eq(String(u["rows"][1]["status"]), Mod626Tick.ROW_UNKNOWN, "未知路径")
	t.eq(int(u["sure"]), 0, "未知路径的一定命中不算一定")
	t.eq(int(u["maybe"]), 2, "只算可能")
	t.check(Mod626Tick.row_line(u["rows"][1], "zh").contains("可能侵蚀道具") and Mod626Tick.row_line(u["rows"][1], "zh").contains("未知"), "未知路径只提示可能")
	t.eq(int(u["stop"]), 3, "可能扣光不算确定停点")
	var sp := _sp([2, 1, 0], 2, 1)
	sp["cd"] = true
	sp["cd_left"] = 2
	sp["cd_spent"] = [1, 2, 3]
	var c := Mod626Tick.walk(sp)
	t.eq([int(c["stop"]), String(c["why"])], [2, Mod626Tick.STOP_COUNTDOWN], "倒计时第 2 步归零")
	t.eq(int(c["sure"]), 1, "归零那一步的侵蚀照样结算（宿主先侵蚀后看倒计时）")
	var e := Mod626Tick.walk(_sp([2, 1, 0], 3, 100, [], 9999, [1]))
	t.eq(int(e["sure"]), 2, "两次一定侵蚀")
	t.check(bool(e["rows"][2]["exhausted"]) and int(e["rows"][2]["left_before"]) == 0, "第 3 步时合格道具已耗尽")
	t.eq(String(e["verdict"]), Mod626Tick.SURE, "一件差 1 层：会毁")
	t.eq(Mod626Tick.line(c, "zh"), "停在第 2 步（倒计时归零）：侵蚀道具，不会毁掉", "停点在前")
	var off := _sp([1], 2, 0)
	off["on"] = false
	t.eq(String(Mod626Tick.walk(off)["rows"][0]["timing"]), Mod626Tick.AT_OFF, "侵蚀暂停：不推进")


static func _ok(t: TestCase, h: Dictionary) -> void:
	var op: Dictionary = h["op"]
	var s := String(h["name"])
	t.check(bool(op["went"]), "%s：地图屏点击连走" % s)
	t.check(bool(op["bands_ok"]) and bool(op["next_ok"]) and bool(op["hits_ok"]), "%s：逐步已侵蚀档、下一推进点、道具侵蚀次数与实走对得上" % s)
	t.check(bool(op["stop_ok"]) and bool(op["verdict_ok"]), "%s：停点与判毁对得上" % s)
	t.check(bool(op["plan_same"]) and bool(op["hover_same"]), "%s：反复预览结果相同" % s)
	t.check(bool(op["save_same"]) and bool(op["rng_same"]) and bool(op["field_same"]) and bool(h["look_same"]), "%s：预览不改存档、不抽随机、不动侵蚀档" % s)
	t.eq(String(h["look_off"]["why"]), "off", "%s：开关关只回原因" % s)
	t.eq(String(h["look_bad"]["why"]), "invalid", "%s：写坏只停本项" % s)
	var c: Dictionary = h["contrast"]
	t.check(bool(c["field"]) and bool(c["rng"]) and bool(c["steps"]) and bool(c["hits"]) and bool(c["phase"]) and bool(c["log"]), "%s：不预览直接走的结果一致" % s)
	t.eq(c["save_diff"], ["/run_id"], "%s：两局存档只差局号" % s)
	t.check(not (h["adjust"] as Array).is_empty(), "%s：人工调整单列" % s)


static func frame_ticks(t: TestCase, root: Window) -> void:
	t.begin("真实地图屏：推进前一拍 / 同拍 / 后一拍、浅转深")
	var mk := T.make_game(root)
	var hb := T.pair(mk, "tick_before")
	_ok(t, hb)
	t.eq([int(hb["op"]["hits"]), int(hb["op"]["plan"]["miss_hits"])], [1, 1], "前一拍：实走侵蚀 1 次，冻结漏报 1")
	var hs := T.pair(mk, "tick_same")
	_ok(t, hs)
	t.eq(String(hs["op"]["plan"]["rows"][0]["timing"]), Mod626Tick.AT_SAME, "同拍")
	t.eq(int(hs["op"]["hits"]), 1, "同拍：落脚前扩散，第 1 步就侵蚀")
	var ha := T.pair(mk, "tick_after")
	_ok(t, ha)
	t.eq(int(ha["op"]["hits"]), 0, "后一拍：落脚后扩散，这条路不侵蚀道具")
	t.eq(int(ha["op"]["per"][1]["bands"]), 3, "后一拍：第 2 步落脚时已推进")
	var sd := T.pair(mk, "shallow_deep")
	_ok(t, sd)
	t.eq((sd["op"]["plan"]["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["stops"][0]["depth"])), [1, 2, 3], "浅转深：深度 1 / 2 / 3")
	t.eq(int(sd["op"]["hits"]), 2, "浅转深：实走侵蚀 2 次")
	t.check(String(sd["seen"][1]["zh"]).contains("一定侵蚀道具"), "逐步中文提示")


static func frame_stops(t: TestCase, root: Window) -> void:
	t.begin("真实地图屏：最终档、体力先到、倒计时先到、合格道具耗尽")
	var mk := T.make_game(root)
	var f := T.pair(mk, "final")
	_ok(t, f)
	t.eq(int(f["op"]["field1"]["money"]), 70, "最终档：三步各扣 10 金币")
	t.eq(int(f["op"]["plan"]["frozen_money"]), 0, "冻结起始档漏报扣金币")
	var v := T.pair(mk, "vit_first")
	_ok(t, v)
	t.eq([int(v["op"]["steps"]), String(v["op"]["phase"])], [2, "DEFEATED"], "体力先到：第 2 步倒下")
	t.eq([int(v["op"]["plan"]["false_hits"]), int(v["op"]["plan"]["frozen_stop"])], [1, 3], "冻结起始档以为走到第 3 步：误报 1")
	t.check(String(v["op"]["look"]["zh"]).begins_with("停在第 2 步（体力耗尽）"), "停点在中文提示里")
	var c := T.pair(mk, "cd_first")
	_ok(t, c)
	t.eq([int(c["op"]["steps"]), String(c["op"]["plan"]["why"])], [2, Mod626Tick.STOP_COUNTDOWN], "倒计时先到：第 2 步")
	t.eq(int(c["op"]["hits"]), 1, "归零那一步的侵蚀已结算")
	var e := T.pair(mk, "exhausted")
	_ok(t, e)
	t.eq([int(e["op"]["hits"]), int(e["op"]["lost"])], [1, 1], "耗尽：第一次就毁，第二次没东西可侵蚀")
	t.check(bool(e["op"]["plan"]["rows"][2]["exhausted"]), "逐步表标耗尽")
	t.check(String(e["seen"][2]["en"]).contains("no item left to erode"), "英文提示耗尽")
