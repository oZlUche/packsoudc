## MOD-610：完整本地化耗时短语占位符 {pass_time_phrase}（独立副本）。真实游戏屏（自由模式 / 序章、种子 7、关猎手、体力 9999）。
## 旧模板 + 带短语的上下文逐字同宿主；草稿模板按标点分句整句换；进阶九取整前后、普通、序章、暂停、两个耗时、禁用、取消、触发后重画；按设置切语言。
extends RefCounted

const T := preload("res://tools/mod_610_option_time_template.gd")
const A9 := &"ascension_9"


## 悬停、切语言、重开：都不扣时，屏上字 = 那种语言的原文，重开后说明不变
static func _checks(t: TestCase, r: Mod610Run, tag: String) -> void:
	t.check(not r.checks.is_empty(), "%s：做了悬停 / 切语言 / 重开" % tag)
	for c: Dictionary in r.checks:
		match String(c["kind"]):
			"hover":
				t.check(bool(c["still"]) and bool(c["same_text"]), "%s：悬停 %s 三次字一样、不扣时" % [tag, c["key"]])
			"lang":
				t.check(bool(c["en_is_orig"]) and bool(c["zh_is_orig"]), "%s：切英文 / 切回中文后屏上字 = 原文（%s）" % [tag, c["stage"]])
				t.check(bool(c["still"]), "%s：切语言不扣时（%s）" % [tag, c["stage"]])
			"reopen":
				t.check(bool(c["same"]) and bool(c["still"]), "%s：原地重开说明不变、不扣时（%s）" % [tag, c["stage"]])


## 每个看过的选项：屏上字 = 当前语言原文；有耗时的说明行中英都有耗时数
static func _looks(t: TestCase, r: Mod610Run, tag: String) -> void:
	t.check(not r.looks.is_empty(), "%s：读到了屏上选项" % tag)
	for lk: Dictionary in r.looks:
		for d: Dictionary in lk["rows"]:
			t.check(bool(d["visible_is_orig"]), "%s：%s 屏上字 = 原文" % [tag, d["key"]])
			t.check(bool(d["old_same_zh"]) and bool(d["old_same_en"]), "%s：%s 旧模板 + 带短语的上下文 = 宿主原文（中英）" % [tag, d["key"]])
			if int(d["base"]) > 0:
				t.check(String(d["phrase_zh"]).begins_with("耗时 %d" % int(d["base"])), "%s：%s 中文短语先列基础耗时" % [tag, d["key"]])
				t.check(String(d["phrase_en"]).begins_with("Time %d" % int(d["base"])), "%s：%s 英文短语先列基础耗时" % [tag, d["key"]])
				t.check(bool(d["changed_zh"]) and bool(d["changed_en"]), "%s：%s 草稿模板中英都换上了" % [tag, d["key"]])
				t.check(String(d["copy_zh"]).contains(String(d["phrase_zh"])) and String(d["copy_en"]).contains(String(d["phrase_en"])), "%s：%s 新写法里有整段短语" % [tag, d["key"]])
				t.check(bool((d["cost"] as Dictionary)["agree"]), "%s：%s spent_at 与 ActionPreview.waiting 一致" % [tag, d["key"]])
			t.check((d["defects_zh"] as Array).is_empty() and (d["defects_en"] as Array).is_empty(), "%s：%s 没有残留占位符 / 负号 / 重复扣费说法 %s" % [tag, d["key"], str(d["defects_zh"]) + str(d["defects_en"])])
			var f: Dictionary = d["fit_copy_en"]
			if not f.is_empty() and String(f["kind"]) == "button":
				t.check(not bool(f["clipped"]), "%s：%s 英文副本一行放得下" % [tag, d["key"]])


static func _took(t: TestCase, op: Dictionary, tag: String) -> void:
	var j: Dictionary = op["judge"]
	t.check(bool(op["took"]) and not bool(j["refused"]), "%s：按下宿主接了" % tag)
	t.check(bool(j["actions_ok"]), "%s：实际行动 = 基础耗时" % tag)
	t.check(bool(j["countdown_ok"]), "%s：实际倒计时 = 同一起点 spent_at" % tag)
	t.check(bool(j["preview_ok"]), "%s：ActionPreview.waiting = 实际" % tag)
	t.check(bool(j["copy_ok"]), "%s：副本中英的数 = 实际" % tag)
	t.check(bool(op["repeat_same"]), "%s：按下前读两遍说明一样" % tag)


