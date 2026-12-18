extends RefCounted
## MOD-165：章节纪念物（望远镜）取得、能力资格与地图浮窗显示许可分开。
## 首次进入、再次出发、跳过序章、旧档已有、缺物品定义、重复取通知；node_tooltips 真能力单关与恢复。

const T2 := preload("res://tests/run/test_tutorial2.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_165/mod165_keepsake.gd")
const R := preload("res://core/run/mod_165/mod165_run.gd")
const SAVE := "user://test_mod165_run.json"
const META := "user://test_mod165_meta.json"


static func _flow(c: TestSupport.Content, items: ItemDatabase = null) -> GameFlow:
	RunSave.remove(SAVE)
	MetaSave.remove(META)
	var f := GameFlow.new(items if items != null else c.items, c.enemies, c.sets, MetaState.new())
	f.chapters = GameFlow.load_chapters()
	f.characters = GameFlow.load_characters()
	f.event_defs = c.events
	f.recipes = c.recipes
	f.save_path = SAVE
	f.meta_path = META
	f.meta.grant_unlock(f.chapters[0].grants_unlock if f.chapters[0].id == &"prologue" else &"prologue_done")
	return f


static func _p2(f: GameFlow) -> ChapterDef:
	for ch in f.chapters:
		if ch.id == &"prologue_2":
			return ch
	return null


static func run_first_and_again(t: TestCase) -> void:
	t.begin("MOD-165 · 首次进入发一次、一条通知；再次出发不再发、不再通知；重复取通知第二次为空")
	var c := T2._content()
	var f := _flow(c)
	var p2 := _p2(f)
	t.not_null(p2, "序章二")
	if p2 == null:
		return
	var pre := M.grant_preview(f, p2)
	t.eq(pre.map(func(r): return r["id"]), ["spyglass"], "预演：发望远镜")
	t.check(pre[0]["grant"] and pre[0]["notify_tooltips"], "预演：会发、带浮窗能力")
	t.eq(f.meta.keepsakes.size(), 0, "预演不写局外")
	t.eq(M.pending_notes(f), 0, "预演不攒通知")
	t.check(not M.has(f, M.TOOLTIPS) and not f.has_ability(M.TOOLTIPS), "发之前没有能力")
	f.new_run()
	t.not_null(f.run, "开了序章二")
	t.eq(f.meta.keepsakes, [&"spyglass"] as Array[StringName], "原开局发了望远镜")
	t.eq(M.pending_notes(f), 1, "一条通知")
	t.eq(M.abilities(f), {"node_tooltips": ["spyglass"]}, "能力集合")
	t.eq(M.has(f, M.TOOLTIPS), f.has_ability(M.TOOLTIPS), "与原 has_ability 一致")
	t.eq(M.held(f)[0]["from"], ["prologue_2"], "来源章节")
	t.eq(f.take_notes().size(), 1, "取走一条")
	t.eq(f.take_notes().size(), 0, "重复取：空")
	var again := M.grant(f, p2)
	t.eq(again["got"], [], "再次出发：不再发")
	t.eq(again["notes"], 0, "再次出发：不再通知")
	t.check(again["matches"], "与预演一致")
	t.eq(f.meta.keepsakes.size(), 1, "仍一件")
	RunSave.remove(SAVE)
	MetaSave.remove(META)


