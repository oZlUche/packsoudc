## MOD-641：选牌窗关键词说明的停留、点击钉住、移出与重建牌面。真实游戏屏：自由模式种子 3、起点 1，升一级弹普通选牌窗。
## 首批 card_carry（带「负重」）、card_hp_flat、card_vitality；重选后 card_rest、card_next_search、card_regen（都不带词条）。
## 测试同步：词的停留 / 点击按宿主信号顺序发（headless 下富文本不报鼠标停在词上）；真实输入一段在工具里。
extends RefCounted

const T := preload("res://tools/mod_641_pick_term_pin.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 level.term_tip_check：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod641Config.from({}).why(), "", "缺省开")
	t.eq(Mod641Config.from({Mod641Config.KEY: false}).why(), "off", "关")
	t.eq(Mod641Config.from({Mod641Config.KEY: "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod641Config.from({Mod641Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod641Run.restore(Mod641Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod641Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod641Run.look(Mod641Config.from({Mod641Config.KEY: false}), [{"a": 1}]).get("why", "")), "off", "关了只回原因")
	t.check(not Mod641Run.look(Mod641Config.from({Mod641Config.KEY: 0}), [{"a": 1}]).has("rows"), "非布尔不给明细")


static func run_ref(t: TestCase) -> void:
	t.begin("副本纯判：凭据对照此刻牌面与说明窗")
	var r1 := Rect2(0, 0, 10, 10)
	var face := [{"i": 0, "cid": "a", "obj": 11, "terms": ["负重"], "rect": r1}, {"i": 1, "cid": "b", "obj": 12, "terms": [], "rect": Rect2(20, 0, 10, 10)}]
	var ref := {"obj": 11, "i": 0, "cid": "a", "term": "负重", "rect": r1, "batch": 0}
	var on := {"showing": true, "term": "负重"}
	t.eq(String(Mod641Ref.check(ref, face, {"showing": false})["why"]), Mod641Ref.WHY_CLOSED, "说明窗没开")
	t.eq(String(Mod641Ref.check({}, face, on)["why"]), Mod641Ref.WHY_NO_REF, "开着没凭据")
	t.eq(String(Mod641Ref.check(ref, face, on)["why"]), Mod641Ref.OK, "对得上")
	var gone := [{"i": 0, "cid": "c", "obj": 99, "terms": [], "rect": r1}]
	var g := Mod641Ref.check(ref, gone, on)
	t.eq([String(g["why"]), String(g["now_at_spot"])], [Mod641Ref.WHY_GONE, "c"], "控件没了，原位上是新牌 c")
	t.eq(String(Mod641Ref.check(ref, [{"i": 0, "cid": "z", "obj": 11, "terms": ["负重"], "rect": r1}], on)["why"]), Mod641Ref.WHY_CHANGED, "同控件换牌")
	t.eq(String(Mod641Ref.check(ref, [{"i": 0, "cid": "a", "obj": 11, "terms": [], "rect": r1}], on)["why"]), Mod641Ref.WHY_TERM, "牌面没这个词")
	t.eq(String(Mod641Ref.check(ref, face, {"showing": true, "term": "急速"})["why"]), Mod641Ref.WHY_MISMATCH, "说明窗写的不是凭据上的词")
	t.eq(Mod641Ref.signature(face), "a,b", "签名按位置")
	t.eq(Mod641Ref.plain("[b]负重[/b] 总[color=#fff]重量[/color]"), "负重 总重量", "去标签")
	t.eq(Mod641Ref.ref_of(face, null, "负重", 0), {}, "没控件不出凭据")


static func _row(r: Mod641Run, kind: String, nth: int = 0) -> Dictionary:
	var got := r.rows.filter(func(row: Dictionary) -> bool: return String(row["kind"]) == kind)
	return got[nth] if nth < got.size() else {}


static func _judged(t: TestCase, r: Mod641Run, tag: String) -> void:
	var j := T.judge(r)
	t.check(bool(j["term_no_pick"]), tag + "：点词不取牌")
	t.eq(int(j["stale"]), 0, tag + "：旧说明没指向新牌")
	t.check(bool(j["close_free"]), tag + "：收 / 开说明不扣重选、不重抽")
	t.check(int(j["windows_max"]) <= 1, tag + "：说明窗最多一扇")


static func frame_hover(t: TestCase, root: Window) -> void:
	t.begin("停留：不够 0.25 秒就重选 → 不开窗；停够开窗、移出收窗")
	var mk := T.make_game(root)
	var r := T.run_scene(mk, "hover_short_reroll")
	_judged(t, r, "短停")
	var rr := _row(r, "reroll")
	t.eq(String(rr["before"]["sig"]), "card_carry,card_hp_flat,card_vitality", "首批")
	t.eq(String(rr["after"]["sig"]), "card_rest,card_next_search,card_regen", "重选后新批")
	t.eq([int(rr["before"]["rerolls_left"]), int(rr["after"]["rerolls_left"])], [3, 2], "重选扣 1 次")
	t.eq(String(rr["after"]["hover_term"]), "", "重建清掉停留词")
	t.check(not bool(_row(r, "wait")["after"]["tip"]["showing"]), "新牌上再等 0.3 秒也不开窗")
	r.close()
	var h := T.run_scene(mk, "hover_full_leave")
	_judged(t, h, "停够")
	var hv := _row(h, "hover")
	t.eq([bool(hv["after"]["tip"]["showing"]), bool(hv["after"]["tip"]["pinned"]), String(hv["after"]["tip"]["term"])], [true, false, "负重"], "停够开窗未钉")
	t.check(String(hv["after"]["tip"]["text"]).begins_with("负重"), "说明正文是负重")
	t.eq(String(hv["after"]["check"]["why"]), Mod641Ref.OK, "凭据对得上")
	t.check(not bool(_row(h, "leave")["after"]["tip"]["showing"]), "移出收窗")
	h.close()


static func frame_pin(t: TestCase, root: Window) -> void:
	t.begin("钉住后：重选 / 点空处 / Esc / 点另一张")
	var mk := T.make_game(root)
	var a := T.run_scene(mk, "pin_reroll")
	_judged(t, a, "钉住重选")
	var ct := _row(a, "click_term")
	t.eq([bool(ct["after"]["tip"]["pinned"]), int(ct["after"]["picked"])], [true, 0], "点词钉住、没选牌")
	var rr := _row(a, "reroll")
	t.eq([bool(rr["after"]["tip"]["showing"]), int(rr["after"]["rerolls_left"])], [false, 2], "重选收窗、扣 1 次（按键本身）")
	t.eq(String(rr["after"]["check"]["why"]), Mod641Ref.WHY_CLOSED, "新批上没有旧说明")
	a.close()
	var b := T.run_scene(mk, "pin_empty")
	_judged(t, b, "钉住点空")
	var em := _row(b, "empty")
	t.eq([bool(em["after"]["tip"]["showing"]), bool(em["after"]["open"]), int(em["after"]["rerolls_left"])], [false, true, 3], "收窗、选牌窗还开、不扣")
	b.close()
	var c := T.run_scene(mk, "pin_esc")
	_judged(t, c, "钉住 Esc")
	var es := _row(c, "esc")
	t.eq([bool(es["after"]["tip"]["showing"]), bool(es["after"]["open"])], [false, true], "Esc 只收说明，选牌窗还开")
	c.close()
	var d := T.run_scene(mk, "pin_other")
	_judged(t, d, "钉住点另一张")
	var oc := _row(d, "click_card")
	t.eq([bool(oc["after"]["tip"]["showing"]), int(oc["after"]["picked"])], [false, 1], "窗外点击收窗且照样选了那张")
	t.eq(d.picked, ["card_hp_flat"], "选的是点的那张")
	d.close()


static func frame_take_reopen(t: TestCase, root: Window) -> void:
	t.begin("点词不取牌；关闭重开同一批")
	var mk := T.make_game(root)
	var a := T.run_scene(mk, "term_no_take")
	_judged(t, a, "点词不取")
	t.eq(int(_row(a, "click_term")["after"]["picked"]), 0, "点词：没选")
	t.eq(a.picked, ["card_carry"], "再点同一张的普通文字才选")
	a.close()
	var b := T.run_scene(mk, "close_reopen")
	_judged(t, b, "关闭重开")
	var ro := _row(b, "reopen")
	t.eq(String(ro["after"]["sig"]), "card_carry,card_hp_flat,card_vitality", "重开还是同一批")
	t.eq([int(ro["after"]["draws"]), int(ro["after"]["rerolls_left"])], [int(ro["before"]["draws"]), 3], "重开不重抽、不扣")
	t.eq(String(_row(b, "hover")["after"]["check"]["why"]), Mod641Ref.OK, "重开后停留：凭据指向新控件")
	b.close()


static func frame_lang(t: TestCase, root: Window) -> void:
	t.begin("中英切换：重开后说明按当时语言")
	var r := T.run_scene(T.make_game(root), "lang")
	_judged(t, r, "切语言")
	var ct := _row(r, "click_term")
	t.eq(String(ct["after"]["lang"]), "en", "英文下点词")
	t.check(String(ct["after"]["tip"]["text"]).begins_with("Load"), "说明正文是英文")
	t.eq(String(ct["after"]["check"]["why"]), Mod641Ref.OK, "凭据对得上")
	t.eq(String(r.rows[r.rows.size() - 1]["after"]["sig"]), "card_carry,card_hp_flat,card_vitality", "切来切去同一批")
	t.eq(UiText.lang, "zh", "收尾切回中文")
	r.close()


static func frame_same_seed(t: TestCase, root: Window) -> void:
	t.begin("同种子：看说明与不看走到同一处选同一张")
	var s := T.same_seed(T.make_game(root))
	t.check(bool(s["same"]), "两边一致")
	t.eq(s["a"]["picked"], ["card_rest"], "A 选 card_rest")
	t.eq([int(s["a"]["draws"]), int(s["a"]["rerolls_left"])], [3, 2], "A 抽 3 次、剩 2 次")
