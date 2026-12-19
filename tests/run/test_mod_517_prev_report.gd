extends RefCounted
## MOD-517：局档退回上一份时的报告归属。隔离目录写主档与 .prev，RunSave.read 对照单份 from_text 与独立账。

const K := preload("res://core/run/mod_517/mod517_keys.gd")
const B := preload("res://core/run/mod_517/mod517_bench.gd")


static func _case(t: TestCase, b: Mod517Bench, name: String, main: Array, prev: Array) -> Dictionary:
	b.lay(name, main, prev)
	var f0 := b.files()
	var h := b.read(true)
	var h2 := b.read(true)
	var o := b.own(main, prev)
	t.eq([h.funds, h.board, h.prev_used, h.stamp], [o.funds, o.board, o.prev_used, o.stamp], name + "：采用的局、物品、资金、来源与内容标记 = 独立账（%s）" % (o.from if o.from != "" else "都不能用"))
	t.eq(h.salvage, o.salvage, name + "：打捞清单 = 独立账")
	t.eq(h2, h, name + "：两轮读结果相同")
	t.eq(b.files(), f0, name + "：两轮读后两份原文件与目录都没变")
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "y"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


static func run_cases(t: TestCase) -> void:
	var b := B.make()
	t.eq(b.pick.size(), 2, "两件普通道具 %s" % str(b.pick))
	var a1 := b.read_one(b.text.A)
	var b1 := b.read_one(b.text.B)
	t.eq([a1.funds, a1.stamp, b1.funds, b1.stamp], [111, "stampA", 222, "stampB"], "单份读：两局可区分")
	var r := _case(t, b, "main_ok", ["A", "good"], ["B", "good"])
	t.eq(r.h.prev_used, false, "主档完好：不碰上一份")
	r = _case(t, b, "main_missing", ["A", "missing"], ["B", "good"])
	t.eq([r.h.funds, r.h.prev_used], [222, true], "主档缺失：用上一份")
	r = _case(t, b, "main_trunc", ["A", "trunc"], ["B", "good"])
	t.eq([r.h.funds, r.h.salvage], [222, []], "主档截断：用上一份，无打捞")
	r = _case(t, b, "main_nochap", ["A", "nochap"], ["B", "good"])
	t.eq([r.h.funds, r.h.salvage, r.h.salvage_funds], [222, [], 0], "主档缺章有可捞件、上一份可用：主档的打捞作废，不串进 B 局")
	r = _case(t, b, "both_nochap", ["A", "nochap"], ["B", "nochap"])
	t.eq([r.h.none, r.h.salvage, r.h.prev_used], [true, ["bag_leather", String(b.pick[0])], false], "两份都缺章：打捞只留主档 A 的包与 1 件")
	r = _case(t, b, "trunc_then_nochap", ["A", "trunc"], ["B", "nochap"])
	t.eq([r.h.none, r.h.salvage], [true, []], "主档截断、上一份缺章：上一份可捞的 3 件没进报告")
	t.eq(b.read_one(b.variant("B", "nochap")).salvage, 3, "同一份上一份单独读：能捞 3 件（包 + 2 件）")
	r = _case(t, b, "both_missing", ["A", "missing"], ["B", "missing"])
	t.eq(r.h.none, true, "两份都没有：空")


static func run_no_report(t: TestCase) -> void:
	var b := B.make()
	b.lay("no_report", ["A", "trunc"], ["B", "good"])
	var h := b.read(false)
	t.eq([h.none, h.funds, h.board], [false, 222, [String(b.pick[1]), String(b.pick[1])]], "未传报告：照样用上一份")
	b.lay("no_report2", ["A", "nochap"], ["B", "nochap"])
	t.eq(b.read(false).none, true, "未传报告、两份都缺章：空，不出错")
