## MOD-605 真实一局的驱动：自由模式、奉自然之神（万神院的选择，开局 begin 给信仰），地图上走进一场战斗停在战前准备屏，
## 在那一屏上按「交谈」/「开战」，逐次记下：按钮看得见没有、提交时资格还在不在、战斗启动 / 结束 / 跳过信号、点用过没有、
## 赠物编号与位置（地上的序号、摆放点）、自然赠物的抽取次数与随机流、下一场遭遇。
## 界面对象由测试 / 工具给的 make_game 造（make_game.call(prefix, keep)：keep 真 = 不清存档，读档重开用），这里只按方法名调。
## 构造：「动物交谈」这张牌直接记进已拿（不经升级选牌），首领 / 空池 / 待战失效都在这一局上临时改、用完还原，单列为构造。
class_name Mod605Run
extends RefCounted

const KEY := "mod605"
const CHAPTER := &"free_mode"
const SEED := 7
const OPTION := &"talk"

const HOST_POINTS := [
	{"at": "core/run/faith/perks/nature_cycle_perk.gd prebattle_actions", "use": "按钮资格：有等级模块、拿了动物交谈、不是核心点、有等着的一场、对手编得出、敌人种类 beast"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd prebattle_apply", "use": "提交：选项是 talk、有等着的一场、按类型重判资格 → 先抽赠物（rng_for 让 gift_n +1）→ skip_pending_battle → give 放地上，记 talk_last"},
	{"at": "core/run/game_flow.gd smite", "use": "战前屏信仰按钮的入口：找给出这个选项的效果，prebattle_apply 成功才 _flush"},
	{"at": "core/run/node_events.gd _battle_at / pending_battle / skip_pending_battle / start_pending_battle", "use": "停在战前屏、发 battle_pending；跳过 = 清待战、点算用过、发 battle_skipped；开战 = _fight 发 battle_finished"},
	{"at": "core/run/faith/nature_gifts.gd pool / roll / rng_for / give", "use": "自然系道具池（搜索候选、去掉锁着的与 SKIP）；先抽档再档内平均；种子 run_seed:nature:talk:gift_n；放进地上（ItemStash.insert）并发 gifted"},
	{"at": "ui/game/prebattle_screen.gd _build / smite", "use": "开屏时按 prebattle_actions 建按钮（带 perk_option），按下调 flow.smite；按钮建好后不随状态重建"},
	{"at": "core/run/game_flow.gd hide_overlay / save / continue_run", "use": "等着开打时叠层收不起；存档带 pending_battle 与 god_state，读档回来停回战前屏"},
	{"at": "save / load", "use": "Mod605Run.save / restore（开关）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
## 信号流水：{sig, node, ...}
var heard: Array[Dictionary] = []
var notes: Array[String] = []
var book: Array[Dictionary] = []
var card := true
var entry := -1


static func save(cfg: Mod605Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod605Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod605Config.from({})
	return Mod605Config.from(m["cfg"])


## 开关关了 / 写坏了只停明细
static func look(cfg: Mod605Config, r: RunState) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var type := Mod605Talk.pending_type(r)
	return {"why": "", "type": String(type), "enemy": String(Mod605Talk.enemy_id(r)), "eligible": Mod605Talk.why_not(r, type),
		"host": Mod605Talk.host_offers(r, type), "submit": Mod605Talk.submit_plan(r)}


#region 开局
## [param p_entry] 从哪个起点出发；[param p_card] 假 = 不记「动物交谈」（无对应牌）
static func open(p_make: Callable, p_prefix: String, sd: int = SEED, p_entry: int = 1, p_card: bool = true) -> Mod605Run:
	var r := Mod605Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.card = p_card
	r.entry = p_entry
	r.game = p_make.call(p_prefix, false)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(Mod605Talk.FAITH):
		r.flow.meta.temples.append(Mod605Talk.FAITH)     # 存档状态：自然神殿已解锁
	var chose := Pantheon.choose(r.flow.meta, Mod605Talk.FAITH)
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", p_entry if r.run.map.entry_ids.has(p_entry) else r.run.map.entry_ids[0])
	r.lv = LevelModule.of(r.run)
	if r.lv != null:
		r.lv.qual_done = maxi(r.lv.qual_done, r.lv.rules().qual_slots_at(1) - (1 if r.lv.opening_skipped() else 0))
		r.lv.offer_ids.clear()
		r.lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	if p_card and r.lv != null:
		r.lv.taken[String(Mod605Talk.CARD)] = 1     # 布置：直接记进已拿（不经升级选牌）
	r._wire()
	r.notes.append("布置：自由模式种子 %d、起点 %d、万神院选自然之神 %s、开局信仰 %s、关猎手、体力抬满 9999%s" % [sd, r.here(), "成功" if chose else "失败",
		String(r.run.selected_faith), "、「动物交谈」直接记进已拿" if p_card else "、不拿「动物交谈」"])
	return r


func _wire() -> void:
	run.events.battle_pending.connect(func(n: MapNode, type: StringName, content: Dictionary) -> void:
		heard.append({"sig": "battle_pending", "node": n.id, "type": String(type), "enemy": String(content.get("enemy", ""))}))
	run.events.battle_finished.connect(func(n: MapNode, _r: BattleResult, won: bool) -> void:
		heard.append({"sig": "battle_finished", "node": n.id, "won": won}))
	run.events.battle_skipped.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_skipped", "node": n.id}))
	run.events.battle_retreated.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_retreated", "node": n.id}))
	if lv != null:
		lv.gifted.connect(func(inst: ItemInstance, on_ground: bool) -> void:
			heard.append({"sig": "gifted", "uid": inst.uid if inst != null else -1, "def": String(inst.def.id) if inst != null and inst.def != null else "", "says_ground": on_ground}))


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func tick() -> void:
	for i in 3:
		game.call("_process", 1.0 / 60.0)


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


## 当前点相邻、还没去过的战斗 / 精英点：[{id, type, enemy, species}]
func fights_near() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for nb in run.map.neighbors(here()):
		var n: MapNode = run.map.get_node(nb)
		if n == null or n.is_visited() or not NodeEvents.effective_type(n) in [&"battle", &"elite"]:
			continue
		var en := StringName(String(n.content.get("enemy", "")))
		var d: Variant = run.events.enemies.enemy(en) if en != &"" else null
		out.append({"id": nb, "type": String(NodeEvents.effective_type(n)), "enemy": String(en), "species": String(d.species) if d != null else ""})
	return out


## 打完 / 交谈完的叠层看完（回放 resume、战利品收起），回到地图；升级选牌收起
func settle() -> String:
	for i in 12:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		if int(flow.screen) == GameFlow.Screen.LOOT:
			flow.hide_overlay()
		elif int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()     # 打输了：不求饶，照扣体力（体力已抬满）
		else:
			flow.resume()
		tick()
	if map().get("_level_pick") != null:
		map().call("_drop_level_pick")
	return screen_name()


## 地图屏上点相邻的点走一步（真实入口 map_screen.step）。返回停在了哪一屏
func walk(to_id: int) -> Dictionary:
	var h0 := heard.size()
	var ok: bool = map().call("step", to_id)
	tick()
	return {"ok": ok, "at": here(), "screen": screen_name(), "pending": not run.events.pending_battle.is_empty(), "heard": heard.slice(h0)}
#endregion


#region 战前屏
func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


func prebattle() -> Object:
	if int(flow.screen) != GameFlow.Screen.PREBATTLE:
		return null
	return game.call("overlay")


## 战前屏上「交谈」这个按钮（开屏时按 prebattle_actions 建的）
func talk_button() -> Button:
	var ov := prebattle()
	return _find(ov as Node) if ov != null else null


static func _find(n: Node) -> Button:
	if n == null:
		return null
	if n is Button and n.has_meta("perk_option") and StringName(n.get_meta("perk_option")) == OPTION:
		return n as Button
	for c in n.get_children():
		var b := _find(c)
		if b != null:
			return b
	return null


## 窗口上看得见的：哪一屏、交谈按钮有没有 / 看得见 / 灰没灰 / 字 / 提示，开战能不能按
func window() -> Dictionary:
	tick()
	var b := talk_button()
	var ov := prebattle()
	return {"screen": screen_name(), "button": b != null, "visible": b != null and b.is_visible_in_tree(), "disabled": b != null and b.disabled,
		"label": b.text if b != null else "", "tip": b.tooltip_text if b != null else "", "fight": ov != null and String(ov.call("can_start")) == ""}
#endregion


#region 提交与记录
## 按交谈按钮（真实按钮的 pressed）。[param b] 给旧按钮 = 重复提交
func press_talk(stage: String, b: Button = null) -> Dictionary:
	var btn := b if b != null else talk_button()
	return _record(stage, "press_talk", func() -> Variant:
		if btn == null or not is_instance_valid(btn):
			return "no_button"
		btn.pressed.emit()
		return "pressed")


## 按「开战」（战前屏 start_battle，与战旗同一条路）
func press_fight(stage: String) -> Dictionary:
	var ov := prebattle()
	return _record(stage, "press_fight", func() -> Variant:
		return ov.call("start_battle") if ov != null else "no_screen")


## 不经按钮直接走流程入口（重复提交 / 按钮不在了）
func direct_talk(stage: String) -> Dictionary:
	return _record(stage, "flow_smite", func() -> Variant: return flow.smite(OPTION))


func _record(stage: String, how: String, act: Callable) -> Dictionary:
	var type := Mod605Talk.pending_type(run)
	var node_id := int(run.events.pending_battle.get("node", here()))
	var node: MapNode = run.map.get_node(node_id) if run.map.has_node(node_id) else null
	var row := {"stage": stage, "how": how, "type": String(type), "enemy": String(Mod605Talk.enemy_id(run)), "node": node_id,
		"visited_before": node != null and node.is_visited(), "why": Mod605Talk.why_not(run, type), "host": Mod605Talk.host_offers(run, type),
		"plan": Mod605Talk.submit_plan(run), "window": window(), "screen_before": screen_name()}
	var a := Mod605Talk.snap(run)
	var h0 := heard.size()
	var ret: Variant = act.call()
	tick()
	var b := Mod605Talk.snap(run)
	row["ret"] = ret
	row["screen_after"] = screen_name()
	row["visited_after"] = node != null and node.is_visited()
	row["heard"] = heard.slice(h0)
	row["delta"] = Mod605Talk.delta(a, b)
	row["before"] = a
	row["after"] = b
	row["gifts"] = gifts_of(row["heard"])
	row["judge"] = judge(row)
	book.append(row)
	return row


## 信号里给的赠物此刻在哪：地上第几个、摆放点；背包；都没有
func gifts_of(sigs: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in sigs:
		if String(s["sig"]) != "gifted":
			continue
		var uid := int(s["uid"])
		var at := "都没有"
		var idx := -1
		var spot := Vector2(-1, -1)
		if run.storage.has_item(uid):
			at = "地上"
			idx = run.storage.index_of(uid)
			spot = run.storage.spot_of(uid)
		elif run.board.get_item(uid) != null:
			at = "背包"
		out.append({"uid": uid, "def": s["def"], "says_ground": s["says_ground"], "at": at, "index": idx, "spot": spot})
	return out


static func count(sigs: Array, name: String) -> int:
	var n := 0
	for s: Dictionary in sigs:
		if String(s["sig"]) == name:
			n += 1
	return n


## 按提交前的判断核对实际：skip / roll_only / refuse / 开战
static func judge(row: Dictionary) -> Dictionary:
	var fails: Array[String] = []
	var d: Dictionary = row["delta"]
	var sigs: Array = row["heard"]
	var gifts: Array = row["gifts"]
	var path := String((row["plan"] as Dictionary)["path"]) if String(row["how"]) != "press_fight" else "fight"
	if String(row["how"]) == "press_talk" and str(row["ret"]) == "no_button":
		path = "refuse"     # 窗口上没有按钮可按
	var skipped := count(sigs, "battle_skipped")
	var finished := count(sigs, "battle_finished")
	match path:
		"skip":
			var want := String(((row["plan"] as Dictionary)["predict"] as Dictionary)["def"])
			if skipped != 1: fails.append("跳过信号 %d 次" % skipped)
			if finished != 0: fails.append("战斗结束信号 %d 次" % finished)
			if not bool(d["pending_cleared"]): fails.append("待战没清")
			if not bool(row["visited_after"]): fails.append("点没算用过")
			if int(d["gift_n"]) != 1: fails.append("赠物次数 %+d" % int(d["gift_n"]))
			if want == "":
				if not gifts.is_empty(): fails.append("空池却给了")
			else:
				if gifts.size() != 1: fails.append("赠物 %d 件" % gifts.size())
				elif String(gifts[0]["def"]) != want: fails.append("赠物 %s，预测 %s" % [gifts[0]["def"], want])
				elif String(gifts[0]["at"]) != "地上" or not (d["new_ground"] as Array).has(int(gifts[0]["uid"])): fails.append("赠物不在地上")
				if String(d["talk_last"]) != want: fails.append("talk_last %s" % d["talk_last"])
		"roll_only":
			if int(d["gift_n"]) != 1: fails.append("赠物次数 %+d" % int(d["gift_n"]))
			if skipped + finished != 0 or not gifts.is_empty(): fails.append("动了战斗或给了东西")
		"refuse":
			if int(d["gift_n"]) != 0 or skipped + finished != 0 or not gifts.is_empty() or bool(d["pending_cleared"]) or not (d["new_ground"] as Array).is_empty():
				fails.append("拒绝却有变化")
		"fight":
			if finished != 1: fails.append("战斗结束信号 %d 次" % finished)
			if skipped != 0: fails.append("跳过信号 %d 次" % skipped)
			if int(d["gift_n"]) != 0 or not gifts.is_empty(): fails.append("开战却给了赠物")
	return {"path": path, "ok": fails.is_empty(), "fails": fails}
#endregion


#region 关闭重开、构造
## 等着开打时叠层收不收得起（宿主：收不起）
func try_hide() -> bool:
	return flow.hide_overlay()


## 存档、关掉这一屏，另开一个游戏读档（continue_run），停回哪一屏
func reopen() -> Dictionary:
	var saved := flow.save()
	var before := Mod605Talk.snap(run)
	close()
	game = make.call(prefix, true)
	flow = game.get("flow")
	game.get_script().set("fades_allowed", false)
	if flow.settings != null:
		flow.settings.ui_fades = false
	var went := flow.continue_run()
	run = flow.run
	lv = LevelModule.of(run) if run != null else null
	if run == null:
		return {"saved": saved, "went": went, "run": false}
	run.set_module_enabled(&"hunters", false)
	_wire()
	tick()
	var after := Mod605Talk.snap(run)
	return {"saved": saved, "went": went, "run": true, "screen": screen_name(), "gift_n": [before["gift_n"], after["gift_n"]],
		"pending": [before["pending_node"], after["pending_node"]], "ground": [before["ground"], after["ground"]], "card": lv != null and lv.has_card(Mod605Talk.CARD)}


## 构造：自然系道具全锁上（这一局的道具表，用完还原原来锁着的那批）
func with_empty_pool(f: Callable) -> Variant:
	var old: Array = (run.items.get("_locked") as Dictionary).keys()
	var lock: Array = old.duplicate()
	for d in NatureGifts.pool(run, NatureGifts.NATURE):
		lock.append(d.id)
	run.items.set_locked(lock)
	var out: Variant = f.call()
	run.items.set_locked(old)
	return out


## 构造：等着的这一场整个清掉（提交前已失效），f 跑完放回
func with_cleared(f: Callable) -> Variant:
	var keep := run.events.pending_battle.duplicate(true)
	run.events.pending_battle = {}
	var out: Variant = f.call()
	if run.events.pending_battle.is_empty():
		run.events.pending_battle = keep
	return out


## 构造：等着的这一场临时改一项（type / enemy / node），f 跑完还原
func with_pending(field: String, value: Variant, f: Callable) -> Variant:
	var pb := run.events.pending_battle
	var keep: Variant = (pb["content"] as Dictionary).get("enemy") if field == "enemy" else pb.get(field)
	if field == "enemy":
		(pb["content"] as Dictionary)["enemy"] = value
	else:
		pb[field] = value
	var out: Variant = f.call()
	if not run.events.pending_battle.is_empty():
		if field == "enemy":
			(run.events.pending_battle["content"] as Dictionary)["enemy"] = keep
		else:
			run.events.pending_battle[field] = keep
	return out
#endregion
