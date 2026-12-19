## MOD-606 真实一局的驱动：自由模式、奉自然之神（万神院的选择），地图屏上一步步走，逐步记亲近自然的加成、
## 神坛提示、攒的值（NEAR_KEY），到了战斗点记战前预览、开战用的初始生命上限、打完清没清、再编一份，及下一场继承。
## 界面对象由测试 / 工具给的 make_game 造（make_game.call(prefix, keep)），这里只按方法名调。
## 布置：亲近自然（及升级、动物交谈）直接记进已拿（不经升级选牌）。人为布点（把点改成名义随机、实为战斗）单列为构造。
class_name Mod606Run
extends RefCounted

const KEY := "mod606"
const CHAPTER := &"free_mode"
const TALK := &"god_nature_talk"
const TALK_OPTION := &"talk"

const HOST_POINTS := [
	{"at": "core/run/map_travel.gd _arrive", "use": "先发点的事件（揭开随机点、停在战前屏），再发 moved(intent, first_visit)"},
	{"at": "core/run/modules/altar_module.gd _on_moved", "use": "moved → 各信仰效果 on_node_entered，返回的话发 noted（地图屏提示）"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd on_node_entered", "use": "第一次进、拿了亲近自然、名义类型 event/search/shop/rest/random、揭开后不是战斗 → NEAR_KEY += hp（35 / 升级 70）"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd compile_into", "use": "编玩家时 NEAR_KEY > 0 → 生命上限 +NEAR_KEY（战前屏读数与真打同一份编译）"},
	{"at": "core/run/modules/level_module.gd _on_battle → NatureCyclePerk.settle", "use": "battle_finished（结果有终局）后清掉 NEAR_KEY；打输也清"},
	{"at": "core/run/node_events.gd retreat_pending_battle / skip_pending_battle", "use": "退回 / 跳过不发 battle_finished，NEAR_KEY 留着"},
	{"at": "ui/game/map_screen.gd step", "use": "地图上点相邻的点走一步（真实入口）"},
	{"at": "save / load", "use": "Mod606Run.save / restore（开关）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var heard: Array[Dictionary] = []
var notes: Array[String] = []
var steps: Array[Dictionary] = []
var fights: Array[Dictionary] = []
var card := "near"
## 最近一次 moved 的 first 标记
var _first := {}


static func save(cfg: Mod606Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod606Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod606Config.from({})
	return Mod606Config.from(m["cfg"])


static func look(cfg: Mod606Config, r: RunState) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var l := LevelModule.of(r) if r != null else null
	return {"why": "", "card": Mod606Near.card_of(l), "hp": Mod606Near.hp_of(l), "near": Mod606Near.near(r)}


#region 开局
## [param p_card]：none / near / near_up；[param talk] 真 = 也记「动物交谈」（跳过战斗用）
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, p_card: String = "near", talk: bool = false) -> Mod606Run:
	var r := Mod606Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.card = p_card
	r.game = p_make.call(p_prefix, false)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(&"nature"):
		r.flow.meta.temples.append(&"nature")
	var chose := Pantheon.choose(r.flow.meta, &"nature")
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
	r.lv = LevelModule.of(r.run)
	if r.lv != null:
		r.lv.qual_done = maxi(r.lv.qual_done, r.lv.rules().qual_slots_at(1) - (1 if r.lv.opening_skipped() else 0))
		r.lv.offer_ids.clear()
		r.lv.offer_qual = false
		if p_card != "none":
			r.lv.taken[String(Mod606Near.NEAR)] = 1     # 布置：直接记进已拿
		if p_card == "near_up":
			r.lv.taken[String(Mod606Near.NEAR_UP)] = 1
		if talk:
			r.lv.taken[String(TALK)] = 1
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	r._wire()
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.notes.append("布置：自由模式种子 %d、起点 %d、万神院选自然之神 %s、开局信仰 %s、关猎手、体力抬满 9999；牌 %s%s" % [sd, r.here(), "成功" if chose else "失败",
		String(r.run.selected_faith), {"none": "无亲近自然", "near": "亲近自然", "near_up": "亲近自然 + 升级"}[p_card], "、动物交谈" if talk else ""])
	return r


func _wire() -> void:
	run.travel.moved.connect(func(intent: MoveIntent, first: bool) -> void:
		_first = {"to": intent.to_id, "first": first}
		heard.append({"sig": "moved", "node": intent.to_id, "first": first}))
	var altar := AltarModule.of(run)
	if altar != null:
		altar.noted.connect(func(text: String) -> void: heard.append({"sig": "noted", "text": text}))
	run.events.battle_pending.connect(func(n: MapNode, _t: StringName, _c: Dictionary) -> void: heard.append({"sig": "battle_pending", "node": n.id}))
	run.events.battle_finished.connect(func(n: MapNode, _r: BattleResult, won: bool) -> void: heard.append({"sig": "battle_finished", "node": n.id, "won": won}))
	run.events.battle_skipped.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_skipped", "node": n.id}))
	run.events.battle_retreated.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_retreated", "node": n.id}))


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


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower()
#endregion


#region 走
## 地图屏走一步，记这一步：名义 / 揭开后类型、第一次没有、该加多少、实际加了多少、提示、停在哪一屏
func step(to_id: int, stage: String) -> Dictionary:
	var node: MapNode = run.map.get_node(to_id)
	var nominal := String(node.type) if node != null else ""
	var n0 := Mod606Near.near(run)
	var h0 := heard.size()
	_first = {}
	var ok: bool = map().call("step", to_id)
	tick()
	var first := bool(_first.get("first", false)) if int(_first.get("to", -1)) == to_id else false
	var want := Mod606Near.expect(run, node, first) if not _first.is_empty() else {"gain": 0.0, "why": "no_move"}
	var n1 := Mod606Near.near(run)
	var lines: Array[String] = []
	for s: Dictionary in heard.slice(h0):
		if String(s["sig"]) == "noted":
			lines.append(String(s["text"]))
	var row := {"stage": stage, "to": to_id, "ok": ok, "nominal": nominal, "effective": String(NodeEvents.effective_type(node)) if node != null else "",
		"first": first, "moved": not _first.is_empty(), "expect": want, "near_before": n0, "near_after": n1, "gain": n1 - n0, "lines": lines,
		"screen": screen_name(), "pending_battle": not run.events.pending_battle.is_empty()}
	row["ok_gain"] = is_equal_approx(float(row["gain"]), float(want["gain"]))
	row["ok_line"] = (lines.size() == 1 and lines[0].contains(str(int(float(want["gain"])))) and lines[0].contains(str(int(n1)))) if float(want["gain"]) > 0.0 else lines.is_empty()
	steps.append(row)
	return row


## 把停着的屏收掉回地图（商店 / 搜索最小化、战利品收起、回放看完、求饶不求、营地 / 事件选最后一项）
func settle() -> String:
	for i in 16:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		if int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()
		elif run.events.pending_event() != null:
			var def := run.events.pending_event()
			flow.choose_event(maxi(0, def.options.size() - 1))
		elif not flow.hide_overlay():
			flow.resume()
		tick()
	if map().get("_level_pick") != null:
		map().call("_drop_level_pick")
	return screen_name()
#endregion


#region 战斗点
## 战前屏：编几次玩家（同一份编译），记攒的值动没动；对照编译（临时拿掉攒的值）
func preview(times: int) -> Dictionary:
	var n0 := Mod606Near.near(run)
	var hp: Array[int] = []
	for i in times:
		hp.append(Mod606Near.max_hp(run))
		tick()
	var without := Mod606Near.max_hp_without(run)
	return {"screen": screen_name(), "near_before": n0, "near_after": Mod606Near.near(run), "max_hp": hp, "without": without,
		"diff": (hp[0] - without) if not hp.is_empty() else 0, "same": hp.count(hp[0]) == hp.size() if not hp.is_empty() else false}


## 在战前屏按「开战」/「退回」/「交谈」，记开战用的生命上限、打完清没清、再编一份
func act(how: String, stage: String) -> Dictionary:
	var pv := preview(2)
	var opts: Array[String] = []
	var altar := AltarModule.of(run)
	var ptype := StringName(String(run.events.pending_battle.get("type", "battle")))
	for p in (altar.perks() if altar != null else []):
		for a in (p as FaithPerk).prebattle_actions(run, ptype):
			opts.append(String(a["option"]))
	var n0 := Mod606Near.near(run)
	var h0 := heard.size()
	var before_battle: Variant = run.events.last_battle.get("player") if run.events.last_battle is Dictionary else null
	var ret: Variant = null
	match how:
		"fight":
			var ov: Object = game.call("overlay")
			ret = ov.call("start_battle") if ov != null else false
		"retreat":
			ret = flow.retreat_battle()
		"talk":
			ret = flow.smite(TALK_OPTION)
	tick()
	var spec: Variant = run.events.last_battle.get("player") if run.events.last_battle is Dictionary else null
	var used := -1
	if spec != null and spec != before_battle:
		used = (spec as CombatantSpec).max_hp_int()
	var sigs: Array = heard.slice(h0)
	var row := {"stage": stage, "how": how, "node": here(), "ret": ret, "options": opts, "enemy": String((run.events.pending_battle.get("content", {}) as Dictionary).get("enemy", "")) if not run.events.pending_battle.is_empty() else "", "preview": pv, "near_before": n0, "near_after": Mod606Near.near(run),
		"key_after": Mod606Near.has_key(run), "used_max": used, "after_max": Mod606Near.max_hp(run), "heard": sigs, "screen": screen_name()}
	var fin := 0
	for s: Dictionary in sigs:
		if String(s["sig"]) == "battle_finished":
			fin += 1
	row["finished"] = fin
	fights.append(row)
	return row


## 当前点相邻、没去过的点：[{id, type}]
func near_nodes(types: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for nb in run.map.neighbors(here()):
		var n: MapNode = run.map.get_node(nb)
		if n != null and not n.is_visited() and (types.is_empty() or types.has(String(n.type))):
			out.append({"id": nb, "type": String(n.type)})
	return out
#endregion


#region 构造
## 把 [param id] 改成名义随机点、实为战斗（内容抄 [param from] 那个战斗点，揭开结果预先写好）
func plant_random_fight(id: int, from: int) -> Dictionary:
	var n: MapNode = run.map.get_node(id)
	var src: MapNode = run.map.get_node(from)
	var keep := {"type": n.type, "content": n.content.duplicate(true)}
	n.type = &"random"
	n.content = src.content.duplicate(true)
	n.content["resolved_type"] = "battle"
	return keep
#endregion