static func _op(r: Mod610Run, part: String) -> Dictionary:
	for op: Dictionary in r.ops:
		if String(op["name"]).contains(part):
			return op
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(Mod610Config.from({}).why(), "", "缺省开")
	t.eq(String(Mod610Run.look(Mod610Config.from({Mod610Config.KEY: false}), null, null, {})["why"]), "off", "关")
	t.eq(String(Mod610Run.look(Mod610Config.from({Mod610Config.KEY: "1"}), null, null, {})["why"]), "invalid", "非布尔")
	t.eq(Mod610Config.from({Mod610Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod610Run.restore(Mod610Run.save(Mod610Config.from({Mod610Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod610Run.restore({}).why(), "", "旧档缺省开")


static func run_text(t: TestCase) -> void:
	t.begin("短语占位符：值是整段本地化短语；旧模板照旧；草稿只按占位符与标点换整句；毛病检查")
	var opt := EventOption.new()
	opt.label = "倒计时 −{pass_time_actions}，回 {rest_total} 点体力"
	opt.labels = {"en": "Countdown −{pass_time_actions}, restore {rest_total} Vitality"}
	var pt := PassTime.new()
	pt.actions = 2
	opt.outcomes.append(pt)
	var ctx := {"pass_time_actions": 2, "rest_total": 3}
	var keep := str(ctx)
	var extra := {"base": 2, "has_cd": true, "countdown": 3, "extra": 1}
	t.eq(Mod610Phrase.phrase(extra, "zh"), "耗时 2 · 倒计时 −3", "中文短语：基础 + 实扣")
	t.eq(Mod610Phrase.phrase(extra, "en"), "Time 2 · Countdown −3", "英文短语")
	var none := {"base": 2, "has_cd": false, "countdown": -1, "extra": 0}
	t.eq(Mod610Phrase.phrase(none, "zh"), "耗时 2", "暂停 / 无倒计时只写耗时")
	t.eq(Mod610Phrase.phrase({"base": 0, "has_cd": true, "countdown": 0}, "zh"), "", "不耗时 = 空")
	var zh := Mod610Phrase.render(opt, ctx, extra, "zh")
	t.eq(String(zh["old"]), "倒计时 −2，回 3 点体力", "旧模板 + 带短语的上下文 = 原样")
	t.eq(String(zh["old"]), String(zh["host"]), "旧模板与宿主同")
	t.eq(String(zh["fresh"]), "耗时 2 · 倒计时 −3，回 3 点体力", "新写法：中文")
	t.eq(String(Mod610Phrase.render(opt, ctx, extra, "en")["fresh"]), "Time 2 · Countdown −3, restore 3 Vitality", "新写法：英文")
	t.eq(String(Mod610Phrase.render(opt, ctx, none, "zh")["fresh"]), "耗时 2，回 3 点体力", "新写法：无倒计时")
	t.eq(str(ctx), keep, "原上下文没动")
	t.eq(opt.label, "倒计时 −{pass_time_actions}，回 {rest_total} 点体力", "原模板没动")
	t.eq(String(Mod610Phrase.draft("搜索（倒计时 −{pass_time_actions}）")["template"]), "搜索（{pass_time_phrase}）", "括号里那一句")
	t.eq(String(Mod610Phrase.draft("Wait it out: {pass_time_actions|abs} moves")["template"]), "Wait it out: {pass_time_phrase}", "冒号后、带过滤器")
	t.eq(String(Mod610Phrase.draft("歇脚 {pass_time_actions} 刻，然后走")["template"]), "{pass_time_phrase}，然后走", "别的写法也整句换")
	var mixed := Mod610Phrase.draft("等 {pass_time_actions} 换 {change_money_amount} 金币")
	t.check(not bool(mixed["changed"]) and bool(mixed["other"]), "同一句里还有别的占位符：不换，标出来")
	t.check(not bool(Mod610Phrase.draft("不碰机关")["changed"]), "没有耗时占位符：不动")
	t.eq(Mod610Phrase.defects("等一下 {pass_time_phrase}", ""), ["leftover_placeholder"] as Array[String], "残留占位符")
	t.check(Mod610Phrase.defects("倒计时 −，回 3", "").has("dangling_minus"), "残留负号")
	t.check(Mod610Phrase.defects("倒计时 −3 倒计时 −3", "倒计时 −3").has("phrase_twice"), "重复扣费的说法")
	t.eq(Mod610Phrase.defects("耗时 2 · 倒计时 −3，回 3 点体力", "耗时 2 · 倒计时 −3"), [] as Array[String], "正常没有毛病")
	t.eq(Mod610Phrase.follow_line(["OpenSearch"], "zh"), "之后另算：开搜索", "条件后果单列")
	var two := EventOption.new()
	var p2 := PassTime.new()
	p2.actions = 3
	two.outcomes.append(pt)
	two.outcomes.append(p2)
	t.eq(int(Mod610Phrase.parts(two)["base"]), 5, "两个原地耗时合计")


static func frame_camp_normal(t: TestCase, root: Window) -> void:
	t.begin("营地 · 普通：篝火照扣、帐篷禁用不动、路标取消不耗时；悬停、切语言、重开都不扣时")
	var r := Mod610Run.camp(T.make_game(root), &"")
	_looks(t, r, "普通营地")
	_checks(t, r, "普通营地")
	var fire := _op(r, "篝火")
	t.check(not fire.is_empty(), "按了篝火")
	if not fire.is_empty():
		_took(t, fire, "篝火")
	var tent := _op(r, "灰")
	t.check(not tent.is_empty() and bool(tent["judge"]["refused"]) and bool(tent["judge"]["actions_ok"]), "禁用的帐篷点了不动")
	var post := _op(r, "路标")
	t.check(not post.is_empty() and int(post["diff"]["clock"]) == 0 and int(post["diff"]["countdown"]) <= 0, "路标取消不耗时")
	r.close()


static func frame_camp_a9(t: TestCase, root: Window) -> void:
	t.begin("营地 · 进阶九：自然起点篝火；条件后果（神坛 / 铸炉）只写之后另算")
	var r := Mod610Run.camp(T.make_game(root), A9)
	_looks(t, r, "进阶九营地")
	_checks(t, r, "进阶九营地")
	var fire := _op(r, "篝火")
	if not fire.is_empty():
		_took(t, fire, "篝火 · 进阶九")
	var cond := 0
	for d: Dictionary in r.looks[0]["rows"]:
		if bool(d["conditional"]):
			cond += 1
			t.check(String(d["line_zh"]).contains("之后另算") and String(d["line_en"]).contains("Then:"), "条件后果 %s 另列" % d["key"])
	t.check(cond > 0, "有条件后果")
	t.check(not (r.looks[0]["hidden"] as Array).is_empty(), "未出按钮的入口单列")
	r.close()


static func frame_boundary(t: TestCase, root: Window) -> void:
	t.begin("帐篷 · 进阶九取整前后：同一个「倒计时 −2」，副本按起点写 −2 / −3，说明行注多扣")
	for extra in [0, 1]:
		var r := Mod610Run.camp(T.make_game(root), A9, extra)
		var tag := "取整%s" % ("后" if extra == 1 else "前")
		var op := _op(r, "帐篷")
		t.check(not op.is_empty(), "%s：按了帐篷" % tag)
		if not op.is_empty():
			_took(t, op, tag)
			var row: Dictionary = op["row"]
			var want: int = 2 + int(extra)
			t.eq(int(op["diff"]["countdown"]), want, "%s：实扣倒计时" % tag)
			t.check(String(row["copy_zh"]).contains("耗时 2 · 倒计时 −%d" % want) and String(row["copy_en"]).contains("Time 2 · Countdown −%d" % want), "%s：中英新写法写 耗时 2 · −%d" % [tag, want])
			t.check(String(row["orig_zh"]).contains("倒计时 −2") and String(row["old_zh"]) == String(row["orig_zh"]), "%s：旧模板仍写 −2" % tag)
			t.eq(bool(op["judge"]["orig_ok"]), extra == 0, "%s：原文的数对不对" % tag)
		_checks(t, r, tag)
		r.close()


static func frame_prologue(t: TestCase, root: Window) -> void:
	t.begin("序章休息点（自然无倒计时）：副本只列耗时，原文仍写倒计时")
	var r := Mod610Run.camp(T.make_game(root), &"", -1, &"prologue")
	t.check(r.run != null and r.run.chapter.id == &"prologue", "序章")
	t.check(CountdownModule.of(r.run) == null or not CountdownModule.of(r.run).has_countdown(), "没有倒计时")
	_looks(t, r, "序章")
	_checks(t, r, "序章")
	var fire := _op(r, "篝火")
	t.check(not fire.is_empty(), "按了篝火")
	if not fire.is_empty():
		_took(t, fire, "序章篝火")
		var row: Dictionary = fire["row"]
		t.check(String(row["copy_zh"]).begins_with("耗时 1") and not String(row["copy_zh"]).contains("倒计时"), "中文新写法只写耗时")
		t.check(String(row["copy_en"]).begins_with("Time 1") and not String(row["copy_en"]).contains("Countdown"), "英文新写法只写耗时")
		t.check(String(row["orig_zh"]).contains("倒计时"), "原文仍写倒计时")
	r.close()


static func frame_search(t: TestCase, root: Window) -> void:
	t.begin("搜索点 · 进阶九：耗时照扣，开搜索单列为之后另算")
	var r := Mod610Run.search(T.make_game(root), A9)
	_looks(t, r, "搜索")
	_checks(t, r, "搜索")
	t.check(r.ops.size() == 1, "按了搜索")
	if r.ops.size() == 1:
		_took(t, r.ops[0], "搜索")
		t.check(String(r.ops[0]["row"]["line_zh"]).contains("开搜索") and not String(r.ops[0]["row"]["phrase_zh"]).contains("搜索"), "开搜索单列、不进短语")
	r.close()


static func frame_events(t: TestCase, root: Window) -> void:
	t.begin("普通事件：担架多扣、担架禁用、不碰机关（取消）、补给包（普通难度）")
	var mk := T.make_game(root)
	var r := Mod610Run.event(mk, A9, &"event_field_stretcher", "wait", 30)
	_looks(t, r, "担架")
	_checks(t, r, "担架")
	t.check(r.ops.size() == 1, "担架：按了")
	if r.ops.size() == 1:
		_took(t, r.ops[0], "担架")
	r.close()
	var g := Mod610Run.event(mk, A9, &"event_field_stretcher", "grey")
	t.check(g.ops.size() == 1 and bool(g.ops[0]["judge"]["refused"]) and bool(g.ops[0]["judge"]["actions_ok"]), "担架体力满：禁用项点了不动")
	if g.ops.size() == 1:
		t.check(String(g.ops[0]["row"]["why"]) != "", "禁用有原因")
		t.check(String(g.ops[0]["row"]["phrase_zh"]).begins_with("耗时 2"), "禁用项仍生成短语")
	g.close()
	var c := Mod610Run.event(mk, A9, &"event_clock_oiler", "free")
	t.check(c.ops.size() == 1 and int(c.ops[0]["diff"]["clock"]) == 0, "不碰机关：不耗时")
	if c.ops.size() == 1:
		t.eq(String(c.ops[0]["row"]["phrase_zh"]), "", "不耗时项没有短语")
		t.eq(String(c.ops[0]["row"]["copy_zh"]), String(c.ops[0]["row"]["orig_zh"]), "不耗时项新写法 = 原文")
	c.close()
	var s := Mod610Run.event(mk, &"", &"event_supply_bundle", "wait")
	t.check(s.ops.size() == 1, "补给包：按了")
	if s.ops.size() == 1:
		_took(t, s.ops[0], "补给包 · 普通")
		t.check(bool(s.ops[0]["judge"]["orig_ok"]), "普通难度原文也对")
	s.close()


static func frame_constructs(t: TestCase, root: Window) -> void:
	t.begin("构造：帐篷两个原地耗时 2 + 3（副本按合计）；倒计时模块暂停（副本只列耗时）")
	var mk := T.make_game(root)
	var r := Mod610Run.double_wait(mk, A9)
	var op := _op(r, "帐篷")
	t.check(not op.is_empty(), "两个耗时：按了帐篷")
	if not op.is_empty():
		_took(t, op, "两个耗时")
		t.check(String(op["row"]["copy_zh"]).contains("耗时 5 · 倒计时 −5"), "新写法写合计")
		t.check(not bool(op["judge"]["orig_ok"]), "原文只报第一个")
	_checks(t, r, "两个耗时")
	r.close()
	var n := Mod610Run.no_countdown(mk)
	var op2 := _op(n, "帐篷")
	t.check(not op2.is_empty(), "暂停：按了帐篷")
	if not op2.is_empty():
		_took(t, op2, "倒计时暂停")
		t.check(String(op2["row"]["copy_zh"]).begins_with("耗时 2") and not String(op2["row"]["copy_zh"]).contains("倒计时"), "暂停：新写法只写耗时")
		t.check(bool(op2["row"]["cost"]["paused"]), "认出是暂停")
	_checks(t, n, "倒计时暂停")
	n.close()
