## P07-L2-07 A1 star change ([P07StarReroll], [P07StarRerollMaps], [P07StarRerollPractice]) on the practice's three
## sample maps: which nodes may be picked and why the others may not, what a node may become with the map's own
## weights (hand counted: 2/7, 1/7 ...), the draw, the two uses a chapter, refusals that spend nothing (busy, special
## points only, a battle-only pool, a failed build), the rebuild without old content, save and load, and the practice
## leaving the uid counter, the global random stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _why(p: P, far: bool = false) -> Dictionary:
	var out := {}
	for row in p.rows(far):
		out[int(row["id"])] = String(row["why"])
	return out


## The chances as {type: [weight, total]}
static func _chances(p: P, id: int, opts: Dictionary = {}) -> Dictionary:
	var out := {}
	for c in p.preview(id, opts)["chances"]:
		out[String(c[0])] = [int(c[1]), int(c[2])]
	return out


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


static func _graph_json(p: P) -> String:
	return JSON.stringify(p.graph().to_dict())


static func run_sources(t: TestCase) -> void:
	t.begin("改星 · 地图来源：每张样图读自己的随机权重，不把占位池套到全部地图")
	for key in M.ALL:
		var p := P.open(key)
		var src := String(M.SOURCE[key])
		var f := FileAccess.open("res://" + M.SOURCE_FILE % src, FileAccess.READ)
		t.check(f != null, "%s：读得到 %s" % [key, M.SOURCE_FILE % src])
		if f == null:
			continue
		var raw: Dictionary = JSON.parse_string(f.get_as_text())["random_weights"]
		var w := p.weights()
		t.eq(w.size(), raw.size(), "%s：权重表与 %s 一样多项" % [key, src])
		for k in raw:
			t.eq(int(w.get(k, -1)), int(raw[k]), "%s：%s 的权重 = %s.json 里的 %d" % [key, k, src, int(raw[k])])
		t.eq(String(p.events().rules.id), src, "%s：节点规则是 %s" % [key, src])
	t.eq(_ints(P.open(M.FULL).weights()), {"battle": 3, "search": 2, "event": 2, "shop": 1, "rest": 1, "chest": 1}, "全池样图 = 标准池 3/2/2/1/1/1")
	t.eq(_ints(P.open(M.BATTLE_ONLY).weights()), {"battle": 1}, "仅战斗样图 = 试玩切片池，只有战斗")


static func run_targets(t: TestCase) -> void:
	t.begin("改星 · 从哪里改：最短已知可通行路两条边内，普通池、已知、未访、未结、未改；其余写明原因")
	var p := P.open(M.FULL, [P.S_FAR])
	t.eq(p.here(), 0, "站在出生点")
	t.eq(p.left(), 2, "每章 2 次")
	t.eq(p.skill_why(), R.W_OK, "可以用")
	var why := _why(p)
	var expect := {0: R.N_STRUCTURAL, 1: R.N_OK, 2: R.N_VISITED, 3: R.N_UNKNOWN, 4: R.N_GUARD, 5: R.N_OK, 6: R.N_OK,
		7: R.N_SPECIAL, 8: R.N_PROGRESS, 9: R.N_NEEDS_FAR, 10: R.N_NEEDS_FAR, 11: R.N_FAR, 12: R.N_STRUCTURAL,
		13: R.N_FAR, 14: R.N_HUNTER, 15: R.N_SPECIAL, 16: R.N_STASH, 17: R.N_ANCHOR, 18: R.N_UNRESOLVED, 19: R.N_NEEDS_FAR}
	for id in expect:
		t.eq(why.get(id, "?"), expect[id], "点 %d：%s" % [id, expect[id] if expect[id] != "" else "可选"])
	var dist := {}
	for row in p.rows():
		dist[int(row["id"])] = int(row["dist"])
	t.eq([dist[1], dist[5], dist[6], dist[9], dist[10], dist[11]], [1, 2, 2, 3, 3, 4], "距离按边数：1 / 2 / 2 / 3 / 3 / 4")
	t.eq(dist[19], 3, "19 号贴着出生点，但那条路只能从 19 走过来：可通行最短路是 3 条边")
	t.check(p.graph().edge_between(0, 19) != null, "0 与 19 之间确实有一条路（单向）")
	var far := _why(p, true)
	for id in [9, 10, 19]:
		t.eq(far[id], R.N_OK, "带远引：恰好 3 条边的点 %d 可选" % id)
	t.eq(far[8], R.N_PROGRESS, "带远引：8 号搜过一次，仍不可选")
	t.eq(far[11], R.N_FAR, "带远引：4 条边仍太远")
	var no_far := P.open(M.FULL)
	t.eq(no_far.preview(9, {"far": true})["why"], P.X_NOT_HELD, "没带远引不能按 3 条边选")
	# 唯一的商店受保护；另有两处休息，休息不算唯一
	t.eq(R.count_of(p.graph(), &"shop"), 1, "全图只有 4 号一处商店")
	t.eq(R.count_of(p.graph(), &"rest"), 2, "休息有两处（9、13）")
	# 走一步后按新位置算
	t.eq(p.step_to(1)["why"], "", "走到 1 号")
	var after := _why(p)
	t.eq(after[1], R.N_HERE, "人站在 1 号上")
	t.eq(after[0], R.N_STRUCTURAL, "出生点仍是结构点")
	t.eq(after[10], R.N_OK, "从 1 号起，10 号只差 2 条边，不用远引")


