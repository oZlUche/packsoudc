## P07-L1-13 万神院分组（[P07PantheonGroups]）核心：两组正好盖住 L1-06 的五项、不重不漏、顺序同目录；
## 失效项回同组最近的可用项（先往后、再往前），整组都没了给空；不认识的项给空。
extends RefCounted

const G := preload("res://core/run/p07/p07_pantheon_groups.gd")


static func run_members(t: TestCase) -> void:
	t.begin("P07-L1-13 · 两组盖住五项：神明（大地、狩猎、日神）、无信角色（安德烈乌斯的两种演练），顺序同目录")
	var all: Array = []
	for g in G.GROUPS:
		all.append_array(G.MEMBERS[g])
	t.eq(all, Array(P07PantheonPlay.IDS), "两组按顺序接起来 = 目录五项")
	t.eq(G.GROUPS.map(func(g: StringName) -> int: return (G.MEMBERS[g] as Array).size()), [3, 2], "神明三项、角色两项")
	for id in P07PantheonPlay.IDS:
		var n := G.GROUPS.filter(func(g: StringName) -> bool: return (G.MEMBERS[g] as Array).has(id)).size()
		t.eq(n, 1, "%s 只在一组" % id)
	t.eq([G.group_of(P07PantheonPlay.HUNT), G.group_of(P07PantheonPlay.OPENER), G.group_of(&"nobody")], [G.GODS, G.ROLES, &""], "认组；不认识的给空")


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
