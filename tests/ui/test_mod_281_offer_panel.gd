## MOD-281：真实选牌窗（通用牌）上的刷新、移除、跳过绑这一轮：旧牌回调不认、连点跳过只结一次、次数耗尽不扣、小池空位、关窗再开、读档后旧回调
extends RefCounted

const Q := preload("res://core/run/mod_224/mod224_offer_actions.gd")
const T224 := preload("res://tests/run/test_mod_224_offer_actions.gd")


## 开一局（刷新 2、跳过 2、移除 1，欠两次普通选牌），窗挂上，钟换成假的
static func _open(root: Node, now: Array) -> Dictionary:
	var run := T224.start(3, false)
	if run == null:
		return {}
	var lv := LevelModule.of(run)
	var hits := [0]
	lv.level_changed.connect(func(): hits[0] += 1)
	var panel := LevelPickPanel.new(lv)
	panel.clock = func() -> int: return int(now[0])
	root.add_child(panel)
	return {"run": run, "lv": lv, "panel": panel, "hits": hits}


static func _btn(panel: LevelPickPanel, i: int) -> Button:
	return panel._cards.get_child(i) as Button


static func _later(now: Array) -> void:
	now[0] = int(now[0]) + LevelPickPanel.GUARD_MS + 100


static func _close(o: Dictionary) -> void:
	var panel: LevelPickPanel = o.get("panel", null)
	if panel != null and is_instance_valid(panel):
		panel.queue_free()
	var run: RunState = o.get("run", null)
	if run != null:
		run.dispose()


