extends RefCounted
## MOD-179：本图规则卡的首次展示资格与按章确认分开。真开局对照原版 rules_card_pending / mark_rules_seen：
## 空规则、首次、已看、关闭、坏值、重复关闭、旧回调（换章 / 换档）、关成就、存盘失败再试、读档；地图与随机状态不变。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_179/mod179_keys.gd")
const M := preload("res://core/run/mod_179/mod179_card.gd")
const PREFIX := "mod179_"


static func _chapter(c, id: String, rules: Array[String]) -> ChapterDef:
	var ch := c.chapter.duplicate() as ChapterDef
	ch.id = StringName(id)
	ch.rules = rules
	return ch


static func _open(c, tag: String, ch: ChapterDef, keep: bool = false) -> GameFlow:
	var f := S.flow(c, PREFIX + tag, 10000.0, null, keep)
	f.chapters = [ch] as Array[ChapterDef]
	f.begin(ch, GF._loadout(c, &"standard"), 1, [] as Array[int], null)
	return f


static func _state(f: GameFlow) -> String:
	return JSON.stringify(f.run.map.to_dict()) + JSON.stringify(f.run.rng.to_dict())


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-179 · 资格同原版：空规则不弹、首次弹、确认后不再弹；确认写进局外档并存盘；地图与随机状态不变")
	var c := GF._content()
	var empty := _open(c, "empty", _chapter(c, "mod179_empty", [] as Array[String]))
	t.eq(M.pending(empty)["show"], empty.rules_card_pending(), "空规则：同原版（不弹）")
	t.eq(String(M.pending(empty)["why"]), "empty_rules", "原因 empty_rules")
	var f := _open(c, "first", _chapter(c, "mod179_a", ["规则一"] as Array[String]))
	var st0 := _state(f)
	var p := M.pending(f)
	t.check(bool(p["show"]) and f.rules_card_pending(), "首次：两边都弹")
	t.eq(String(p["ticket"]["chapter"]), "mod179_a", "凭据绑这一章")
	var r := M.confirm(f, p["ticket"])
	t.check(bool(r["ok"]), "确认成功")
	t.check(not f.rules_card_pending(), "原版：此后不弹")
	t.eq(String(M.pending(f)["why"]), "seen", "候选：已看")
	var disk := FileAccess.get_file_as_string(String(S.paths(PREFIX + "first")["meta"]))
	t.check(disk.contains("mod179_a"), "局外档已存盘")
	t.eq(_state(f), st0, "地图与随机状态没变")
	for tag in ["empty", "first"]:
		S.cleanup(PREFIX + tag)


static func run_off(t: TestCase) -> void:
	t.begin("MOD-179 · 关自动展示：不弹也不写已读；开回来第一次还弹；坏值只停这一项；章节规则本身不动")
	var c := GF._content()
	var ch := _chapter(c, "mod179_off", ["规则一", "规则二"] as Array[String])
	var f := _open(c, "off", ch)
	var p := M.pending(f, {K.KEY: false})
	t.check(not bool(p["show"]) and String(p["why"]) == "off", "关：不弹")
	t.check(not f.meta.has_seen_rules(ch.id), "关：不写已读")
	t.check(f.rules_card_pending(), "原资格仍在")
	t.eq(Array(f.run.chapter.rules), ["规则一", "规则二"], "章节规则不动")
	t.eq(String(M.pending(f, {K.KEY: 3})["why"]), "bad_value", "坏值：只停展示并说明")
	var manual := M.manual_ticket(f)
	t.check(not manual.is_empty(), "关着时手动打开：也给凭据")
	t.check(bool(M.pending(f, {K.KEY: true})["show"]), "开回来：弹")
	t.check(bool(M.pending(f)["show"]), "缺键 = 原样弹")
	S.cleanup(PREFIX + "off")


static func run_repeat_and_stale(t: TestCase) -> void:
	t.begin("MOD-179 · 重复关闭只写一次；旧回调（换章、换档、换局）不标错章；空凭据拒")
	var c := GF._content()
	var a := _chapter(c, "mod179_ra", ["A"] as Array[String])
	var b := _chapter(c, "mod179_rb", ["B"] as Array[String])
	var f := _open(c, "rep", a)
	var p := M.pending(f)
	t.check(bool(M.confirm(f, p["ticket"])["ok"]), "第一次关")
	t.eq(String(M.confirm(f, p["ticket"])["why"]), "seen", "第二次关：已看，不再写")
	t.eq(f.meta.seen_rules.count(a.id), 1, "只记一次")
	# 换章：A 的凭据在 B 局里到达
	var g := _open(c, "stale", a)
	var old := M.pending(g)
	g.begin(b, GF._loadout(c, &"standard"), 1, [] as Array[int], null)
	t.eq(String(M.confirm(g, old["ticket"])["why"]), "stale", "换了一局一章：旧凭据拒")
	t.check(not g.meta.has_seen_rules(a.id) and not g.meta.has_seen_rules(b.id), "两章都没被标")
	# 换档
	var h := _open(c, "slot", a)
	var tk: Dictionary = M.pending(h)["ticket"]
	h.slot = 2
	t.eq(String(M.confirm(h, tk)["why"]), "stale", "换档位：旧凭据拒")
	h.slot = 0
	t.check(bool(M.confirm(h, tk)["ok"]), "回到原档：凭据有效")
	t.eq(String(M.confirm(h, {})["why"]), "no_ticket", "空凭据拒")
	for tag in ["rep", "stale", "slot"]:
		S.cleanup(PREFIX + tag)


