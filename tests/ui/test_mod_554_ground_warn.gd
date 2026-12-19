extends RefCounted
## MOD-554：地面物品提醒 → 确认后的真实第一步。真实游戏场景（自由模式、标准行装、种子 7，无动画），
## 设置文件在隔离目录；点地图走原 _on_node_pressed → ground_warn_due → open_ground_warn，按弹窗里的真按钮（走 / 先收拾）与「不再提醒」开关。

const K := preload("res://core/run/mod_554/mod554_keys.gd")
const G := preload("res://core/run/mod_554/mod554_ground.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"


## [param quiet]：把起点两步内的点标成走过（到了不再触发战斗 / 事件，只测走与地面）
static func setup(root: Window, prefix: String, quiet := true) -> Dictionary:
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	flow.settings.leave_ground_warn = true
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, 7, [] as Array[int], null)
	var map = game.base()
	var run: RunState = flow.run
	map.pick_spawn(run.map.entry_ids[0])
	if quiet:
		for a in run.travel.available_moves():
			run.map.get_node(a).state = MapNode.State.VISITED
			for b in MapNavigator.available_moves(run.map, a):
				if b != run.travel.current_id:
					run.map.get_node(b).state = MapNode.State.VISITED
	return {"game": game, "flow": flow, "map": map, "run": run, "c": c, "start": run.travel.current_id, "prefix": prefix, "settings": p["settings"]}


static func teardown(env: Dictionary) -> void:
	env.game.queue_free()
	Support.cleanup(env.prefix)


static func drop(env: Dictionary, id: StringName, stack := 1) -> int:
	var inst := ItemInstance.create(env.c.items.get_def(id))
	inst.set_stack(stack)
	env.run.storage.insert(inst)
	return inst.uid


## 弹窗里那一行与按钮
static func popup(env: Dictionary) -> Dictionary:
	var m = env.map
	if not m.ground_warn_open():
		return {"open": false, "text": "", "ints": [], "go": null, "stay": null, "never": null}
	var ledger: LedgerRows = m._confirm.find_children("*", "LedgerRows", true, false)[0]
	var text: String = ledger.rows()[0].value
	var buttons: Array = m._confirm.find_children("*", "BaseButton", true, false)
	var go: BaseButton = null
	var stay: BaseButton = null
	for b in buttons:
		if (b as BaseButton).has_method("get") and String(b.get("text")) == UiText.t("map.ground_go"):
			go = b
		elif String(b.get("text")) == UiText.t("map.ground_stay"):
			stay = b
	return {"open": true, "text": text, "ints": G.ints_in(text), "go": go, "stay": stay, "never": m._confirm.find_child("Never", true, false)}


## 关掉的弹窗 queue_free 要到帧末才走；测试帧里不等帧，先把它清掉（同名还挂着时新弹窗会被改名 GroundWarn2，ground_warn_open 认不出）
static func flush(env: Dictionary) -> void:
	for n in (env.game as Node).find_children("GroundWarn*", "", true, false):
		if n.is_queued_for_deletion():
			n.get_parent().remove_child(n)
			n.free()


## 按弹窗里的按钮；弹窗没开 = 记一条失败，不报脚本错
static func press(t: TestCase, b: BaseButton, what: String) -> void:
	t.check(b != null, "按钮在：" + what)
	if b != null:
		b.pressed.emit()


static func tick(t: TestCase, c: BaseButton, what: String) -> void:
	t.check(c != null, "开关在：" + what)
	if c != null:
		c.button_pressed = true


static func click(env: Dictionary, id: int) -> void:
	flush(env)
	env.map._on_node_pressed(id, MOUSE_BUTTON_LEFT, false)


static func _far(env: Dictionary) -> int:
	var run: RunState = env.run
	for id in run.map.node_ids():
		if id != run.travel.current_id and not run.travel.available_moves().has(id) and Array(env.map.walk_path(id)).is_empty():
			return id
	return -1


static func frame_keys(t: TestCase, root: Window) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var env := setup(root, "mod554k")
	drop(env, &"bandage")
	t.eq(G.ground(env.run, {K.KEY: false}), {"own": "off", "why": "set"}, "关：不出清单")
	click(env, env.run.travel.available_moves()[0])
	t.check(env.map.ground_warn_open(), "关明细不影响原弹窗")
	teardown(env)


