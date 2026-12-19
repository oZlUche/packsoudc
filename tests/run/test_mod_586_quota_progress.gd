## MOD-586：补下限循环的有界副本 —— 原配置与原流程比类型和随机流；卡住配置只进副本；小图遍历对照。
extends RefCounted

const S := preload("res://core/run/mod_586/mod586_survey.gd")
const B := preload("res://core/run/mod_586/mod586_bounded.gd")
const EXITS := ["补够", "候选为空", "只有原类型", "达到有界上限"]


static func run_real_matches_original(t) -> void:
	for c in S.configs():
		if not c[2]:
			continue
		for s in [1, 2]:
			var r := S.compare(c[1], S.capture(c[1], s, false))
			t.check(bool(r.ran_original), "%s 种子 %d 原流程照跑" % [c[0], s])
			t.check(bool(r.same_types) and bool(r.same_state), "%s 种子 %d 类型与随机流一致" % [c[0], s])
			t.eq((r.loops as Array).size(), 0, "%s 种子 %d 下限全是 0，补缺没活干" % [c[0], s])


static func run_tight_matches_original(t) -> void:
	var worked := 0
	for s in [1, 2, 3]:
		var r := S.compare(S.tight(), S.capture(S.tight(), s, true))
		worked += (r.loops as Array).size()
		if bool(r.ran_original):
			t.check(bool(r.same_types) and bool(r.same_state), "三类各 1 种子 %d 类型与随机流一致" % s)
	t.check(worked > 0, "三类各 1 的补缺循环真的跑过")


static func run_stall_only_bounded(t) -> void:
	for s in S.STALL_SEEDS:
		var r := S.stall_case(s)
		t.check(not bool(r.original_ends), "种子 %d 原流程会原地打转，只进副本" % s)
		t.eq((r.loops as Array).size(), 5, "种子 %d 五环各一个精英补缺循环" % s)
		for row in r.loops:
			t.check(EXITS.has(row.exit), "种子 %d 退出原因合法" % s)
			t.check(row.exit != B.CAPPED, "种子 %d 没碰副本上限" % s)
		for row in r.noop_trace:
			t.check(not (row.eff as Array).is_empty(), "种子 %d 没进展那次仍有可改点" % s)
		t.check((r.rules as Dictionary).has("quota"), "种子 %d 后续校验报配额" % s)


static func run_trace_rows(t) -> void:
	var r := S.stall_case(1)
	t.check(not (r.trace as Array).is_empty(), "有逐次记录")
	for row in r.trace:
		t.check(int(row.deficit) > 0, "补缺数为正")
		t.check((row.pool as Array).has(row.pick), "抽中的点在原候选里")
		t.eq(bool(row.took), (row.eff as Array).has(row.pick), "改型生效 = 抽中有效候选")


static func run_why_matches_can_become(t) -> void:
	var cfg := S.tight()
	var cap := S.capture(cfg, 1, true)
	var b := B.new()
	S.replay(cfg, cap, b)
	var bad := 0
	for id in b._g.node_ids():
		for ty in [&"elite", &"rest", &"shop", &"battle"]:
			var why := b.why_not(id, ty)
			var can := b._can_become(id, ty)
			if why == "同型":
				bad += 0 if can or b._fixed.has(id) else 1
			elif (why == "") != can:
				bad += 1
	t.eq(bad, 0, "本卡的原因与 _can_become 一致")


static func run_tiny_against_brute(t) -> void:
	var rows := S.tiny_survey()
	var by := {}
	for r in rows:
		by[r.kind] = r
		t.eq(int(r.same), int(r.ran), "%s 原流程能结束的都与副本一致" % r.name)
	t.eq((by["只有原类型"].verdicts as Dictionary).get("无解", 0), S.TINY_SEEDS, "只有原类型：无解")
	var adj: Dictionary = by["动态禁邻"]
	t.check(int(adj.verdicts.get("有解却提前退出", 0)) > 0 and int(adj.verdicts.get("补够", 0)) > 0, "动态禁邻：有时补够、有时有解却提前退出")
	t.check(int(adj.tags.get("动态禁邻", 0)) > 0, "动态禁邻有标记")
	var con: Dictionary = by["多个类型抢最后一处"]
	t.check(int(con.tags.get("多个类型抢最后一处", 0)) > 0, "抢用有标记")
	t.check(int(con.verdicts.get("有解却提前退出", 0)) > 0, "抢用时有解却提前退出")
	var noop: Dictionary = by["尚有可改点但本次没进展"]
	t.eq(int(noop.verdicts.get("补够", 0)), S.TINY_SEEDS, "没进展但最后补够")
	t.check(int(noop.tags.get("尚有可改点但本次没进展", 0)) > 0, "没进展有标记")
	t.eq(String(by["判定未决"].brute.result), "未决", "大环遍历超预算记未决")