static func run_tables(t: TestCase) -> void:
	t.begin("改星 · 替代概率：剔除原类和违法替代，再按本图剩余权重归一")
	var p := P.open(M.FULL, [P.S_FAR])
	t.eq(_chances(p, 1), {"search": [2, 7], "event": [2, 7], "shop": [1, 7], "rest": [1, 7], "chest": [1, 7]},
		"1 号战斗：去掉战斗，搜索、事件各 2/7，商店、休息、宝箱各 1/7")
	t.eq(_chances(p, 6), {"search": [2, 6], "event": [2, 6], "shop": [1, 6], "chest": [1, 6]},
		"6 号战斗挨着 9 号休息：休息不能挨休息，剩下 2/6、2/6、1/6、1/6")
	t.eq(_chances(p, 5), {"battle": [3, 8], "search": [2, 8], "shop": [1, 8], "rest": [1, 8], "chest": [1, 8]},
		"5 号事件：去掉事件，战斗 3/8")
	t.eq(_chances(p, 10, {"far": true}), {"battle": [3, 8], "search": [2, 8], "event": [2, 8], "shop": [1, 8]},
		"10 号宝箱在高危区（2 > 1）：不能变成喘气的休息，宝箱自己去掉")
	t.eq(_chances(p, 9, {"far": true}), {"battle": [3, 9], "search": [2, 9], "event": [2, 9], "shop": [1, 9], "chest": [1, 9]},
		"9 号休息：去掉休息，其余五类按 3/2/2/1/1")
	var pv := p.preview(1)
	t.eq([String(pv["from"]), int(pv["dist"]), int(pv["left"])], ["battle", 1, 2], "预览写原点类型、距离和剩余次数")
	# 抽取频率对照（手算期望，不是输出自比）
	var counts := {}
	var table := R.table(p.graph(), p.graph().get_node(1), p.weights())
	for s in 7000:
		var got := String(R.pick_one(table, R.stream(s, 1, 1)))
		counts[got] = int(counts.get(got, 0)) + 1
	for k in ["search", "event"]:
		t.check(absi(int(counts.get(k, 0)) - 2000) < 150, "7000 次抽 1 号：%s 约 2000 次（%d）" % [k, int(counts.get(k, 0))])
	for k in ["shop", "rest", "chest"]:
		t.check(absi(int(counts.get(k, 0)) - 1000) < 120, "7000 次抽 1 号：%s 约 1000 次（%d）" % [k, int(counts.get(k, 0))])
	t.check(not counts.has("battle"), "抽不到原类战斗")
	# 同一次改星总抽到同一个
	t.eq(R.pick_one(table, R.stream(P.SEED, 1, 1)), R.pick_one(table, R.stream(P.SEED, 1, 1)), "同种子、同章、同点抽到同一个")


