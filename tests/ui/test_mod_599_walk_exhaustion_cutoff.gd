## MOD-599：体力耗尽时连走中止与剩余路段的侵蚀预告。真实游戏屏（自由模式、进阶九、种子 7、关猎手）。
## 四种体力（第一步扣光 / 第二步扣光 / 第三步正好扣光 / 走完剩 1）× 连走动画关 / 动画开 / 单步；回头路构造；开局原样对照；存档副本直接调 travel.apply。
extends RefCounted

const T := preload("res://tools/mod_599_walk_exhaustion_cutoff.gd")
const STOP := {"first": 1, "cont": 2, "exact": 3, "finish": 3}


static func _preview_clean(t: TestCase, op: Dictionary, tag: String) -> void:
	t.check(bool(op["preview_same"]) and bool(op["preview_save_same"]) and bool(op["preview_rng_same"]), "%s：预告两次一致，存档 / 随机流不动" % tag)


static func _actual_ok(t: TestCase, op: Dictionary, case_: String, tag: String) -> void:
	var j: Dictionary = op["judge"]
	t.eq(int(j["stop"]), int(STOP[case_]), "%s：逐段推的停点" % tag)
	t.eq(int(op["steps"]), int(STOP[case_]), "%s：实际走的步数" % tag)
	t.check(bool(op["stop_ok"]) and bool(op["actions_ok"]) and bool(op["countdown_ok"]) and bool(op["vit_ok"]), "%s：停点 / 行动 / 倒计时 / 体力 = 逐段推的" % tag)
	var dead := case_ != "finish"
	t.eq(int(op["defeats"]), 1 if dead else 0, "%s：战败信号次数" % tag)
	t.eq(String(op["phase_end"]), "DEFEATED" if dead else "ON_MAP", "%s：结束阶段" % tag)
	# 战败之后只剩这一步自己的落地（moved / stepped），没有下一步
	for e in op["after_defeat"]:
		t.check(String(e).begins_with("moved") or String(e).begins_with("stepped"), "%s：战败后只有本步落地 %s" % [tag, e])
	t.check((op["after_defeat"] as Array).size() <= 2, "%s：战败后最多两条" % tag)
	if dead:
		t.eq(int(j["extra_steps"]), 3 - int(STOP[case_]), "%s：整条路预告多报的步数" % tag)
		t.eq(int(j["extra_actions"]), 3 - int(STOP[case_]), "%s：多报的行动" % tag)
	if String(op["how"]) == "single":
		var clicks: Array = op["clicks"]
		for k in range(int(STOP[case_]), clicks.size()):
			var c: Dictionary = clicks[k]
			t.check(not bool(c["took"]) and int(c["new_signals"]) == 0, "%s：战败后再点第 %d 步被拒、没有信号" % [tag, k + 1])
	else:
		t.check(not bool(op["walking_after_call"]) or bool(op["anim"]), "%s：动画关时 walk_to 同步走完" % tag)


