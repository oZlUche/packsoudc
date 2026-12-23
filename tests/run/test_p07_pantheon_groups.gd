## P07-L1-13 万神院分组（[P07PantheonGroups]）核心：两组正好盖住 L1-06 的五项 + A2 的五项、不重不漏；
## 失效项回同组最近的可用项（先往后、再往前），整组都没了给空；不认识的项给空。
## A2：加的五项各自的资格、名字、标签（只有演练）；旧版马库斯不在任何一组。
extends RefCounted

const G := preload("res://core/run/p07/p07_pantheon_groups.gd")


static func run_members(t: TestCase) -> void:
	t.begin("P07-L1-13 · 两组盖住十项：神明（大地、狩猎、日神、压怒、接枝、让手）、无信角色（安德烈乌斯两种、占星师、拾荒者）")
	var all: Array = []
	for g in G.GROUPS:
		all.append_array(G.MEMBERS[g])
	var want: Array = Array(P07PantheonPlay.IDS) + Array(G.EXTRA) + Array(P07PantheonMarcus.IDS)     # L1-23：角色组并列马库斯两项
	all.sort()
	want.sort()
	t.eq(all, want, "两组合起来 = 目录五项 + A2 五项 + L1-23 两项")
	t.eq(G.GROUPS.map(func(g: StringName) -> int: return (G.MEMBERS[g] as Array).size()), [6, 6], "神明六项、角色四项 + L1-23 马库斯两项")
	for id in want:
		var n := G.GROUPS.filter(func(g: StringName) -> bool: return (G.MEMBERS[g] as Array).has(id)).size()
		t.eq(n, 1, "%s 只在一组" % id)
	t.eq([G.group_of(P07PantheonPlay.HUNT), G.group_of(P07PantheonPlay.OPENER), G.group_of(G.SKILL), G.group_of(G.STAR), G.group_of(&"nobody")],
		[G.GODS, G.ROLES, G.GODS, G.ROLES, &""], "认组；不认识的给空")
	t.eq([G.group_of(&"marcus"), G.group_of(&"marcus_formation")], [&"", &""], "旧版马库斯不在任何一组（按马库斯复审跳过）")
	t.eq(G.AT[G.SKILL], "a1_five", "让手从卡面指定的 a1_five 开")


static func run_extras(t: TestCase) -> void:
	t.begin("P07-L1-13 · A2 加的五项：神的三项要神的定义在，角色两项自带样本；名字、只有演练的标签；行接在 L1-06 五项后面，L1-06 五项原样")
	var flow := GameFlow.new()
	flow.faith_defs = FaithDef.load_all()
	flow.meta = MetaState.new()     # 构造：空账号（L1-06 五项的标签只读它）
	flow.settings = GameSettings.new()
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	for id in G.EXTRA:
		t.check(G.extra_ready(flow, id), "%s：能演练" % id)
	t.check(not G.extra_ready(flow, P07PantheonPlay.EARTH) and not G.extra_ready(null, G.STAR), "不是 A2 的项 / 没有流程：不算")
	t.eq(G.extra_tags(G.BRUTE), [P07PantheonPlay.TAG_PRACTICE] as Array[String], "神的项：只标「仅演练」（本档出征没接）")
	t.eq(G.extra_tags(G.SCAVENGER), [P07PantheonPlay.TAG_ROLE, P07PantheonPlay.TAG_PRACTICE] as Array[String], "角色的项：角色演练 + 仅演练")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq(G.extra_name(flow, G.NATURE), Names.of(flow.faith_defs[G.NATURE] as FaithDef), "%s：接枝那一行用自然神的名字" % lang)
		t.eq([G.extra_name(flow, G.STAR), G.extra_name(flow, G.SCAVENGER)], [G.tx("n_star"), G.tx("n_scavenger")], "%s：角色的名字" % lang)
		for id in G.EXTRA:
			t.check(G.tx("m_" + String(id)) != "m_" + String(id) and G.tx("c_" + String(id)) != "c_" + String(id), "%s：%s 有一句玩法和一句选择" % [lang, id])
	UiText.lang = keep
	var rows := G.all_rows(flow)
	var ids: Array = rows.map(func(r: Dictionary) -> StringName: return StringName(String(r["id"])))
	var base: Array = P07PantheonPlay.rows(flow).map(func(r: Dictionary) -> StringName: return StringName(String(r["id"])))
	t.eq(ids.slice(0, base.size()), base, "L1-06 的行原样在前")
	t.eq(ids.slice(base.size()), Array(G.EXTRA), "A2 五项接在后面")
	flow.faith_defs.erase(G.SKILL)
	t.check(not G.extra_ready(flow, G.SKILL) and not G.all_rows(flow).any(func(r: Dictionary) -> bool: return StringName(String(r["id"])) == G.SKILL), "技巧神定义没了：让手不列")
	t.eq(G.rows(flow, G.GODS).map(func(r: Dictionary) -> String: return String(r["id"])).has("skill"), false, "神明组也不列")
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false
	t.check(not G.open(flow), "候选开关关着：不给目录")


static func run_nearest(t: TestCase) -> void:
	t.begin("P07-L1-13 · 失效项回同组最近的可用项：先往后、再往前；整组没了给空；还在就是它自己")
	var E := P07PantheonPlay.EARTH
	var H := P07PantheonPlay.HUNT
	var S := P07PantheonPlay.SUN
	var F := P07PantheonPlay.FAITHLESS
	var O := P07PantheonPlay.OPENER
	t.eq(G.nearest(H, [E, H, S, F, O]), H, "还在：就是它")
	t.eq(G.nearest(H, [E, S, F, O]), S, "狩猎没了：往后给日神")
	t.eq(G.nearest(S, [E, H, F, O]), H, "日神没了（组尾）：往前给狩猎")
	t.eq(G.nearest(E, [S, F]), S, "大地、狩猎都没了：给日神")
	t.eq(G.nearest(O, [E, H, S, F]), F, "先手演练没了：给同组的门道演练")
	t.eq(G.nearest(F, [E, H, S]), &"", "角色组整组没了：给空（不跨组）")
	t.eq(G.nearest(&"nobody", [E]), &"", "不认识：给空")