static func run_confirm(t: TestCase) -> void:
	t.begin("改星 · 确认才扣 1 次并立即揭晓；取消不扣；本章锁点；两次用完")
	var p := P.open(M.FULL)
	var before := _graph_json(p)
	var log_n := (p.record["log"] as Array).size()
	p.preview(1)
	p.preview(5)
	t.eq(p.left(), 2, "看过两处、没有确认：一次不扣")
	t.eq(_graph_json(p), before, "看过之后地图一字不差")
	t.eq((p.record["log"] as Array).size(), log_n, "看不留记录")
	var old: Dictionary = p.graph().get_node(1).content.duplicate(true)
	t.check(EnemyKit.has_enemy(old), "1 号原来有一名敌人")
	var r := p.confirm(1)
	t.eq(String(r["why"]), "", "确认成功")
	t.eq(p.left(), 1, "扣 1 次，剩 1")
	t.check(bool(r["applied"]), "单个结果、没有悔棋：立即生效")
	var to := String((r["types"] as Array)[0])
	t.eq(to, "rest", "这一次（种子 %d）1 号抽到休息" % P.SEED)
	var n := p.graph().get_node(1)
	t.eq(String(NodeEvents.effective_type(n)), "rest", "1 号现在是休息点")
	t.eq(n.type, &"battle", "生成时的类型不动，按内容的 resolved_type 算")
	for k in ["enemy", "strength", "board", "items", "build", "spoils"]:
		t.check(not n.content.has(k), "旧敌人的 %s 没有留下" % k)
	t.eq(String(n.content.get("event", "")), "rest_default", "按休息点自己的规则配事件")
	t.check(not n.is_visited(), "改过的点照旧没去过")
	var c: Dictionary = p.record["changed"]["1:1"]
	t.eq([c["id"], c["from"], c["to"], c["kept"], c["chapter"], c["dist"]], [1, "battle", "rest", false, 1, 1], "记下（键 第 1 章:1 号）：从战斗改成休息、1 条边")
	# 锁点
	t.eq(String(p.confirm(1)["why"]), R.N_CHANGED, "同一点本章不能再改")
	t.eq(p.left(), 1, "被拒不扣")
	t.eq(_why(p)[1], R.N_CHANGED, "列表里写「已改过」")
	# 邻点跟着变：1 号成了休息，5 号不能再变休息
	t.eq(_chances(p, 5), {"battle": [3, 7], "search": [2, 7], "shop": [1, 7], "chest": [1, 7]},
		"5 号挨着新休息点：休息出局，剩 3/7、2/7、1/7、1/7")
	t.eq(String(p.confirm(5)["why"]), "", "第二次")
	t.eq(p.left(), 0, "用完")
	t.eq(p.skill_why(), R.W_NO_USES, "两次用完，技能关闭")
	t.eq(String(p.confirm(6)["why"]), R.W_NO_USES, "第三次被拒")
	t.eq(R.used(p.record, 1), 2, "本章只扣了 2 次")