static func run_cross_chapter(t: TestCase) -> void:
	t.begin("MOD-179 · 跨章：看过 A 不影响 B；同一份局外档两章各记各的；关成就（全部解锁）不改资格与成就")
	var c := GF._content()
	var a := _chapter(c, "mod179_ca", ["A"] as Array[String])
	var b := _chapter(c, "mod179_cb", ["B"] as Array[String])
	var f := _open(c, "cross", a)
	M.confirm(f, M.pending(f)["ticket"])
	f.begin(b, GF._loadout(c, &"standard"), 1, [] as Array[int], null)
	t.check(bool(M.pending(f)["show"]) and f.rules_card_pending(), "B 首次：弹")
	var ach := JSON.stringify(f.meta.achievements)
	f.settings.unlock_all = true
	t.eq(M.pending(f)["show"], f.rules_card_pending(), "全部解锁开：同原版")
	M.confirm(f, M.pending(f)["ticket"])
	t.check(f.meta.has_seen_rules(a.id) and f.meta.has_seen_rules(b.id), "两章都记")
	t.eq(JSON.stringify(f.meta.achievements), ach, "成就记录没动")
	f.settings.unlock_all = false
	S.cleanup(PREFIX + "cross")


static func run_save_fail(t: TestCase) -> void:
	t.begin("MOD-179 · 存盘失败：候选撤回标记、仍算未读，再试成功；原版内存里已记（吞未读，对照）；两轮读档")
	var c := GF._content()
	var ch := _chapter(c, "mod179_sf", ["S"] as Array[String])
	var f := _open(c, "save", ch)
	var p := M.pending(f)
	f.newer_slot = 1     # 当前位只读：写不进
	var r := M.confirm(f, p["ticket"])
	t.eq(String(r["why"]), "save_failed", "写失败")
	t.check(not f.meta.has_seen_rules(ch.id), "候选：撤回，仍未读")
	t.eq(String(M.pending(f)["why"]), "hold", "候选：本入口不当场再弹")
	M.entry(f)
	t.check(bool(M.pending(f)["show"]), "候选：下一次正常入口再提示")
	var host := _open(c, "host", ch)
	host.newer_slot = 1
	host.mark_rules_seen()
	t.check(host.meta.has_seen_rules(ch.id), "原版：没写成但内存里已记（读档前不再弹）")
	host.newer_slot = 0
	f.newer_slot = 0
	t.check(bool(M.confirm(f, p["ticket"])["ok"]), "再试：成功")
	for turn in [1, 2]:
		var g := S.flow(c, PREFIX + "save", 10000.0, null, true)
		t.check(g.meta.has_seen_rules(ch.id), "第 %d 轮读档：已看" % turn)
		g.chapters = [ch] as Array[ChapterDef]
		g.begin(ch, GF._loadout(c, &"standard"), 1, [] as Array[int], null)
		t.eq(String(M.pending(g)["why"]), "seen", "第 %d 轮读档：不再弹" % turn)
		g.save_meta()
	var lost := _open(c, "lost", ch)
	lost.newer_slot = 1
	M.confirm(lost, M.pending(lost)["ticket"])
	var back := S.flow(c, PREFIX + "lost", 10000.0, null, true)
	t.check(not back.meta.has_seen_rules(ch.id), "写失败后读档：仍未读")
	for tag in ["save", "host", "lost"]:
		S.cleanup(PREFIX + tag)


static func run_manual(t: TestCase) -> void:
	t.begin("MOD-179 · 手动查看：自动展示关着，手动打开并确认也记已读；空规则不给凭据")
	var c := GF._content()
	var ch := _chapter(c, "mod179_manual", ["M"] as Array[String])
	var f := _open(c, "manual", ch)
	var tk := M.manual_ticket(f)
	t.check(bool(M.confirm(f, tk)["ok"]), "手动确认：记已读")
	t.eq(String(M.pending(f, {K.KEY: true})["why"]), "seen", "之后不再自动弹")
	var e := _open(c, "manual_e", _chapter(c, "mod179_me", [] as Array[String]))
	t.check(M.manual_ticket(e).is_empty(), "空规则：不给凭据")
	S.cleanup(PREFIX + "manual")
	S.cleanup(PREFIX + "manual_e")