static func run_skip_old_missing(t: TestCase) -> void:
	t.begin("MOD-165 · 跳过序章补望远镜不通知；旧档已有不再发；缺物品定义不发也不给能力")
	var c := T2._content()
	var f := _flow(c)
	t.check(f.skip_prologue(), "跳过序章")
	t.check(f.meta.has_keepsake(&"spyglass"), "跳过：补了望远镜")
	t.eq(M.pending_notes(f), 0, "跳过：不攒通知")
	t.check(M.has(f, M.TOOLTIPS), "跳过：有能力")
	var old := _flow(c)
	old.meta.grant_keepsake(&"spyglass")
	var g := M.grant(old, _p2(old))
	t.eq(g["got"], [], "旧档已有：不发")
	t.eq(g["notes"], 0, "旧档已有：不通知")
	var lean := ItemDatabase.new()
	for id in c.items.all_ids():
		if StringName(id) != &"spyglass":
			lean.register(c.items.get_def(StringName(id)))
	var miss := _flow(c, lean)
	var pre := M.grant_preview(miss, _p2(miss))
	t.check(not pre[0]["def"] and not pre[0]["grant"], "缺定义：预演不发")
	var r := M.grant(miss, _p2(miss))
	t.eq(r["got"], [], "缺定义：原服务不发")
	t.check(r["matches"], "与预演一致")
	t.eq(miss.meta.keepsakes.size(), 0, "缺定义：不记持有")
	miss.meta.grant_keepsake(&"spyglass")     # 旧档持有、定义缺：持有事实留着，能力不认
	t.eq(M.held(miss)[0]["def"], false, "持有但缺定义")
	t.check(not M.has(miss, M.TOOLTIPS) and not miss.has_ability(M.TOOLTIPS), "缺定义：无能力（与原一致）")
	RunSave.remove(SAVE)
	MetaSave.remove(META)


static func run_tooltips(t: TestCase) -> void:
	t.begin("MOD-165 · 浮窗许可单关与恢复：不擦望远镜、不影响其他能力；许可开也不凭空给能力；非布尔只停浮窗")
	var c := T2._content()
	var f := _flow(c)
	f.new_run()
	if f.run == null:
		t.check(false, "开局")
		return
	f.take_notes()
	var on := M.tooltips(f, {})
	t.eq(on, {"show": true, "source": M.SRC_ABILITY, "why": ""}, "持有望远镜：显示，来源能力")
	t.eq(bool(on["show"]), f.tooltips_enabled(), "与原 tooltips_enabled 一致")
	var off := M.tooltips(f, {M.KEY: false})
	t.check(not off["show"], "单关：不显示")
	t.eq(off["why"], M.WHY_OFF, "原因 off")
	t.check(f.meta.has_keepsake(&"spyglass"), "单关：望远镜还在")
	t.check(M.has(f, M.TOOLTIPS) and f.has_ability(M.TOOLTIPS), "单关：能力资格还在")
	var other: ItemDef = c.items.get_def(&"spyglass").duplicate()
	other.id = &"mod165_charm"
	other.keepsake_abilities = [&"mod165_other"] as Array[StringName]
	f.items.register(other)
	f.meta.grant_keepsake(&"mod165_charm")
	t.check(M.has(f, &"mod165_other") and f.has_ability(&"mod165_other"), "单关：其他能力照常")
	t.eq(M.tooltips(f, {M.KEY: true})["show"], true, "恢复：显示")
	var bad := M.tooltips(f, {M.KEY: 1})
	t.check(not bad["show"] and bad["why"] == M.WHY_BAD, "非布尔：只停浮窗")
	t.check(M.has(f, &"mod165_other"), "非布尔：其他能力照常")
	f.settings = GameSettings.new()
	f.settings.node_tooltips_preview = true
	t.eq(M.tooltips(f, {M.KEY: false})["source"], M.SRC_PREVIEW, "作者预览设置不受许可约束")
	f.settings.node_tooltips_preview = false
	var keeps := f.meta.keepsakes.duplicate()
	var d: Dictionary = R.dump(f, {M.KEY: false})[R.KEY]
	t.eq(f.meta.keepsakes, keeps, "导出不改持有")
	t.check(not d["tooltips"]["show"], "导出同一判断")
	# 同一局没有望远镜（章节自己的浮窗开关是关的）：许可开也不显示、不给能力
	t.check(not f.run.chapter.node_tooltips, "序章二章节开关本身是关的")
	f.meta.keepsakes.erase(&"spyglass")
	var none := M.tooltips(f, {M.KEY: true})
	t.check(not none["show"], "没有望远镜：许可开也不显示")
	t.eq(none["why"], M.WHY_NOT_HELD, "原因 not_held")
	t.eq(bool(none["show"]), f.tooltips_enabled(), "与原一致")
	t.check(not f.has_ability(M.TOOLTIPS), "没有凭空给能力")
	t.check(not f.meta.has_keepsake(&"spyglass"), "没有凭空给物")
	RunSave.remove(SAVE)
	MetaSave.remove(META)
