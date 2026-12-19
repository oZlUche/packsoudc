## MOD-574：真实移动跨过撤离关闭时刻时的「撤离点关了」提示（实走：走一步、休息点等待、超时、倒计时停用；原配置没有的走法单列通用副本）
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const S := preload("res://core/run/mod_574/mod574_survey.gd")
const W := preload("res://core/run/mod_574/mod574_closing_walk.gd")

static var _cases: Array = []


## 像正式流程那样开局：自由模式、马库斯、种子由 CS._start 找；事件表装上（休息点要靠它挂起事件）
static func start(diff: DifficultyDef) -> RunState:
	var c := CS._content()
	var r := CS._start(c, CS._character(c, &"marcus"), diff)
	if r != null:
		r.event_defs = EventPlacer.load_all()
	return r


static func _all() -> Array:
	if _cases.is_empty():
		_cases = S.run_all(start)
	return _cases


static func _case(id: String) -> Dictionary:
	for c in _all():
		if c.id == id:
			return c
	return {}


static func run_cases_match_expect(t: TestCase) -> void:
	t.begin("每个情形的关键行判定与期望一致")
	for c in _all():
		t.check(bool(c.ok), "%s：期望 %s，实得 %s（%s）" % [c.id, c.expect, c.key.get("kind", ""), c.note])


static func run_exact_and_after(t: TestCase) -> void:
	t.begin("正好踩线提示一次；关后继续走不再提示，撤离点保持关闭")
	var e := _case("exact")
	t.eq(int(e.key.left1), int(e.line), "踩线那一步落在线上")
	t.eq(int(e.key.notices), 1, "踩线那一步提示一次")
	t.eq(String(e.key.text), UiText.t("hud.notice_extract_closed"), "提示文字是窗口里的那句")
	var a := _case("after")
	t.eq(int(a.notices), 1, "继续走三步后总共仍只提示一次")
	t.check(bool(a.closed), "继续走后撤离点仍关着")
	t.eq(String(a.phase), "图上", "还在图上")


static func run_walk_is_real(t: TestCase) -> void:
	t.begin("每一行都是真实动作：走一步一次 stepped，时钟按账单整笔扣（一次 advanced）")
	for c in _all():
		for r in c.rows:
			if r.reason == "switch":
				t.eq(int(r.stepped), 0, "%s 开关不算一步" % c.id)
				continue
			t.check(bool(r.ok), "%s %s 被接受" % [c.id, r.label])
			t.eq(int(r.stepped), 1, "%s %s 一次 stepped" % [c.id, r.label])
			t.check(r.advanced.size() <= 1, "%s %s 时钟至多一笔" % [c.id, r.label])


static func run_wait(t: TestCase) -> void:
	t.begin("休息点整休：落在线上提示；从线上一点跨过去不提示（提示缺失）")
	var e := _case("wait_exact")
	t.eq(String(e.key.reason), "wait", "关键行是原地等待")
	t.eq(e.key.advanced, [2], "整休一笔扣 2 点")
	t.eq(int(e.key.left1), int(e.line), "落在线上")
	var x := _case("wait_cross")
	t.eq(int(x.key.left0), int(x.line) + 1, "从线上一点开始")
	t.eq(int(x.key.left1), int(x.line) - 1, "跨到线下一点")
	t.eq(int(x.notices), 0, "整局没有提示")
	t.check(bool(x.closed), "撤离点实际已关（不是没关）")


static func run_timeout(t: TestCase) -> void:
	t.begin("走到归零：行动失败（超时），全程只提示一次")
	var c := _case("timeout")
	t.eq(int(c.left), 0, "剩 0")
	t.eq(String(c.phase), "失败（time_out）", "超时失败")
	t.eq(int(c.notices), 1, "只提示一次")


static func run_paused(t: TestCase) -> void:
	t.begin("倒计时停用：走路不扣、撤离点不算关、不提示；恢复后走到线上再提示")
	var c := _case("paused")
	t.eq(int(c.key.left0), int(c.key.left1), "停用时走一步剩余不变")
	t.check(not bool(c.key.closed), "停用时撤离点不算关")
	t.eq(int(c.notices), 1, "恢复后提示一次")
	t.eq(int(c.rows[-1].notices), 1, "提示出在恢复后的那一步")


static func run_copies(t: TestCase) -> void:
	t.begin("通用副本：零耗步重复提示；两点步、多扣 30% 跳过线时提示缺失")
	var f := _case("free_step")
	t.check(String(f.copy) != "", "免费步标为通用副本")
	t.eq(f.key.advanced, [], "免费步时钟不动")
	t.eq(int(f.notices), 2, "同一个线上提示两次")
	var d := _case("double_step")
	t.eq(d.key.advanced, [2], "两点步一笔扣 2")
	t.eq(int(d.notices), 0, "跨过去没有提示")
	t.check(bool(d.closed), "撤离点实际已关")
	var p := _case("pct30")
	t.eq(p.key.advanced, [1], "走一步只花 1 点")
	t.eq(int(p.key.left0) - int(p.key.left1), 2, "剩余一下少 2")
	t.eq(int(p.notices), 0, "跨过去没有提示")


static func run_a7_and_table(t: TestCase) -> void:
	t.begin("进阶七实走没走到线；倒计时表与独立取整一致")
	var c := _case("a7")
	t.check(int(c.left) > int(c.line), "结束时还没到线")
	t.eq(int(c.notices), 0, "没有提示")
	t.check(W.skips_line(60, 30).skips, "60 步多扣 30% 会跳过线")
	t.check(not W.skips_line(60, 10).skips, "60 步多扣 10% 不跳过")
	t.check(W.skips_line(20, 10).skips, "20 步多扣 10% 跳过线（第 10 步扣到 11）")
	var rows := S.limits_table()
	t.check(rows.size() > 0, "表里有原配置的倒计时")
	for r in rows:
		if int(r.pct) == 0:
			t.check(not bool(r.result.skips), "不多扣时 %d 步不跳过" % int(r.limit))