static func _copy_ok(t: TestCase, op: Dictionary, tag: String) -> void:
	t.check(op.has("copy"), "%s：有存档副本" % tag)
	var c: Dictionary = op.get("copy", {})
	t.check(bool(c.get("made", false)), "%s：副本读回" % tag)
	t.check(not bool(c["raw_wired"]), "%s：只读回时侵蚀没接（难度机制要持有方补装）" % tag)
	t.check(bool(c["erosion_wired"]), "%s：补难度后侵蚀接上" % tag)
	t.check(bool(c["same_stop"]) and bool(c["same_vit"]) and bool(c["same_items"]), "%s：副本 step_to 同路停点 / 体力 / 件数与原局一致" % tag)
	if not c.has("to"):
		return
	t.check(not bool(c["step_to"]) and not bool(c["step_to_moved"]), "%s：战败后 step_to 被阶段检查拦下" % tag)
	t.check(bool(c["apply"]) and int(c["at_after"]) == int(c["to"]), "%s：直接 travel.apply 绕过阶段检查挪了位置" % tag)
	t.eq(int(c["actions"]), 1, "%s：apply 还记了 1 个行动" % tag)
	if int(c["applied"]) > 0:
		t.eq(int(c["defeats"]), 1, "%s：apply 结算侵蚀时再发一次战败" % tag)
	t.check(bool(c["orig_same"]), "%s：原局不动" % tag)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(Mod599Config.from({}).why(), "", "缺省开")
	t.eq(String(Mod599Run.look(Mod599Config.from({Mod599Config.KEY: false}), null, [] as Array[int])["why"]), "off", "关")
	t.eq(String(Mod599Run.look(Mod599Config.from({Mod599Config.KEY: "1"}), null, [] as Array[int])["why"]), "invalid", "非布尔")
	t.eq(Mod599Config.from({Mod599Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod599Run.restore(Mod599Run.save(Mod599Config.from({Mod599Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod599Run.restore({}).why(), "", "旧档缺省开")


static func _frame(t: TestCase, root: Window, case_: String) -> void:
	var mk := T.make_game(root)
	for h in T.HOWS:
		var r := Mod599Run.scene(mk, case_, String(h[0]), bool(h[1]))
		var tag := "%s · %s" % [case_, h[2]]
		t.check(r.run != null and r.ops.size() == 1, "%s：走了" % tag)
		if r.ops.size() == 1:
			var op: Dictionary = r.ops[0]
			_preview_clean(t, op, tag)
			_actual_ok(t, op, case_, tag)
			_copy_ok(t, op, tag)
		r.close()


static func frame_first(t: TestCase, root: Window) -> void:
	t.begin("第一步就扣光：停在第一步；整条路预告多报 2 步")
	_frame(t, root, "first")


static func frame_cont(t: TestCase, root: Window) -> void:
	t.begin("第一步后剩 1、第二步扣光：停在第二步")
	_frame(t, root, "cont")


static func frame_exact(t: TestCase, root: Window) -> void:
	t.begin("第三步正好扣光：走完三步后战败")
	_frame(t, root, "exact")


static func frame_finish(t: TestCase, root: Window) -> void:
	t.begin("走完剩 1：不战败")
	_frame(t, root, "finish")


static func frame_back(t: TestCase, root: Window) -> void:
	t.begin("构造回头路（第一步浅）：整条路预告报「一定侵蚀道具」，实际停在第一步、道具没被侵蚀")
	var mk := T.make_game(root)
	for h in T.HOWS:
		var r := Mod599Run.scene(mk, "first", String(h[0]), bool(h[1]), true, true)
		var tag := "回头路 · %s" % h[2]
		t.check(r.run != null and r.ops.size() == 1, "%s：走了" % tag)
		if r.ops.size() == 1:
			var op: Dictionary = r.ops[0]
			var j: Dictionary = op["judge"]
			t.check(bool(j["layer_overstated"]), "%s：整条路道具侵蚀档 > 到停点（多报）" % tag)
			t.eq(int(j["layer_upto"]), 0, "%s：到停点不侵蚀道具" % tag)
			t.eq(int(op["layers_added"]), 0, "%s：实际道具侵蚀 +0" % tag)
			t.eq(int(op["items_lost"]), 0, "%s：实际没损毁" % tag)
			t.check(String(op["plan"]["text"]).contains("随机侵蚀一件随身道具"), "%s：整条路文字报了道具侵蚀" % tag)
			_preview_clean(t, op, tag)
			_actual_ok(t, op, "first", tag)
			_copy_ok(t, op, tag)
		r.close()


static func frame_plain_kit(t: TestCase, root: Window) -> void:
	t.begin("开局原样（只有两个皮包）：预告仍报道具侵蚀，实际没有可侵蚀道具")
	var r := Mod599Run.scene(T.make_game(root), "first", "walk", false, false)
	t.check(r.run != null and r.ops.size() == 1, "走了")
	if r.ops.size() == 1:
		var op: Dictionary = r.ops[0]
		t.check(int(op["judge"]["layer_full"]) > 0, "预告道具侵蚀档 > 0")
		t.eq(int(op["layers_added"]), 0, "实际 +0 层")
		t.eq(int(op["items_lost"]), 0, "没有损毁")
		_actual_ok(t, op, "first", "开局原样")
	r.close()
