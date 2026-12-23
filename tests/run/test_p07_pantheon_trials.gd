## P07-T07 「想试什么？」核心（[P07PantheonTrials]）：两项固定 ID；能不能开每次现读（大地看双盾内容、狩猎看狩猎神定义）；
## 初次全空 / 候选关着不给入口；中英文齐；T06 自己的入口仍只给大地（不开新注册表）；只读不动随机流与物品编号。
extends RefCounted

const T := preload("res://core/run/p07/p07_pantheon_trials.gd")


static func _flow() -> GameFlow:
	var f := GameFlow.new()
	f.faith_defs = FaithDef.load_all()
	f.characters = GameFlow.load_characters()
	f.items = ItemDatabase.new()
	f.items.load_dir()
	f.meta = MetaState.new()     # 构造：空账号
	f.settings = GameSettings.new()
	f.settings.p07_faith_runs = true
	return f


static func run_ready(t: TestCase) -> void:
	t.begin("P07-T07 · 两项固定 ID；能不能开现读：双盾内容在 → 大地，狩猎神定义在 → 狩猎；初次全空 / 候选关着不给入口")
	var f := _flow()
	t.eq(T.IDS, ["earth.share_guard", "hunt.split_marks", "sun.carry", "brute.delay", "nature.graft", "skill.yield"] as Array[String], "六个固定 ID（大地沿用 T06；P07-T17 加日神、蛮神、自然、技巧）")
	t.eq(T.EARTH, P07TrialPickerEntries.EARTH_ID, "大地与 T06 同一个 ID")
	t.eq(T.ready_ids(f), T.IDS, "都能开")
	t.check(T.open(f), "给入口")
	var defs := f.faith_defs.duplicate()
	f.faith_defs.erase(&"hunt")
	t.eq(T.ready_ids(f), [T.EARTH, T.SUN, T.BRUTE, T.NATURE, T.SKILL] as Array[String], "狩猎神定义没了：只藏狩猎")
	for g in [&"sun", &"brute", &"nature", &"skill"]:
		f.faith_defs.erase(g)
	t.eq(T.ready_ids(f), [T.EARTH] as Array[String], "P07-T17：四位神的定义都没了：只剩大地")
	var items := f.items
	f.items = null
	t.eq([T.ready_ids(f), T.open(f)], [[] as Array[String], false], "全都开不了：初次不给入口")
	f.items = items
	f.faith_defs = defs
	f.settings.p07_faith_runs = false
	t.check(not T.open(f) and T.ready_ids(f).is_empty(), "候选关着：两项都不能开，不给入口")
	t.check(not T.ready(null, T.EARTH) and not T.ready(f, T.SUN) and not T.ready(_flow(), "sun.other"), "没有流程 / 候选关着 / 不认识的项：不算")
	t.eq(P07TrialPickerEntries.all(f.items).map(func(e: Dictionary) -> String: return String(e["id"])), [T.EARTH], "T06 自己的入口仍只给大地（不开新注册表）")


static func run_text(t: TestCase) -> void:
	t.begin("P07-T07 · 中英文：入口、狩猎题与三条已知条件、说明、从选单进大地的标题与返回键")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for k in T.TEXT:
			t.check(T.tx(k) != k and not T.tx(k).is_empty(), "%s：%s 有字" % [lang, k])
	UiText.lang = "zh"
	t.eq([T.tx("key"), T.tx("hunt_title"), T.tx("earth_tag"), T.tx("back_picker")], ["想试什么？", "一战里让护甲和恢复都下降", "大地 · 双盾试摆", "返回目标选单"], "卡面与裁定的字")
	UiText.lang = keep


static func run_clean(t: TestCase) -> void:
	t.begin("P07-T07 · 只读：问资格不取全局随机、不动物品编号与账号")
	var f := _flow()
	var uid0 := ItemInstance._next_uid
	var meta0 := JSON.stringify(f.meta.to_dict())
	seed(20261224)
	var want := randi()
	seed(20261224)
	for _i in 3:
		T.ready_ids(f)
		T.open(f)
	t.check(randi() == want and ItemInstance._next_uid == uid0 and JSON.stringify(f.meta.to_dict()) == meta0, "随机流、编号、账号都没动")
