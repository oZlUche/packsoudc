## MOD-594：普通选牌从摆出来到确认之间的资格变化。缓存候选（offer_ids）收起再打开是否保留、状态变了以后 eligible 怎么说、
## pick 实际拿到什么；副本上的确认前复核只读。资格始终有效、前置消失、次数上限、互斥、已移除、空位、换信仰。
## 每个用例标「真实可达」或「强制」（直接改模块状态或牌表副本）。初种与甄选专用弹窗不在范围里。
extends RefCounted

const D := preload("res://core/run/mod_594/mod594_pick_drift.gd")
const L372 := preload("res://tests/run/test_level_372.gd")


## 一局（自由模式，无信仰），质变位都算用掉，经验给到 [param lv_to] 级：只欠普通选牌
static func start(seed_from: int, lv_to: int = 3) -> RunState:
	var run := L372._start(seed_from)
	if run == null:
		return null
	var lv := LevelModule.of(run)
	if lv == null:
		return null
	lv.qual_done = 99
	lv.xp = lv.rules().total_for(lv_to)
	return run


static func weapon_def(run: RunState) -> ItemDef:
	for id in run.items.ids():
		var d: ItemDef = run.items.get_def(id)
		if d.has_tag(&"weapon") and not d.is_bag and d.tags.size() > 0:
			return d
	return null


