## QA-Sun-Run（修复线补测）：战前「借明」选择窗只读。原场景测试在打开、读候选之后才取 before_state，两次序列化之间没有操作。
## 这里在打开前取基线（本局、账号、局内随机流、全局随机流、物品编号、磁盘两份存档），看两件、切换、不确认关窗、再开，逐项比；
## 临时焦点（窗里点到哪件）和已保存的选择（plan）分开；首次浏览退出不产生预约。正对照：确认一次，落盘、存读后仍是本场那一件；
## 已有确认时再浏览退出，原确认不变。测试控制：直接写本趟已接受（跳过拿线索的几场仗），背包补一把刀凑两件能接收的武器。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const F := preload("res://tests/ui/test_p07_sun_run_flow.gd")
const PREFIX := "qa_sun_run_preview"
const SUN := &"sun"


static func _disk(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## 此刻的全部：本局、账号、局内随机流、物品编号、磁盘两份存档
static func _snap(flow: GameFlow) -> Array:
	return [JSON.stringify(flow.run.to_dict()), JSON.stringify(flow.meta.to_dict()), JSON.stringify(flow.run.rng.to_dict()),
		ItemInstance._next_uid, _disk(flow.save_path), _disk(flow.meta_path)]


static func _open_rows(pick: P07SunRunPick) -> Array[int]:
	var out: Array[int] = []
	for b in pick.find_children("SunWeapon_*", "Button", true, false):
		if not (b as Button).disabled:
			out.append(int(String(b.name).trim_prefix("SunWeapon_")))
	return out


static func frame_preview_readonly(t: TestCase, root: Window) -> void:
	t.begin("QA-Sun-Run · 借明选择窗只读：打开前取基线；看两件、切换、不确认关窗、再开，本局 / 账号 / 随机流 / 磁盘都不变，首次浏览不预约；确认作正对照，存读仍是那一件；已确认再浏览退出不改")
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	t.check(Formal.open_temple(flow, SUN), "日神神殿开着")
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, SUN)
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])):
		t.check(false, "出发奉日神、出生点")
		R._free(g)
		return
	run.sun_run["trial_run"] = run.run_id     # 测试控制：本趟已接受借明
	run.board.try_add(ItemInstance.create(run.items.get_def(&"knife")), true)     # 测试控制：凑两件能接收的武器
	var target := F._next_battle(run)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到战斗点 %d 的战前屏" % target)
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE or pre.sun_button() == null:
		t.check(false, "战前屏有「借明」键")
		R._free(g)
		return
	var audio := root.get_node_or_null("/root/Audio")
	var sound_was: bool = audio.enabled if audio != null else false
	if audio != null:
		audio.enabled = false     # 点键的音效会抽全局随机数；量全局随机流时先静音
	# 基线：打开之前
	var base := _snap(flow)
	seed(4242)
	var expect_next := randi()
	seed(4242)
	var pick: P07SunRunPick = pre.open_sun_pick()
	var rows := _open_rows(pick) if pick != null else ([] as Array[int])
	t.check(rows.size() >= 2, "能接收的武器至少两件（%s）" % [rows])
	if rows.size() < 2:
		if audio != null:
			audio.enabled = sound_was
		R._free(g)
		return
	var first := pick.current
	t.eq([pick.chosen, first], [0, rows[0]], "首次打开：没有已定的，焦点在第一件能选的")
	(pick.find_child("SunWeapon_%d" % rows[1], true, false) as Button).pressed.emit()
	t.eq(pick.current, rows[1], "点第二件：焦点换过去")
	(pick.find_child("SunWeapon_%d" % rows[0], true, false) as Button).pressed.emit()
	(pick.find_child("SunWeapon_%d" % rows[1], true, false) as Button).pressed.emit()
	t.eq(P07SunRun.plan_now(run), {}, "来回切换：只是焦点，没有已定的")
	(pick.find_child("SunClose", true, false) as Button).pressed.emit()
	t.is_null(pre.sun_pick(), "不确认就收起")
	pick = pre.open_sun_pick()
	t.eq([pick.chosen, pick.current] if pick != null else [], [0, first], "再开：没有已定的，焦点回到第一件（上次点到的第二件没留下）")
	(pick.find_child("SunClose", true, false) as Button).pressed.emit()
	t.eq(randi(), expect_next, "打开、看两件、切换、收起、再开：全局随机流没动")
	var now := _snap(flow)
	var names := ["本局", "账号", "局内随机流", "物品编号", "磁盘局存档", "磁盘账号存档"]
	for i in base.size():
		t.eq(now[i], base[i], "首次浏览退出：%s不变" % names[i])
	t.eq([run.sun_run["plan"], run.sun_run["armed"], pre.sun_button().text], [{}, {}, P07SunRun.tx("key")], "首次浏览退出：不产生预约，键仍写「借明」")
	# 正对照：确认第二件
	pick = pre.open_sun_pick()
	(pick.find_child("SunWeapon_%d" % rows[1], true, false) as Button).pressed.emit()
	(pick.find_child("SunConfirm", true, false) as Button).pressed.emit()
	var plan := P07SunRun.plan_now(run)
	t.eq(int(plan.get("uid", 0)), rows[1], "正对照：确认后已定第二件")
	var disk = JSON.parse_string(_disk(flow.save_path))
	var saved: Dictionary = (disk.get("run", disk) as Dictionary) if disk is Dictionary else {}
	t.eq(int((saved.get("sun_run", {}) as Dictionary).get("plan", {}).get("uid", 0)), rows[1], "正对照：确认即落盘")
	var back := RunState.from_dict(saved, run.chapter, run.items, run.enemies, run.sets) if not saved.is_empty() else null
	var back_plan := P07SunRun.plan_now(back) if back != null else {}
	var held := back.board.get_item(rows[1]) if back != null else null
	t.check(int(back_plan.get("uid", 0)) == rows[1] and held != null and held.def.id == run.board.get_item(rows[1]).def.id,
		"存读：仍是本场指定的那一件（编号 %d、同一种）" % rows[1])
	if back != null:
		back.dispose()
	(pick.find_child("SunClose", true, false) as Button).pressed.emit()
	# 已有确认：再浏览退出
	var kept := _snap(flow)
	seed(4243)
	expect_next = randi()
	seed(4243)
	pick = pre.open_sun_pick()
	t.eq([pick.chosen, pick.current] if pick != null else [], [rows[1], rows[1]], "已有确认时再开：写着已定的那件")
	t.check(pick != null and pick.find_children("SunWeapon_*", "Button", true, false).all(func(b: Button) -> bool: return b.disabled), "已定：换之前先取消（武器键都灰着）")
	(pick.find_child("SunClose", true, false) as Button).pressed.emit()
	t.eq(randi(), expect_next, "已有确认时再浏览：全局随机流没动")
	now = _snap(flow)
	for i in kept.size():
		t.eq(now[i], kept[i], "已有确认时再浏览退出：%s不变" % names[i])
	t.eq(int(P07SunRun.plan_now(run).get("uid", 0)), rows[1], "原确认还在")
	if audio != null:
		audio.enabled = sound_was
	R._free(g)