static func frame_refresh_then_old_remove(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 刷新后旧删除：上一批的牌回调不认（新一批同名同位也不认）；新一批的牌照删，只扣一次、只发一次 level_changed")
	var now := [1000]
	var o := _open(root, now)
	if o.is_empty():
		t.check(false, "开局")
		return
	var lv: LevelModule = o["lv"]
	var panel: LevelPickPanel = o["panel"]
	var hits: Array = o["hits"]
	t.eq(lv.draws > 0 and lv.offer_ids.size() == panel._cards.get_child_count(), true, "摆出来一批（窗自己摆的）")
	panel.toggle_remove()
	var old_btn := _btn(panel, 1)
	var old_cid := StringName(lv.offer_ids[1])
	var draws0 := lv.draws
	panel.reroll()
	t.eq([lv.rerolls_used, hits[0], lv.draws, bool(panel.last_op.get("ok", false))], [1, 1, draws0 + 1, true], "刷新成了：扣一次、发一次、抽一次")
	t.check(not panel.removing, "刷新后退出删除模式")
	if not lv.offer_ids.has(String(old_cid)):
		lv.offer_ids[1] = String(old_cid)     # 新一批第 2 张恰好同名
		panel.rebuild()
	_later(now)
	panel.toggle_remove()
	var before := T224.brief(lv)
	old_btn.pressed.emit()
	t.eq(T224.brief(lv), before, "旧牌回调：供选、禁选表、次数、抽牌计数、这一轮都不动")
	t.eq(hits[0], 1, "旧牌回调：不发 level_changed")
	t.check(panel.removing, "旧牌回调不认：还在删除模式")
	var at := lv.offer_ids.find(String(old_cid))
	_btn(panel, at).pressed.emit()
	t.eq([lv.removals_used, lv.removed.has(String(old_cid)), hits[0], bool(panel.last_op.get("ok", false))], [1, true, 2, true],
		"新一批的牌：删掉 %s，扣一次、发一次" % old_cid)
	t.check(not lv.eligible(old_cid), "本局禁回")
	t.eq([lv.picks_done, lv.skips_used], [before[6], 0], "删除不用掉这一次选择")
	_close(o)


static func frame_double_skip(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 连点跳过：第二下复用请求号只回放，下一轮不被跳；刚跳完那一下点牌不认，过了才认")
	var now := [1000]
	var o := _open(root, now)
	if o.is_empty():
		t.check(false, "开局")
		return
	var lv: LevelModule = o["lv"]
	var panel: LevelPickPanel = o["panel"]
	var hits: Array = o["hits"]
	t.check(lv.pending() >= 2, "欠两次选牌（%d）" % lv.pending())
	var round0 := lv.picks_done
	var pend0 := lv.pending()
	panel.skip()
	t.eq([lv.skips_used, lv.picks_done, hits[0]], [1, round0 + 1, 1], "第一下：跳过这一轮")
	var next_offer: Array = lv.offer_ids.duplicate()
	var draws1 := lv.draws
	now[0] = int(now[0]) + 60
	panel.skip()
	t.eq([panel.last_op.get("ok"), panel.last_op.get("replayed")], [true, true], "第二下：同号回放")
	t.eq([lv.skips_used, lv.picks_done, hits[0], lv.draws, lv.offer_ids], [1, round0 + 1, 1, draws1, next_offer], "下一轮没被跳、没重抽")
	now[0] = int(now[0]) + 60
	_btn(panel, 0).pressed.emit()
	t.eq([lv.picks_done, lv.pending(), hits[0]], [round0 + 1, pend0 - 1, 1], "刚跳完点牌：不认")
	_later(now)
	var want := StringName(lv.offer_ids[0])
	_btn(panel, 0).pressed.emit()
	t.eq([lv.picks_done, lv.count_of(want), hits[0]], [round0 + 2, 1, 2], "过了那一会儿点牌：选中 %s" % want)
	_close(o)


static func frame_used_up(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 次数耗尽与关掉开关：键置灰，硬按也拒，不扣次、不抽牌、不发 level_changed")
	var now := [1000]
	var o := _open(root, now)
	if o.is_empty():
		t.check(false, "开局")
		return
	var lv: LevelModule = o["lv"]
	var panel: LevelPickPanel = o["panel"]
	var hits: Array = o["hits"]
	for k in 2:
		_later(now)
		panel.reroll()
	t.eq([lv.rerolls_used, hits[0]], [2, 2], "刷新两次")
	t.check(panel._reroll.disabled, "刷新键置灰")
	_later(now)
	var before := T224.brief(lv)
	panel.reroll()
	t.eq([panel.last_op.get("ok"), panel.last_op.get("why")], [false, Q.NO_LEFT], "第三次：没次数")
	t.eq([T224.brief(lv), hits[0]], [before, 2], "拒了：什么都不动")
	panel.switches = {"level.skip": false}
	panel.rebuild()
	t.check(panel._skip.disabled and panel._skip.visible, "关掉跳过：键还在、置灰")
	panel.skip()
	t.eq([panel.last_op.get("why"), lv.skips_used, hits[0], T224.brief(lv)], [Q.OFF, 0, 2, before], "关掉跳过：拒，不扣次")
	_btn(panel, 0).pressed.emit()
	t.eq(lv.picks_done, int(before[6]) + 1, "关掉跳过不影响正常选牌")
	_close(o)


static func frame_small_pool(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 小池空位：池里没别的牌时移除一张就空着，窗里少摆一张，不补重样")
	var now := [1000]
	var o := _open(root, now)
	if o.is_empty():
		t.check(false, "开局")
		return
	var lv: LevelModule = o["lv"]
	var panel: LevelPickPanel = o["panel"]
	var keep: Array = lv.offer_ids.duplicate()
	for cid in lv.rules().card_ids():
		if lv.eligible(cid) and not lv.rules().is_qual(cid) and not keep.has(String(cid)):
			lv.removed.append(String(cid))
	var n := keep.size()
	panel.toggle_remove()
	var gone := String(lv.offer_ids[n - 1])
	_btn(panel, n - 1).pressed.emit()
	t.eq([lv.offer_ids.size(), panel._cards.get_child_count()], [n - 1, n - 1], "空着：%d 张" % (n - 1))
	t.check(not lv.offer_ids.has(gone) and lv.removed.has(gone), "被移除的不补回")
	t.eq(lv.removals_used, 1, "只扣一次")
	_close(o)


static func frame_reopen_and_reload(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 关窗再开、读档后旧回调：旧窗的牌和键都不认；新窗认同一批，不重抽")
	var now := [1000]
	var o := _open(root, now)
	if o.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = o["run"]
	var lv: LevelModule = o["lv"]
	var panel: LevelPickPanel = o["panel"]
	var hits: Array = o["hits"]
	var old_btn := _btn(panel, 0)
	panel.queue_free()     # 关窗
	var again := LevelPickPanel.new(lv)
	again.clock = func() -> int: return int(now[0])
	root.add_child(again)
	var before := T224.brief(lv)
	t.eq(T224.brief(lv), before, "再开：同一批，不重抽")
	old_btn.pressed.emit()
	panel.skip()
	t.eq([T224.brief(lv), hits[0]], [before, 0], "旧窗的牌和跳过键：不认")
	# 读档（就地装回跳过之前的存档）：没重摆之前的回调都不认
	var saved := JSON.parse_string(JSON.stringify(lv.to_dict())) as Dictionary
	var stale_btn := _btn(again, 1)
	again.skip()
	t.eq(lv.skips_used, 1, "新窗跳过成了")
	_later(now)
	var moved := _btn(again, 0)
	lv.restore(saved)
	var restored := T224.brief(lv)
	stale_btn.pressed.emit()
	moved.pressed.emit()
	t.eq(T224.brief(lv), restored, "读档后：上一代、这一代没重摆的牌都不认")
	again.reroll()
	t.eq([again.last_op.get("why"), lv.rerolls_used], [Q.STALE, 0], "读档后没重摆就按刷新：拒（旧了），不扣次")
	t.eq(T224.brief(lv)[0], restored[0], "拒了只重摆，供选不变")
	again.reroll()
	t.eq([again.last_op.get("ok"), lv.rerolls_used], [true, 1], "重摆之后再按：成了")
	# 整局存档再读成另一局：旧窗对着旧局，新局不动
	var back := RunState.from_dict(run.to_dict(), run.chapter, run.items, run.enemies, run.sets)
	if back == null:
		t.check(false, "读档")
	else:
		var lb := LevelModule.of(back)
		var seen := T224.brief(lb)
		var fresh := LevelPickPanel.new(lb)
		fresh.clock = func() -> int: return int(now[0])
		root.add_child(fresh)
		t.eq(T224.brief(lb), seen, "读回的新局：同一批，不重抽")
		_later(now)
		_btn(again, 0).pressed.emit()
		t.eq(T224.brief(lb), seen, "旧局窗口的回调：新局不动")
		fresh.queue_free()
		back.dispose()
	_close({"panel": again, "run": run})


static func frame_same_seed(t: TestCase, root: Node) -> void:
	t.begin("MOD-281 · 基线对照：同种子两局，窗里点刷新 / 删除 / 跳过和直接调原入口结果一样（供选、禁选表、次数、抽牌计数、这一轮）")
	for op in [Q.OP_REROLL, Q.OP_REMOVE, Q.OP_SKIP]:
		var now := [1000]
		var o := _open(root, now)
		var b := T224.start(3, true)
		if o.is_empty() or b == null:
			t.check(false, "开局")
			return
		var la: LevelModule = o["lv"]
		var panel: LevelPickPanel = o["panel"]
		var lb := LevelModule.of(b)
		t.eq(T224.brief(la), T224.brief(lb), "%s：起点一样" % op)
		match op:
			Q.OP_REROLL:
				panel.reroll()
				lb.reroll()
			Q.OP_REMOVE:
				panel.toggle_remove()
				_btn(panel, 1).pressed.emit()
				lb.remove(1)
			Q.OP_SKIP:
				panel.skip()
				lb.skip()
				lb.offer()     # 窗接着摆下一批，原入口这边也摆
		t.eq(T224.brief(la), T224.brief(lb), "%s：和原入口一样" % op)
		t.eq(o["hits"][0], 1, "%s：level_changed 一次" % op)
		_close(o)
		b.dispose()
