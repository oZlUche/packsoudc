## MOD-199：真实路线复测。free_mode 种子 4242，难度 = 171 专测的构造档（普通生命 +50%、耐力 +30%、首领生命 +40%、速度 +20%）。
## 标准装具、无角色（基线生命 1000000，只为走得到核心）。出发 → 走一步存档 → 两轮新 GameFlow.continue_run（每轮走一步再存）→ 自然走到核心，战前停住分列预览、编译，开打到分出胜负。
## 参数（第一项）：on（四项全开）| speedoff（只关首领速度，作实战速度对照）| bossoff（只关首领额外生命）
##   godot --headless --path . -s res://tools/mod_199_route.gd -- on
extends SceneTree

const S := preload("res://tests/run/flow_support.gd")
const A := preload("res://tests/run/test_mod_171_scaling.gd")
const C := preload("res://core/run/mod_171/mod171_config.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const PREFIX := "mod199_route"

var c: TestSupport.Content
var d: DifficultyDef
var sw := {}


func _flow(keep: bool) -> GameFlow:
	var f := S.flow(c, PREFIX, 1000000.0, null, keep)
	f.difficulties.append(d)
	f.settings.battle_trace = false
	if not sw.is_empty():
		f.scaling_switch = func(k: String) -> Variant: return sw.get(k, null)
	return f


func _four(r: RunState) -> String:
	return "%.2f/%.2f/%.2f/%.2f" % [r.events.enemy_hp_mult, r.events.enemy_stamina_mult, r.events.boss_hp_mult, r.events.boss_speed_mult]


## 到核心的步数（绕开撤离点：叠层第 0 项就是撤离）
func _dist(g: MapGraph, core: int) -> Dictionary:
	var out := {core: 0}
	var q: Array[int] = [core]
	while not q.is_empty():
		var id: int = q.pop_front()
		for n in g.neighbors(id):
			if out.has(n) or g.get_node(n).type == &"extract":
				continue
			out[n] = int(out[id]) + 1
			q.append(n)
	return out


## 朝核心走一步（沿最短路，不进核心），叠层看完
func _step(f: GameFlow, core: int) -> void:
	var dist := _dist(f.run.map, core)
	var best := -1
	for n in f.run.travel.available_moves():
		if n != core and dist.has(n) and (best < 0 or int(dist[n]) < int(dist[best])):
			best = n
	if best >= 0 and f.step_to(best):
		S.settle(f)
	print("  step -> %d  screen=%d over=%s phase=%d four=%s" % [f.run.travel.current_id, f.screen, f.run.is_over(), f.run.phase, _four(f.run)])


func _initialize() -> void:
	var mode := "on"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		mode = args[0]
	if mode == "speedoff":
		sw = {C.BOSS_SPEED: false}
	elif mode == "bossoff":
		sw = {C.BOSS_HP: false}
	c = TestSupport.load_content("free_mode", ["events", "characters", "difficulties", "hunter_defs", "loadouts"])
	d = A._diff()
	S.cleanup(PREFIX)
	var f := _flow(false)
	S.pass_tutorials(f)
	f.begin(c.chapter, GF._loadout(c, &"standard"), 4242, [] as Array[int], null, [], d)     # 无角色 = 基线生命 1000000，标准装具
	var core := A._first(f.run, &"core").id
	print("mode=%s start four=%s core=%d map_core=%.2f" % [mode, _four(f.run), core, float(f.run.map.get_node(core).content.get(EnemyKit.HP_MULT, 1.0))])
	if f.run.phase == RunState.Phase.PICK_SPAWN:
		print("spawn=%d ok=%s" % [f.run.map.entry_ids[0], f.pick_spawn(f.run.map.entry_ids[0])])
	S.settle(f)
	_step(f, core)
	print("save=", f.save())
	for i in 2:
		f.run.dispose()
		f = _flow(true)
		print("resume %d load=%s four=%s" % [i + 1, f.continue_run(), _four(f.run)])
		S.settle(f)
		_step(f, core)
		print("save=", f.save())
	var guard := 0
	while not f.run.travel.available_moves().has(core) and not f.run.is_over() and guard < 40:
		guard += 1
		_step(f, core)
	var ok := f.step_to(core)
	guard = 0
	while GameFlow.is_overlay(f.screen) and f.screen != GameFlow.Screen.PREBATTLE and guard < 20:
		guard += 1
		S.settle_one(f)
	var r := f.run
	print("at core=%s pos=%d screen=%d four=%s" % [ok, r.travel.current_id, f.screen, _four(r)])
	var pb: Dictionary = r.events.pending_battle
	var content: Dictionary = (pb.get("content", {}) as Dictionary).duplicate(true)
	var node := r.map.get_node(core)
	var look := Mod171Scaling.look(r, Mod171Config.parse(sw), node.content, &"core")
	print("preview  mults=%s stats=%s" % [look["mults"], look["stats"]])
	print("compile  hp=%.2f speed=%.2f stats=%s" % [float(content.get(EnemyKit.HP_MULT, 1.0)), float(content.get(EnemyKit.SPEED_MULT, 1.0)),
		Mod171Scaling.stats_of(r, content)])
	var got: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, won: bool) -> void: got.append([res, won]))
	f.start_battle()
	if got.is_empty():
		print("battle: no result, screen=%d" % f.screen)
	else:
		var res: BattleResult = got[0][0]
		var fired := 0
		var first := -1
		for e in res.log:
			if e.name == BattleEvent.ITEM_FIRED and e.side == 1:
				fired += 1
				if first < 0:
					first = e.time
		var secs := res.duration_sec()
		print("battle   won=%s winner=%d duration=%.2fs enemy_fired=%d (%.3f/s) first_enemy_fire=%.3fs enemy_cd=%s" % [got[0][1], res.winner, secs, fired,
			fired / maxf(secs, 0.001), StatMath.to_float(first) if first >= 0 else -1.0, res.initial.get("cooldowns", [[], []])[1]])
	S.settle(f)
	print("end screen=%d over=%s" % [f.screen, r.is_over()])
	r.dispose()
	S.cleanup(PREFIX)
	quit()