static func frame_empty_and_stack(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod554a")
	var a: int = env.run.travel.available_moves()[0]
	t.eq(G.ground(env.run).items, 0, "空地面")
	t.check(not env.map.ground_warn_due(), "空地面：不提醒")
	var c0: int = env.run.travel.clock.total
	click(env, a)
	t.eq([env.map.ground_warn_open(), env.run.travel.current_id], [false, a], "空地面：点了直接走")
	t.check(env.run.travel.clock.total > c0, "扣了时")
	teardown(env)
	env = setup(root, "mod554b")
	drop(env, &"earth_crystal", 3)
	drop(env, &"bandage")
	var own := G.ground(env.run)
	t.eq([own.items, own.pieces], [2, 4], "独立清单：2 件，一共 4 个（一摞 3 个）")
	click(env, env.run.travel.available_moves()[0])
	var p := popup(env)
	t.check(p.open, "地上有东西：弹窗")
	t.eq(p.ints.slice(0, 2), [own.items, own.value_items], "弹窗：件数 %d、标价 %d（按件，不乘摞）" % [own.items, own.value_items])
	t.check(own.value_pieces > own.value_items, "按个算应是 %d，弹窗少算了摞里另外 2 个" % own.value_pieces)
	t.eq(env.run.travel.current_id, env.start, "弹窗开着：没动")
	teardown(env)


static func frame_go_adjacent_and_multi(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod554c")
	var uid := drop(env, &"bandage")
	var a: int = env.run.travel.available_moves()[0]
	var c0: int = env.run.travel.clock.total
	click(env, a)
	click(env, a)
	t.eq(env.map._confirm.get_parent().get_children().filter(func(n): return n.name == "GroundWarn").size(), 1, "重复点击：仍只一个弹窗")
	t.eq(env.run.travel.current_id, env.start, "重复点击：没动")
	press(t, popup(env).go, "走")
	t.eq([env.map.ground_warn_open(), env.run.travel.current_id], [false, a], "相邻：按「走」之后第一步就是目标")
	t.check(env.run.travel.clock.total > c0, "实扣行动点")
	t.eq(G.where(env.run, [uid]), {uid: "kept@%d" % env.start}, "原点物品留在原点")
	t.check(not env.map.ground_warn_due(), "到了新点：脚下没东西，下次不提醒")
	# 多步：回原点（东西回到脚下），把 a 标走过，去 a 的另一边
	env.map.step(env.start)
	t.eq(G.where(env.run, [uid]), {uid: "here@%d" % env.start}, "回到原点：东西回到脚下")
	t.check(env.map.ground_warn_due(), "回到原点：又该提醒")
	var b := -1
	for nb in MapNavigator.available_moves(env.run.map, a):
		if nb != env.start and not env.run.travel.available_moves().has(nb):
			b = nb
			break
	click(env, b)
	t.check(env.map.ground_warn_open(), "多步目标：先弹窗")
	press(t, popup(env).go, "走")
	t.eq([env.run.travel.history[-2], env.run.travel.current_id], [a, b], "多步：确认后经 a 连走到 b")
	t.eq(G.where(env.run, [uid]), {uid: "kept@%d" % env.start}, "多步：物品仍归原点")
	teardown(env)


static func frame_other_node(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod554d")
	var uid := drop(env, &"bandage")
	var a: int = env.run.travel.available_moves()[0]
	env.map.step(a)
	t.eq(G.where(env.run, [uid]), {uid: "kept@%d" % env.start}, "其他点有物")
	var nb: Array = Array(env.run.travel.available_moves()).filter(func(x): return x != env.start)
	click(env, nb[0] if not nb.is_empty() else env.start)
	t.eq(env.map.ground_warn_open(), false, "别的点有东西、脚下没有：不提醒")
	teardown(env)


static func frame_unreachable_and_never(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod554e", false)
	drop(env, &"bandage")
	var far := _far(env)
	t.check(far >= 0, "找到走不到的点")
	click(env, far)
	var p := popup(env)
	t.check(p.open, "走不到的点：也先弹窗")
	tick(t, p.never, "不再提醒")
	var c0: int = env.run.travel.clock.total
	press(t, p.go, "走")
	t.eq([env.run.travel.current_id, env.run.travel.clock.total], [env.start, c0], "拒走：原地、不扣时")
	t.eq(env.flow.settings.leave_ground_warn, false, "拒走时偏好已改成不再提醒")
	var saved := GameSettings.load_from(env.settings)
	t.eq(saved.leave_ground_warn, false, "写进的是隔离目录里的设置文件")
	click(env, env.run.travel.available_moves()[0])
	t.eq(env.map.ground_warn_open(), false, "下一次不再提醒")
	teardown(env)
	env = setup(root, "mod554f")
	drop(env, &"bandage")
	click(env, env.run.travel.available_moves()[0])
	p = popup(env)
	tick(t, p.never, "不再提醒")
	press(t, p.stay, "先收拾")
	t.eq([env.map.ground_warn_open(), env.run.travel.current_id, env.flow.settings.leave_ground_warn], [false, env.start, true], "勾选后取消：留下，偏好不改")
	click(env, env.run.travel.available_moves()[0])
	t.check(env.map.ground_warn_open(), "下一次照常提醒")
	p = popup(env)
	tick(t, p.never, "不再提醒")
	var a: int = env.run.travel.available_moves()[0]
	press(t, p.go, "走")
	t.eq([env.run.travel.current_id, env.flow.settings.leave_ground_warn], [a, false], "勾选后离开：走了，偏好改成不再提醒")
	teardown(env)


## 同一帧里关了再开：旧弹窗还没走，新弹窗被引擎改名，宿主 ground_warn_open 按名字认不出（只在不隔帧时出现）
static func frame_same_frame_reopen(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod554g")
	drop(env, &"bandage")
	var a: int = env.run.travel.available_moves()[0]
	click(env, a)
	press(t, popup(env).stay, "先收拾")
	env.map.open_ground_warn(a)
	t.eq([env.map.confirm_open(), env.map.ground_warn_open(), String(env.map._confirm.name) != "GroundWarn"], [true, false, true], "同帧重开：弹窗在，但按名字认不出（%s）" % env.map._confirm.name)
	flush(env)
	env.map.cancel_extract()
	flush(env)
	click(env, a)
	t.check(env.map.ground_warn_open(), "隔开（旧的真正走掉）后照常认得")
	teardown(env)
