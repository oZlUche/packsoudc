## MOD-171 候选接线：开局（代替 stamp_enemy_hp）与读档（GameFlow 续玩只重设普通生命与耐力两项）各 apply 一次；
## 开关改了重 apply（同一组值重复 apply 不叠）。正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod171Run
extends RefCounted

const HOST_POINTS := {
	"start": "RunState.start: Mod171Scaling.apply(run, cfg) instead of stamp_enemy_hp (map enemies + NodeEvents inputs)",
	"resume": "GameFlow resume (sets events.enemy_hp_mult / enemy_stamina_mult only): Mod171Run.resume() so boss.hp / boss.speed follow the same switches",
	"temporary": "NodeEvents._enemy_for / _battle_at keep stamping from events mults; Mod171 sets those inputs (neutral = 1, existing stale keys erased on apply)",
	"config": "module settings: enemy.hp / enemy.stamina / boss.hp / boss.speed (default on; non-bool stops only that item)",
}

var run: RunState = null
var cfg: Mod171Config = null
var last: Dictionary = {}


static func attach(p_run: RunState, raw_cfg: Variant = null) -> Mod171Run:
	var m := Mod171Run.new()
	m.run = p_run
	m.cfg = Mod171Config.parse(raw_cfg)
	return m


func apply() -> Dictionary:
	last = Mod171Scaling.apply(run, cfg)
	return last


func set_config(raw_cfg: Variant) -> Dictionary:
	cfg = Mod171Config.parse(raw_cfg)
	return apply()


func resume(p_run: RunState) -> Dictionary:
	run = p_run
	return apply()


func to_dict() -> Dictionary:
	return {"cfg": cfg.to_dict()}
