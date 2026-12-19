## MOD-608：体力、倒计时与重进节点同时限制连走时的首个停点与中英分段预览。真实游戏屏（自由模式、进阶九、种子 7、关猎手）。
## 三类各先到一次、同一步撞线（三类 / 两两）、商店重进、回头路、无可侵蚀道具、解除一项再看；地图屏悬停与点击连走。
extends RefCounted

const T := preload("res://tools/mod_608_combined_walk_preview.gd")


static func _has_cjk(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) >= 0x3000:
			return true
	return false


## 预览不动局面、真走对上本段预测、文字截断前后
static func _common(t: TestCase, op: Dictionary, tag: String) -> void:
	t.check(op.has("plan"), "%s：布成了" % tag)
	if not op.has("plan"):
		return
	var q: Dictionary = op["plan"]
	t.check(bool(op["path_same"]), "%s：地图屏连走的路就是这条" % tag)
	t.check(bool(op["preview_same"]) and bool(op["preview_save_same"]) and bool(op["preview_rng_same"]), "%s：预览两次一致，存档 / 随机流不动" % tag)
	t.check(bool(op["lang_kept"]), "%s：生成中英后语言还原" % tag)
	t.check(bool(op["went"]), "%s：点击连走动身了" % tag)
	t.check(bool(op["stop_ok"]), "%s：停在预测的第 %d 步（实际 %d 步、点 %d）" % [tag, int(q["stop"]), int(op["steps"]), int(op["stop_node"])])
	t.check(bool(op["actions_ok"]) and bool(op["countdown_ok"]) and bool(op["vit_ok"]), "%s：行动 / 倒计时 / 体力 = 这一段的预告" % tag)
	var zh := String(op["zh"])
	var en := String(op["en"])
	t.check(zh.begins_with("停在第 %d 步" % int(q["stop"])) or zh.begins_with("走得到终点"), "%s：中文第一行说停点" % tag)
	t.check(en.begins_with("Stops at move %d" % int(q["stop"])) or en.begins_with("Reaches the end"), "%s：英文第一行说停点" % tag)
	t.check(not _has_cjk(en), "%s：英文里没有中文" % tag)
	t.check(not zh.contains("%") and not en.contains("%"), "%s：没有残留占位符" % tag)
	var path: Array = op["path"]
	t.check(String(op["hover_zh"]).contains("走 %d 步" % path.size()), "%s：原悬停按整条路（截断前）" % tag)
	t.check(String(op["hover_en"]).contains("%d moves" % path.size()), "%s：原悬停英文按整条路" % tag)
	var stop := int(q["stop"])
	if stop < path.size():
		t.check(zh.contains("之后 %d 步不计入" % (path.size() - stop)), "%s：说之后几步不计" % tag)
		t.check(zh.contains("走 %d 步" % stop) if stop > 1 else zh.contains("本次行动"), "%s：本段按截断后的步数" % tag)
		t.check(zh.contains("倒计时 −%d" % stop), "%s：本段倒计时只算到停点" % tag)
		t.check(not String(op["hover_zh"]).contains("倒计时 −%d" % stop), "%s：原悬停倒计时按整条路" % tag)


static func _by_name(name: String) -> Array:
	for c in T.CASES:
		if String(c[0]) == name:
			return c
	return []


