extends RefCounted

const Model = preload("res://core/run/mod_664/bag_target.gd")

static func _same(r: Dictionary, e: Array) -> bool:
	return r["signal_name"] == e[0] and r["uid"] == e[1] and r["focus"] == e[2] and r["box_action"] == e[3]

static func run_target(t: TestCase) -> void:
	t.begin("MOD-664 背包命中与点击目标")
	var m: Model = Model.new()
	# 命中表：[物品, 包, 整包, 勾选, 期望, 说明]
	var hits: Array = [
		[3, 7, false, false, 3, "包内物品优先命中物品"],
		[-1, 7, false, false, 7, "包的空格命中包"],
		[-1, -1, false, false, -1, "外部无命中"],
		[3, -1, false, false, 3, "独立物品命中物品"],
		[3, 7, true, false, 7, "整包开启命中包"],
		[3, 7, true, true, 3, "整包加勾选仍命中物品"],
		[3, -1, true, false, 3, "整包开启但无包时命中物品"],
		[-2, 7, false, false, -1, "非法物品返回中性"],
		[3, -9, false, false, -1, "非法包返回中性"],
	]
	for h: Array in hits:
		t.check(m.hit(h[0], h[1], h[2], h[3]) == h[4], h[5])
	# 点击表：[参数(物品,包,整包,勾选,右键,双击,按下,框选,Shift,框选中), 期望[信号,uid,焦点,框选动作], 说明]
	var clicks: Array = [
		[[3, 7, false, false, false, false, true, false, false, false], ["grab", 3, 3, ""], "单击包内物品抓取并聚焦"],
		[[-1, 7, false, false, false, false, true, false, false, false], ["grab", 7, 7, ""], "单击包空格抓取包"],
		[[-1, -1, false, false, false, false, true, false, false, false], ["", -1, -1, ""], "点外部收起焦点"],
		[[3, -1, false, false, false, false, true, false, false, false], ["grab", 3, 3, ""], "单击独立物品"],
		[[3, 7, true, false, false, false, true, false, false, false], ["grab", 7, 7, ""], "整包开启抓取包"],
		[[-1, -1, false, false, false, false, true, true, true, false], ["", -1, -1, "start"], "包外按 Shift 起框也要清焦点"],
		[[3, 7, true, true, false, false, true, false, false, false], ["pick", 3, -2, ""], "整包加勾选勾物品"],
		[[3, 7, false, true, false, false, true, false, false, false], ["pick", 3, -2, ""], "勾选模式单击发勾选"],
		[[3, 7, false, true, false, true, true, false, false, false], ["", -1, -2, ""], "勾选模式双击第二下静默"],
		[[3, 7, false, false, false, true, true, false, false, false], ["double", 3, -2, ""], "非勾选双击快速置入"],
		[[3, 7, false, false, true, false, true, false, false, false], ["menu", 3, -2, ""], "右键物品弹菜单"],
		[[-1, -1, false, false, true, false, true, false, false, false], ["", -1, -2, ""], "右键外部不改焦点"],
		[[3, 7, false, false, false, false, false, false, false, false], ["", -1, -2, ""], "非框选松开为中性"],
		[[-2, 7, false, false, false, false, true, false, false, false], ["", -1, -2, ""], "非法物品点击中性"],
		[[-1, 7, false, false, false, false, true, true, true, false], ["", -1, -2, "start"], "Shift从包空处起框且不动焦点"],
		[[-1, -1, false, false, false, false, true, true, false, false], ["", -1, -1, "start"], "外部起框并收起焦点"],
		[[-1, -1, false, false, false, true, true, true, false, false], ["", -1, -1, ""], "外部双击不起框"],
		[[-1, 7, false, false, false, false, false, true, false, true], ["", -1, -2, "release"], "框选中左键松开完成"],
		[[-1, 7, false, false, true, false, true, true, false, true], ["", -1, -2, "cancel"], "框选中右键取消"],
	]
	for c: Array in clicks:
		var r: Dictionary = m.callv("click", c[0])
		t.check(_same(r, c[1]), c[2])
	# 总开关关闭：一律中性
	m.enabled = false
	t.check(m.hit(3, 7, false, false) == -1, "关闭时命中为中性")
	var off: Dictionary = m.click(3, 7, false, false, false, false, true, false, false, false)
	t.check(_same(off, ["", -1, -2, ""]), "关闭时点击为中性")
	var off_box: Dictionary = m.click(-1, 7, false, false, false, false, false, true, false, true)
	t.check(_same(off_box, ["", -1, -2, ""]), "关闭时框选松开也为中性")
