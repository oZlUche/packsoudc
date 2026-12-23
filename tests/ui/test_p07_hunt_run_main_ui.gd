## P07-L1-03 第三段 · 界面（中文）：分标面板里改主目标（三键、默认原推荐亮着；改了副目标键跟着换、预览按新主目标写；
## 已定的分标在改主目标时立即作废）；开了偏好的一趟，选牌框下那一块写「选用」；万神院读写接口写账号并落盘、写不成退回
extends RefCounted

const H := preload("res://tests/run/test_p07_hunt_run.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PREFIX := "p07_hunt_run_main"


static func _texts(pick: Node, pattern: String) -> Array:
	return pick.find_children(pattern, "Button", true, false).map(func(b: Button) -> String: return b.text)


static func frame_main_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-03 第三段 · 面板改主目标：三键、默认护甲；改恢复 → 副目标护甲 / 攻击节奏、预览跟着写；确认后再改主目标，原确认作废")
	var was := UiText.lang
	UiText.lang = "zh"
	var foe := CombatantRuntime.from_spec(H._foe(100.0, 20.0, true), 1)
	var pick := P07HuntRunPick.new(null, foe)
	root.add_child(pick)
	t.eq(_texts(pick, "HuntMain_*"), ["护甲", "恢复", "攻击节奏"], "主目标三键（对手实有的）")
	t.eq(pick.current["main"], "armor", "默认原推荐：护甲")
	(pick.find_child("HuntMain_regen", true, false) as Button).pressed.emit()
	t.eq([pick.current["main"], pick.current["second"]], ["regen", "armor"], "改成恢复：副目标回默认护甲")
	t.eq(_texts(pick, "HuntSecond_*"), ["护甲", "攻击节奏"], "副目标键跟着换")
	t.check(pick.text().contains("主目标：恢复") and pick.text().contains("改为：护甲第一档（第 6 点）"), "预览按新主目标写")
	var sent := [""]
	pick.submitted.connect(func(x: String) -> void: sent[0] = x)
	var gone := [0]
	pick.cancelled.connect(func() -> void: gone[0] += 1)
	(pick.find_child("HuntConfirm", true, false) as Button).pressed.emit()
	t.eq([sent[0], pick.chosen, pick.current["main"]], ["armor", "armor", "regen"], "确认：主恢复、副护甲（战前屏一并交主目标）")
	(pick.find_child("HuntMain_tempo", true, false) as Button).pressed.emit()
	t.eq([gone[0], pick.chosen, pick.current["main"], pick.current["second"]], [1, "", "tempo", "armor"], "再改主目标：原确认立即作废，副目标刷新")
	t.not_null(pick.find_child("HuntConfirm", true, false), "回到能确认")
	pick.free()
	var one := P07HuntRunPick.new(null, CombatantRuntime.from_spec(H._foe(0.0, 0.0, true), 1))
	root.add_child(one)
	t.check(one.find_child("HuntMainKeys", true, false) == null and one.find_child("HuntConfirm", true, false) == null, "只有一种本领：没有主目标键、没有确认（照原专拆）")
	one.free()
	UiText.lang = was


static func frame_memory(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-03 第三段 · 账号偏好接口与「选用」：没发现不开；发现后开偏好写账号并落盘；开了偏好的一趟选牌那块写「选用【分标】」")
	var was := UiText.lang
	UiText.lang = "zh"
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	t.check(not flow.hunt_memory_open() and not flow.hunt_memory_prefer(true), "没发现：读写都关着")
	flow.meta.hunt_share = {"discovered": true, "prefer": false}
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_battle_coins = false
	flow.settings.p07_encounter = false
	t.check(not flow.hunt_memory_open(), "候选开关关着：不给")
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_battle_coins = true
	flow.settings.p07_encounter = true
	t.check(flow.hunt_memory_open() and flow.hunt_memory_prefer(true), "发现后：开偏好")
	var back := MetaSave.read(flow.items, flow.meta_path)
	t.eq(back.hunt_share if back != null else {}, {"discovered": true, "prefer": true}, "落盘")
	var run := H._hunt_run(146)
	if run != null:
		P07HuntRun.start(run, flow.meta)
		var keep := flow.run
		flow.run = run
		var box := P07HuntRunBox.new(flow, "pick|0")
		root.add_child(box)
		t.eq([(box.find_child("HuntTitle", true, false) as Label).text, _texts(box, "*").has("选用")], ["选用【分标】", true], "开了偏好：标题与键写「选用」")
		box.free()
		flow.run = keep
		run.dispose()
	R._free(g)
	UiText.lang = was