static func run_free(t: TestCase) -> void:
	t.begin("改星 · 全特殊、仅战斗、生成失败、战斗中等时刻：都不扣次数")
	var s := P.open(M.SPECIAL_ONLY)
	t.eq(s.skill_why(), R.W_NO_TARGET, "全特殊点：没有可改的点")
	for row in s.rows(true):
		t.check(String(row["why"]) in [R.N_STRUCTURAL, R.N_SPECIAL], "全特殊图点 %d：%s" % [int(row["id"]), String(row["why"])])
	t.eq(String(s.confirm(1)["why"]), R.N_SPECIAL, "硬点特殊事件被拒")
	t.eq(s.left(), 2, "不扣")
	var b := P.open(M.BATTLE_ONLY)
	t.eq(b.skill_why(), R.W_NO_TARGET, "仅战斗池：去掉战斗后没有可抽的")
	t.eq(_why(b)[1], R.N_NO_CANDIDATE, "1 号战斗：没有可变成的")
	t.eq(_why(b)[4], R.N_SPECIAL, "4 号固定休息点：特殊")
	t.eq(b.preview(1)["chances"], [], "1 号的替代表是空的")
	t.eq(String(b.confirm(1)["why"]), R.N_NO_CANDIDATE, "确认被拒")
	t.eq(b.left(), 2, "不扣")
	# 生成失败：构造一张没有敌人池的样图，10 号抽到战斗，造不出敌人
	var f := P.open(M.FULL, [P.S_FAR], {"no_enemies": true})
	var before := _graph_json(f)
	var r := f.confirm(10, {"far": true})
	t.eq(String(r["why"]), P.X_BUILD, "10 号抽到战斗却造不出敌人：生成失败")
	t.eq(str(r["types"]), str([&"battle"]), "抽到的是战斗")
	t.eq(f.left(), 2, "退回次数")
	t.eq(_graph_json(f), before, "地图原样（10 号仍是原来的宝箱）")
	t.check(not R.changed_at(f.record, 10), "没有锁点")
	t.eq(String((f.record["log"] as Array).back()["act"]), "fail", "记一笔失败")
	# 同一点在有敌人池的世界里能改成战斗，敌人是按战斗规则新造的
	var g := P.open(M.FULL, [P.S_FAR])
	var r2 := g.confirm(10, {"far": true})
	var n10 := g.graph().get_node(10)
	t.eq([String(r2["why"]), String(NodeEvents.effective_type(n10))], ["", "battle"], "有敌人池：10 号改成战斗")
	t.check(EnemyKit.has_enemy(n10.content), "按战斗规则新造了敌人")
	t.check(not n10.content.has("chest"), "旧宝箱不留")
	# 战斗、移动、事件、选牌时
	var busy := [
		[R.W_BATTLE, func(x: P) -> void: x.events().pending_battle = {"node": 1}],
		[R.W_MOVING, func(x: P) -> void: x.travel().held = {"intent": MoveIntent.step(0, 1, 1), "first": true}],
		[R.W_EVENT, func(x: P) -> void: x.events().pending = {"node": 0, "event": "x", "type": "spawn"}],
		[R.W_PICKING, func(x: P) -> void: x.picking = true],
	]
	for row in busy:
		var q := P.open(M.FULL)
		(row[1] as Callable).call(q)
		t.eq(q.skill_why(), String(row[0]), "%s 时不能用" % String(row[0]))
		t.eq(String(q.confirm(1)["why"]), String(row[0]), "%s 时确认被拒" % String(row[0]))
		t.eq(q.left(), 2, "%s：不扣" % String(row[0]))


static func run_save(t: TestCase) -> void:
	t.begin("改星 · 存退恢复：次数、锁点、改后的点原样，读档不重抽")
	var p := P.open(M.FULL)
	p.confirm(1)
	var d: Variant = JSON.parse_string(JSON.stringify(p.to_dict()))
	var q := P.restore(d)
	t.eq(q.left(), 1, "读回来剩 1 次")
	t.eq(_graph_json(q), _graph_json(p), "地图一字不差")
	t.check(R.changed_at(q.record, 1), "1 号仍锁着")
	t.eq(String(q.confirm(1)["why"]), R.N_CHANGED, "读档后不能再改 1 号")
	t.eq(String(q.confirm(5)["why"]), "", "读档后改 5 号")
	var p2 := P.open(M.FULL)
	p2.confirm(1)
	p2.confirm(5)
	t.eq(_graph_json(q), _graph_json(p2), "读档再改 5 号 = 不存档连着改")
	t.eq(q.here(), 0, "人还在出生点")


static func run_old_path(t: TestCase) -> void:
	t.begin("改星 · 旧路径对照与隔离：不用技能地图不动；uid 计数、全局随机流、user:// 不动")
	var files := _user_files()
	seed(4242)
	var mark := randi()
	seed(4242)
	var uid := ItemInstance._next_uid
	var fresh := P.open(M.FULL)
	var plain := M.world(M.FULL)
	t.eq(_graph_json(fresh), JSON.stringify((plain["graph"] as MapGraph).to_dict()), "开演练不用技能：地图与样图本身一样")
	fresh.step_to(1)
	(plain["travel"] as MapTravel).step_to(1)
	t.eq(JSON.stringify(fresh.travel().to_dict()), JSON.stringify((plain["travel"] as MapTravel).to_dict()), "走一步与原样一样")
	var used := P.open(M.FULL, [P.S_FAR])
	used.confirm(1)
	used.confirm(10, {"far": true})
	var failed := P.open(M.FULL, [P.S_FAR], {"no_enemies": true})
	failed.confirm(10, {"far": true})
	t.eq(ItemInstance._next_uid, uid, "物品编号计数器没动")
	t.eq(randi(), mark, "全局随机流没动")
	t.eq(_user_files(), files, "user:// 没有写入或新增")
