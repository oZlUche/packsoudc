extends RefCounted
## MOD-495：免费撤离点的托付入口与出口关闭。真实局 + 真实 extract_default 事件，ExtractOpen / EntrustReady 走 option_state，对照独立账。

const K := preload("res://core/run/mod_495/mod495_keys.gd")
const B := preload("res://core/run/mod_495/mod495_bench.gd")


static func _agree(t: TestCase, label: String, b: Mod495Bench, ext: bool, ent: bool) -> Dictionary:
	var before := b.snap()
	var h := b.host()
	var o := b.own()
	t.eq([h.ext_ok, h.ent_ok], [o.ext_ok, o.ent_ok], label + "：两项资格与独立账一致")
	t.eq([h.ext_ok, h.ent_ok], [ext, ent], label + "：撤离 %s / 托付 %s" % [str(ext), str(ent)])
	t.eq(h.hook_entrust, h.ent_ok, label + "：托付项照钩子")
	t.eq(b.snap(), before, label + "：查询不改封存、钱包、行动点")
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.make({K.KEY: false})
	t.eq(b.own(), {}, "明细关：独立账为空")
	t.check(b.host().ent_ok, "明细关不改宿主：免费撤离点照样能托付")
	b.dispose()


static func run_types(t: TestCase) -> void:
	var b := B.make()
	t.check(b.i_ext >= 0 and b.i_ent >= 0 and b.i_ext != b.i_ent, "真实事件里找到撤离（%d）与托付（%d）两项" % [b.i_ext, b.i_ent])
	t.check(b.safe != null and CountdownModule.of(b.run) != null and b.left() > 0, "标准模块：保险箱与倒计时都装着（剩 %d 步）" % b.left())
	var r := _agree(t, "免费撤离点", b, true, true)
	t.eq(r.h.ent_why, "", "可托付时没有原因")
	b.shape("extract", "", 30, -1)
	r = _agree(t, "收费撤离点", b, true, false)
	t.eq(r.h.ent_why, UiText.t("cond.not_met"), "收费点托付只给通用原因")
	b.shape("resource", "", 0, -1)
	r = _agree(t, "普通资源点", b, true, false)
	t.check(not r.h.hook_closed, "普通点：出口条件不看类型，照样算开着")
	b.shape("random", "extract", 0, -1)
	_agree(t, "随机点揭晓为出口", b, true, true)
	b.shape("extract", "resource", 0, -1)
	_agree(t, "出口被揭晓成别的", b, true, false)
	b.dispose()


## 关门前一步、恰好关门、走一步再问；关门后收费点也一样灰
static func run_closing(t: TestCase) -> void:
	var b := B.make()
	var lf := b.left()
	b.shape("extract", "", 0, lf - 1)
	_agree(t, "关门前一步（剩 %d，关于 %d）" % [lf, lf - 1], b, true, true)
	b.step(1)
	t.eq(b.left(), lf - 1, "走一步扣一步")
	var r := _agree(t, "走一步后恰好关门", b, false, false)
	t.eq(r.h.ext_why, UiText.t("cond.extract_closed"), "撤离写明已关闭")
	t.eq(r.h.ent_why, UiText.t("cond.not_met"), "托付只给通用原因，不说关门")
	b.shape("extract", "", 0, b.left())
	_agree(t, "直接设成恰好关门", b, false, false)
	b.shape("extract", "", 30, b.left())
	_agree(t, "收费点恰好关门", b, false, false)
	b.shape("extract", "", 0, b.left() - 1)
	_agree(t, "关门时刻往前挪一步又开", b, true, true)
	b.dispose()


## 暂停倒计时：关门时刻到了也开；暂停保险箱：托付关，撤离不受影响；恢复后原样
static func run_paused(t: TestCase) -> void:
	var b := B.make()
	b.shape("extract", "", 0, b.left())
	_agree(t, "关门", b, false, false)
	t.check(b.pause("countdown", true), "暂停倒计时")
	_agree(t, "倒计时暂停：关门不算", b, true, true)
	b.step(3)
	_agree(t, "暂停中走三步", b, true, true)
	t.check(b.pause("countdown", false), "恢复倒计时")
	_agree(t, "恢复后（暂停期间不扣）", b, false, false)
	b.shape("extract", "", 0, -1)
	t.check(b.pause("safe", true), "暂停保险箱")
	_agree(t, "保险箱暂停", b, true, false)
	t.check(b.pause("safe", false), "恢复保险箱")
	_agree(t, "保险箱恢复", b, true, true)
	b.dispose()


## 无模块：空钩子表 = 不能托付、撤离开着；没有钩子 = 一样
static func run_bare(t: TestCase) -> void:
	t.eq(B.bare(true), {"ent": false, "ext": true}, "空钩子表：托付否、撤离开")
	t.eq(B.bare(false), {"ent": false, "ext": true}, "没有钩子：托付否、撤离开")


## 封存部分、放满：托付项只看开着没，不看余位
static func run_space(t: TestCase) -> void:
	var b := B.make()
	t.check(b.filler != null, "找到 1 格道具 %s" % (String(b.filler.id) if b.filler != null else "-"))
	t.eq(b.put(2), 2, "放两件")
	t.check(b.seal(), "确认托付")
	t.eq(b.snap().sealed.size(), 2, "封存两件")
	var r := _agree(t, "封存部分", b, true, true)
	t.eq([r.o.free, r.o.fresh], [b.area() - 2, 0], "余位 = 格数 − 2，没有未确认的")
	t.check(not b.seal(), "没有新放的不算再关")
	var rest := b.area() - 2
	t.eq(b.put(rest + 1), rest, "放满（多的一件放不进）")
	r = _agree(t, "放满未确认", b, true, true)
	t.eq([r.o.free, r.o.space, r.o.fresh], [0, false, rest], "独立账：满箱没有余位")
	t.check(b.seal(), "满箱也能确认")
	r = _agree(t, "满箱全封存", b, true, true)
	t.check(r.h.ent_ok and not r.o.space, "发现：满箱照样显示可托付（托付项不查余位）")
	b.dispose()