static func _case(t: TestCase, root: Window, name: String) -> Dictionary:
	var c := _by_name(name)
	var r := Mod608Run.scene(T.make_game(root), name, int(c[2]), int(c[3]), int(c[4]), bool(c[5]))
	var op := r.go(name, String(c[1])) if r.on_map() and r.line.size() == 3 else {}
	_common(t, op, name)
	r.close()
	return op


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(Mod608Config.from({}).why(), "", "缺省开")
	t.eq(String(Mod608Run.look(Mod608Config.from({Mod608Config.KEY: false}), null, [] as Array[int])["why"]), "off", "关")
	t.eq(String(Mod608Run.look(Mod608Config.from({Mod608Config.KEY: "1"}), null, [] as Array[int])["why"]), "invalid", "非布尔")
	t.eq(Mod608Config.from({Mod608Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod608Run.restore(Mod608Run.save(Mod608Config.from({Mod608Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod608Run.restore({}).why(), "", "旧档缺省开")
	t.eq(Mod608Stops.outcome(["vitality", "revisit_event", "countdown"]), "vitality", "撞线：体力说了算")
	t.eq(Mod608Stops.outcome(["shop", "countdown"]), "countdown", "撞线：倒计时压过重进")
	t.eq(Mod608Stops.outcome(["elite_chest"]), "elite_chest", "只有重进")
	t.eq(Mod608Text.segment({"path": [], "seg_pre": {}}, "zh"), "", "空路空文字")


static func frame_vit_first(t: TestCase, root: Window) -> void:
	t.begin("体力先到：第 1 步扣光（重进第 2、倒计时第 3）")
	var op := _case(t, root, "vit_first")
	if op.is_empty():
		return
	t.eq(String(op["plan"]["first"]), "vitality", "预测体力")
	t.eq(String(op["after"]["phase"]), "DEFEATED", "战败")
	t.eq(String(op["after"]["reason"]), "erosion", "侵蚀战败")
	t.check(String(op["zh"]).contains("体力耗尽") and String(op["en"]).contains("vitality runs out"), "中英说体力耗尽")
	t.eq(String(op["order"][0]), "phase DEFEATED erosion", "先战败后 stepped")


static func frame_revisit_first(t: TestCase, root: Window) -> void:
	t.begin("重进先到：第 1 步回到先回地图的点（体力第 2、倒计时第 3）")
	var op := _case(t, root, "revisit_first")
	if op.is_empty():
		return
	t.eq(String(op["plan"]["first"]), "revisit_event", "预测重进")
	t.eq(String(op["after"]["phase"]), "ON_MAP", "还在局里")
	t.eq(String(op["after"]["screen"]), "EVENT", "事件再弹")
	t.check(String(op["en"]).contains("the event you left reopens"), "英文说事件再弹")


static func frame_countdown_first(t: TestCase, root: Window) -> void:
	t.begin("倒计时先到：第 1 步扣完归零（重进第 2、体力第 3）")
	var op := _case(t, root, "countdown_first")
	if op.is_empty():
		return
	t.eq(String(op["plan"]["first"]), "countdown", "预测倒计时")
	t.eq(String(op["after"]["reason"]), "time_out", "超时判负")
	t.eq(int(op["after"]["left"]), 0, "倒计时剩 0")
	t.check(String(op["zh"]).contains("倒计时归零"), "中文说倒计时归零")


static func frame_collide(t: TestCase, root: Window) -> void:
	t.begin("同一步撞线：三类都在第 2 步 / 两两")
	var all := _case(t, root, "all_at_2")
	if not all.is_empty():
		t.eq(String(all["plan"]["first"]), "vitality", "三类：体力说了算")
		t.eq(String(all["after"]["reason"]), "erosion", "三类：实际侵蚀战败")
		t.check(not str(all["order"]).contains("time_out") and not str(all["order"]).contains("screen EVENT"), "三类：倒计时不再判、事件不弹")
		t.check(String(all["zh"]).contains("同一步也到线、不再生效"), "三类：中文列出不生效的")
	var vc := _case(t, root, "vit_cd_at_2")
	if not vc.is_empty():
		t.eq(String(vc["plan"]["first"]), "vitality", "体力 + 倒计时：体力")
		t.eq(String(vc["after"]["reason"]), "erosion", "体力 + 倒计时：实际侵蚀")
		# 两件预置 1 层、两步都侵蚀道具：挑哪件随机 → 本段说「可能毁掉一件」；原悬停只说侵蚀
		t.check(String(vc["zh"]).contains("可能：") and String(vc["zh"]).contains("毁掉一件道具"), "本段：可能毁掉一件")
		t.check(not String(vc["hover_zh"]).contains("毁掉"), "原悬停不提毁掉")
		t.check(int(vc["items_lost"]) <= 1, "实际最多毁一件")
	var rc := _case(t, root, "rev_cd_at_2")
	if not rc.is_empty():
		t.eq(String(rc["plan"]["first"]), "countdown", "重进 + 倒计时：倒计时")
		t.eq(String(rc["after"]["reason"]), "time_out", "重进 + 倒计时：实际超时")
		t.check(not str(rc["order"]).contains("screen EVENT"), "重进 + 倒计时：事件屏没出现")
	var vr := _case(t, root, "vit_rev_at_2")
	if not vr.is_empty():
		t.eq(String(vr["plan"]["first"]), "vitality", "体力 + 重进：体力")
		t.check(not str(vr["order"]).contains("screen EVENT"), "体力 + 重进：事件屏没出现")


static func frame_no_item(t: TestCase, root: Window) -> void:
	t.begin("无可侵蚀道具：本段不报道具侵蚀，原悬停照报；实际 +0 层")
	var op := _case(t, root, "no_item")
	if op.is_empty():
		return
	t.check(bool(op["plan"]["no_item_target"]), "预测：没有能被侵蚀的")
	t.check(not String(op["zh"]).contains("随机侵蚀一件随身道具"), "本段不报")
	t.check(String(op["hover_zh"]).contains("随机侵蚀一件随身道具"), "原悬停照报")
	t.eq(int(op["layers_added"]), 0, "实际 +0 层")
	t.eq(int(op["items_lost"]), 0, "没有损毁")


static func frame_shop(t: TestCase, root: Window) -> void:
	t.begin("重进 = 路上走过的商店；终点没去过只说可能")
	var r := Mod608Run.scene_shop(T.make_game(root), "shop", 0, 3, 2)
	var op := r.go("shop", "商店") if r.on_map() and r.line.size() == 3 else {}
	_common(t, op, "商店")
	if not op.is_empty():
		t.eq(String(op["plan"]["first"]), "shop", "预测商店")
		t.eq(String(op["after"]["screen"]), "SHOP", "店再开")
		t.check(String(op["zh"]).contains("回到商店，店再开"), "中文说店再开")
		var q2 := Mod608Stops.plan(r.run, [] as Array[int])
		t.eq(int(q2["stop"]), 0, "空路不推")
	r.close()


static func frame_back(t: TestCase, root: Window) -> void:
	t.begin("回头路：先真走完三步再往回，重进第 2 步先于体力第 3 步")
	var r := Mod608Run.scene_back(T.make_game(root), "back", 3, 0, 2)
	var op := r.go("back", "回头路") if r.on_map() and r.line.size() == 3 else {}
	_common(t, op, "回头路")
	if not op.is_empty():
		t.eq(String(op["plan"]["first"]), "revisit_event", "预测重进")
		t.eq(String(op["after"]["screen"]), "EVENT", "事件再弹")
		t.check(String(op["zh"]).contains("新地点 0"), "回头路没有新地点")
	r.close()


static func frame_relax(t: TestCase, root: Window) -> void:
	t.begin("三类都在第 2 步，各解除一项再看、再走")
	var want := {"vitality": "countdown", "countdown": "vitality", "revisit": "vitality"}
	for x in T.RELAX:
		var r := Mod608Run.scene(T.make_game(root), String(x[0]), 2, 2, 2, true)
		if not r.on_map() or r.line.size() != 3:
			t.check(false, "%s：布成了" % x[0])
			r.close()
			continue
		var q0 := Mod608Stops.plan(r.run, r.line)
		r.relax(String(x[1]))
		var q1 := Mod608Stops.plan(r.run, r.line)
		t.eq(String(q0["first"]), "vitality", "%s：解除前体力" % x[0])
		t.eq(String(q1["first"]), String(want[x[1]]), "%s：解除后" % x[0])
		t.check(not (q1["hits"] as Array).has("revisit_event" if String(x[1]) == "revisit" else String(x[1])), "%s：解除的那类不再到线" % x[0])
		var op := r.go(String(x[0]), "解除")
		_common(t, op, String(x[0]))
		r.close()
