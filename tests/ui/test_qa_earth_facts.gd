## QA-Earth-Facts（主 Codex 裁定 A 为主、B 兜底）：战后底栏左边原反馈、右边大地守护，各自的框不超出本侧、不高过底栏
## （高出只在框里卷）；原反馈键超宽也折行。实机画面、中英三档、两种比例和真点击见 tools/qa/earth_facts_shot.gd。
extends RefCounted


static func run_rect(t: TestCase) -> void:
	t.begin("QA-Earth-Facts · 框的位置：宽不超本侧减空隙、高不超本侧、竖着居中；左贴「继续」靠右、右贴「继续」靠左；高出才留卷动条")
	var gap := BattleView.FACTS_GAP
	var half := Vector2(426.0, 88.0)
	var fit := BattleView.facts_rect(half, Vector2(300.0, 40.0), 8.0, true)
	t.eq(fit, Rect2(Vector2(half.x - gap - 300.0, 24.0), Vector2(300.0, 40.0)), "左、装得下：原大小、贴着「继续」、竖着居中")
	var fit_r := BattleView.facts_rect(half, Vector2(300.0, 40.0), 8.0, false)
	t.eq(fit_r, Rect2(Vector2(gap, 24.0), Vector2(300.0, 40.0)), "右、装得下：从「继续」边上起")
	var tall := BattleView.facts_rect(half, Vector2(300.0, 134.0), 8.0, false)
	t.eq(tall, Rect2(Vector2(gap, 0.0), Vector2(308.0, 88.0)), "右、太高：高 = 底栏高、上沿不越过底栏、加卷动条宽")
	var wide := BattleView.facts_rect(half, Vector2(600.0, 134.0), 8.0, true)
	t.eq(wide, Rect2(Vector2(0.0, 0.0), Vector2(half.x - gap, 88.0)), "左、又宽又高：宽到本侧减空隙为止")
	for need in [Vector2(10, 10), Vector2(500, 50), Vector2(380, 200), Vector2(1000, 1000)]:
		for left in [true, false]:
			var r := BattleView.facts_rect(half, need, 8.0, left)
			t.check(r.position.x >= 0.0 and r.end.x <= half.x + 0.01 and r.position.y >= 0.0 and r.end.y <= half.y + 0.01
				and (r.end.x <= half.x - gap + 0.01 if left else r.position.x >= gap - 0.01),
				"%s %s：%s 在本侧之内、离「继续」留空" % ["左" if left else "右", need, r])


static func run_wrap(t: TestCase) -> void:
	t.begin("QA-Earth-Facts · 原反馈键超宽也折行（按给的宽），不超宽不折；大地那一行照旧折")
	var box := BattleFactsBox.new()
	var long := {"kind": String(PostBattleFacts.BLOCK), "side": 0, "uid": 7, "value": 961, "at": 0, "event": 0}
	var names := {7: "A very long shield name that keeps going and going"}
	box.wrap_width = 160.0
	box.show_facts([long] as Array[Dictionary], names)
	var b: Button = box.buttons()[0]
	t.eq(b.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART, "长的那条：折行")
	t.eq(b.custom_minimum_size.x, 160.0, "按给的宽")
	box.wrap_width = 5000.0
	t.eq(b.autowrap_mode, TextServer.AUTOWRAP_OFF, "宽给够了：一行")
	t.eq(b.custom_minimum_size.x, 0.0, "不撑宽")
	var earth := {"kind": String(PostBattleFacts.EARTH), "side": 0, "source": 1, "target": 2, "self": 1, "given": 1}
	box.wrap_width = 160.0
	box.show_facts([earth] as Array[Dictionary], {})
	var l := box.find_children("EarthFact", "Label", true, false)
	t.check(l.size() == 1 and (l[0] as Label).text != "", "大地那一行还在")
	box.free()