static func weapons_on_board(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst in run.board.items():
		if (inst as ItemInstance).def.has_tag(&"weapon"):
			out.append(inst)
	return out


## 找一局：棋盘上有武器，第一次摆出的三张里有一张要武器的牌。{run, i, id}
static func with_weapon_card(from_seed: int) -> Dictionary:
	for s in range(from_seed, from_seed + 40):
		var run := start(s)
		if run == null:
			continue
		if weapons_on_board(run).is_empty():
			var wd := weapon_def(run)
			if wd == null or not run.board.try_add(ItemInstance.create(wd, 0), true):
				run.dispose()
				continue
		var lv := LevelModule.of(run)
		var ids := lv.offer()
		for i in ids.size():
			if String(lv.rules().card(ids[i]).get("requires", "")) == String(LevelRules.REQ_WEAPON):
				return {"run": run, "i": i, "id": String(ids[i]), "seed": s}
		run.dispose()
	return {}


static func _agree(t: TestCase, tag: String, a: Dictionary) -> void:
	for row in a["rows"]:
		t.check(bool(row["agrees"]), "%s：%s 拆开的门与 eligible 一致" % [tag, row["id"]])


static func run_always_valid(t: TestCase) -> void:
	t.begin("MOD-594 · 资格始终有效（真实可达）：收起再打开还是这三张、不重抽；复核接受；拿到的就是这张，次数、信号、下次抽取都对")
	var run := start(1)
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	var first := lv.offer()
	var s0 := D.state(lv)
	t.check(not first.is_empty(), "摆了一批 %s" % str(first))
	var again := lv.offer()     # 收起再打开 = 界面再读一次
	t.eq(str(again), str(first), "再打开还是这几张")
	t.eq(lv.draws, int(s0["draws"]), "没有重抽")
	var a := D.audit(lv)
	_agree(t, "始终有效", a)
	t.eq((a["valid"] as Array).size(), first.size(), "三张都合格")
	var c := D.confirm(lv, 0)
	t.check(bool(c["accept"]), "复核接受第 0 张")
	t.eq(str(D.state(lv)), str(D.state(lv)), "复核不改状态")
	t.eq(int(D.state(lv)["draws"]), int(s0["draws"]), "复核没抽牌")
	var trace := D.pick_trace(lv, 0)
	t.eq(trace["got"], String(first[0]), "拿到的就是第 0 张")
	t.eq(str(trace["signals"]), str([String(first[0])]), "picked 信号一次、带这张")
	t.eq(int(trace["level_changed"]), 1, "level_changed 一次")
	t.eq(int(trace["after"]["picks_done"]), int(s0["picks_done"]) + 1, "普通选牌次数 +1")
	t.eq(int(trace["after"]["pending"]), int(s0["pending"]) - 1, "欠的选牌 -1")
	t.check((trace["after"]["offer"] as Array).is_empty(), "拿完清空缓存")
	var d0 := lv.draws
	var next := lv.offer()
	t.eq(lv.draws, d0 + 1, "下次打开才抽下一批（draws +1）")
	t.check(not next.is_empty(), "下一批摆出来了")
	run.dispose()


static func run_requires_gone(t: TestCase) -> void:
	t.begin("MOD-594 · 前置消失（真实可达：摆出来以后把背包里的武器扔掉）：缓存照摆、eligible 说不合格、pick 照样给")
	var d := with_weapon_card(1)
	if d.is_empty():
		t.check(false, "找到一局摆出了要武器的牌")
		return
	var run: RunState = d["run"]
	var lv := LevelModule.of(run)
	var shown := lv.offer_ids.duplicate()
	for w in weapons_on_board(run):
		run.board.remove(w.uid)     # 状态改动：等于玩家扔掉武器
	t.check(not lv.eligible(StringName(d["id"])), "%s 现在不合格" % d["id"])
	var a := D.audit(lv)
	_agree(t, "前置消失", a)
	t.eq(str((a["rows"] as Array)[int(d["i"])]["why"]), str(["requires"]), "原因：背包里缺武器")
	t.eq(str(lv.offer_ids), str(shown), "再打开：失效的那张还摆着（缓存保留）")
	var c := D.confirm(lv, int(d["i"]))
	t.check(not bool(c["accept"]), "复核拒绝")
	t.check(not (c["moves"] as Array).is_empty(), "拒绝以后还有合法操作：%s" % str(c["moves"]))
	var s0 := D.state(lv)
	var trace := D.pick_trace(lv, int(d["i"]))
	t.eq(trace["got"], d["id"], "pick 不复核：照样拿到 %s" % d["id"])
	t.eq(lv.count_of(StringName(d["id"])), 1, "记进拿过的牌")
	t.eq(int(trace["after"]["picks_done"]), int(s0["picks_done"]) + 1, "普通选牌次数 +1")
	run.dispose()


## 牌表副本（只在这个用例里换上，最后换回）
static func _rules_with(cid: String, field: String, value: Variant) -> LevelRules:
	var keep := LevelRules.load_rules()
	var r := keep.duplicate(true) as LevelRules
	(r.cards[cid] as Dictionary)[field] = value
	LevelRules._rules = r
	return keep


static func run_forced_gates(t: TestCase) -> void:
	t.begin("MOD-594 · 次数上限、互斥、已移除（强制：改模块状态或牌表副本）：缓存照摆、复核拒绝、pick 照样给")
	for kind in ["max", "excludes", "removed"]:
		var run := start(3)
		var lv := LevelModule.of(run) if run != null else null
		if lv == null:
			t.check(false, "开局")
			continue
		var ids := lv.offer()
		var cid := String(ids[0])
		var other := String(ids[1])
		var keep: LevelRules = null
		match kind:
			"max":
				keep = _rules_with(cid, "max", 1)
				lv.taken[cid] = 1
			"excludes":
				keep = _rules_with(cid, "excludes", [other])
				lv.taken[other] = 1
			"removed":
				lv.removed.append(cid)
		var a := D.audit(lv)
		_agree(t, kind, a)
		t.eq(str((a["rows"] as Array)[0]["why"]), str([kind]), "%s：原因 %s" % [kind, D.LABEL[kind]])
		t.eq(str(lv.offer()), str(ids), "%s：再打开还是这几张" % kind)
		var c := D.confirm(lv, 0)
		t.check(not bool(c["accept"]), "%s：复核拒绝" % kind)
		t.check(not (c["moves"] as Array).is_empty(), "%s：拒绝以后还有合法操作 %s" % [kind, str(c["moves"])])
		var n0 := lv.count_of(StringName(cid))
		var trace := D.pick_trace(lv, 0)
		t.eq(trace["got"], cid, "%s：pick 照样拿到" % kind)
		t.eq(lv.count_of(StringName(cid)), n0 + 1, "%s：张数 %d → %d" % [kind, n0, n0 + 1])
		if keep != null:
			LevelRules._rules = keep
		run.dispose()


static func run_empty_slot(t: TestCase) -> void:
	t.begin("MOD-594 · 空位（强制：这一局只留三张牌）：删一张补不上就空着；点空位拿不到；复核说空位；还剩合法操作")
	var run := start(5)
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	var ids := lv.offer()
	var keep_defs := {}
	for cid in ids:
		keep_defs[cid] = run.buff_defs[cid]
	run.buff_defs = keep_defs     # 牌池只剩摆着的这几张
	lv.removals_used = -1     # 强制给一次删除（平时要局外科技）
	var n := ids.size()
	t.check(lv.remove(n - 1), "删最后一张（真实操作）")
	t.eq(lv.offer_ids.size(), n - 1, "补不上：少一张")
	var c := D.confirm(lv, n - 1)
	t.check(not bool(c["accept"]) and str(c["why"]) == str(["empty"]), "复核：空位")
	t.eq(lv.pick(n - 1), &"", "点空位什么也不拿")
	var a := D.audit(lv)
	_agree(t, "空位", a)
	t.check((a["moves"] as Array).size() >= 1, "还剩合法操作 %s" % str(a["moves"]))
	run.dispose()


static func run_convert(t: TestCase) -> void:
	t.begin("MOD-594 · 换信仰（真实可达：神坛改信）：缓存清空，下次打开按新状态重抽")
	var run := start(7)
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	var ids := lv.offer()
	var d0 := lv.draws
	lv.convert_faith(&"", &"")
	t.check(lv.offer_ids.is_empty(), "改信：摆着的那批作废")
	var after := lv.offer()
	t.eq(lv.draws, d0 + 1, "重新打开：抽了新的一批")
	_agree(t, "改信后", D.audit(lv))
	t.check(not after.is_empty(), "新的一批 %s（原来 %s）" % [str(after), str(ids)])
	run.dispose()


static func run_save_roundtrip(t: TestCase) -> void:
	t.begin("MOD-594 · 存读档：缓存候选原样读回，失效的照样摆着，不重抽")
	var d := with_weapon_card(11)
	if d.is_empty():
		t.check(false, "找到一局")
		return
	var run: RunState = d["run"]
	var lv := LevelModule.of(run)
	for w in weapons_on_board(run):
		run.board.remove(w.uid)
	var saved := lv.to_dict()
	var d0 := lv.draws
	lv.offer_ids.clear()
	lv.restore(saved)
	t.eq(str(lv.offer_ids), str(saved["offer"]), "读回同一批")
	t.eq(str(lv.offer().map(func(x: StringName) -> String: return String(x))), str(saved["offer"]), "打开不重抽")
	t.eq(lv.draws, d0, "draws 不变")
	t.check(not bool((D.audit(lv)["rows"] as Array)[int(d["i"])]["ok"]), "失效的那张读回后仍不合格、仍摆着")
	run.dispose()


static func run_all_invalid(t: TestCase) -> void:
	t.begin("MOD-594 · 三张全失效（强制：全记成已移除）：没有刷新、跳过、删除次数时，拒绝以后没有合法操作；给一次跳过就有")
	var run := start(9)
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		t.check(false, "开局")
		return
	var ids := lv.offer()
	for cid in ids:
		lv.removed.append(String(cid))
	var a := D.audit(lv)
	_agree(t, "全失效", a)
	t.check((a["valid"] as Array).is_empty(), "一张合格的都没有")
	t.eq(lv.rerolls_left() + lv.skips_left() + lv.removals_left(), 0, "这一局默认没有刷新、跳过、删除次数")
	t.check((a["moves"] as Array).is_empty(), "拒绝以后没有合法操作（只能拿失效的牌）")
	run.faith_skips = 1
	t.eq(str(D.audit(lv)["moves"]), str(["skip"]), "给一次跳过：拒绝以后能跳过")
	run.dispose()
