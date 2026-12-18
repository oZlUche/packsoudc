## MOD-171：普通敌人与首领的难度加成分离（候选层）。原入口 = RunState.stamp_enemy_hp（开局给图上敌人写倍率）、
## NodeEvents 的四个倍率（开打 _battle_at、现造 _enemy_for 按它们写）、EnemyKit.spec_of（按内容里的倍率编译）。
##
## - [method effective]：四项各自的有效倍率与来源（difficulty 难度档 / chapter_profile 带档案的章不吃 / none 没难度 / off 单关 / invalid 坏值）
## - [method stamp]：给一份敌人内容写「最终值」：中性值把键去掉（原 stamp_* 遇 1 不写、旧值会留着），重复写不叠
## - [method apply]：重写图上已有敌人，并把同一组有效值交给 NodeEvents（开打与现造用的输入）；返回每点前后
## - [method look]：一点的预览（内容副本 + spec_of 读数）；不改难度数据、敌人种类与强度
class_name Mod171Scaling
extends RefCounted

const SRC_DIFFICULTY := "difficulty"
const SRC_PROFILE := "chapter_profile"
const SRC_NONE := "none"
const SRC_OFF := "off"
const SRC_INVALID := "invalid"

const KEYS_IN_CONTENT := [EnemyKit.HP_MULT, EnemyKit.STAMINA_MULT, EnemyKit.SPEED_MULT]


static func effective(run: RunState, cfg: Mod171Config) -> Dictionary:
	var out := {}
	var exempt := run != null and run.chapter != null and run.chapter.profile != &""
	var diff: DifficultyDef = run.difficulty if run != null else null
	for k in Mod171Config.KEYS:
		var raw := 1.0
		if diff != null:
			match k:
				Mod171Config.HP: raw = diff.enemy_hp_mult()
				Mod171Config.STAMINA: raw = diff.enemy_stamina_mult()
				Mod171Config.BOSS_HP: raw = diff.boss_hp_mult()
				Mod171Config.BOSS_SPEED: raw = diff.boss_speed_mult()
		var src := SRC_DIFFICULTY
		var v := raw
		if cfg.invalid.has(k):
			src = SRC_INVALID
			v = 1.0
		elif not bool(cfg.on.get(k, true)):
			src = SRC_OFF
			v = 1.0
		elif diff == null:
			src = SRC_NONE
			v = 1.0
		elif exempt:
			src = SRC_PROFILE
			v = 1.0
		out[k] = {"value": v, "raw": raw, "source": src, "difficulty": String(diff.id) if diff != null else ""}
	return out


## 这一类敌人内容该有的最终值（中性 = 1）
static func targets(type: StringName, eff: Dictionary) -> Dictionary:
	var core := type == &"core"
	var hp := float(eff[Mod171Config.HP]["value"]) * (float(eff[Mod171Config.BOSS_HP]["value"]) if core else 1.0)
	return {EnemyKit.HP_MULT: hp, EnemyKit.STAMINA_MULT: float(eff[Mod171Config.STAMINA]["value"]),
		EnemyKit.SPEED_MULT: float(eff[Mod171Config.BOSS_SPEED]["value"]) if core else 1.0}


static func _read(content: Dictionary) -> Dictionary:
	var out := {}
	for k in KEYS_IN_CONTENT:
		out[k] = float(content.get(k, 1.0))
	return out


## 写最终值：有敌人才写；中性值去键。返回 {before, after, changed}
static func stamp(content: Dictionary, type: StringName, eff: Dictionary) -> Dictionary:
	var before := _read(content)
	if not EnemyKit.has_enemy(content):
		return {"before": before, "after": before, "changed": false, "enemy": false}
	var want := targets(type, eff)
	for k in want:
		var v := float(want[k])
		if is_equal_approx(v, 1.0):
			content.erase(k)
		else:
			content[k] = v
	var after := _read(content)
	return {"before": before, "after": after, "changed": JSON.stringify(before) != JSON.stringify(after), "enemy": true}


## 图上已有敌人重写 + NodeEvents 四个输入同步
static func apply(run: RunState, cfg: Mod171Config) -> Dictionary:
	if run == null or run.map == null:
		return {"ok": false, "why": "bad_request"}
	var eff := effective(run, cfg)
	var rows: Array = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		var keep := {"enemy": String(n.content.get("enemy", "")), "strength": n.content.get("strength", null)}
		var r := stamp(n.content, NodeEvents.effective_type(n), eff)
		if not bool(r["enemy"]):
			continue
		r["node"] = id
		r["type"] = String(NodeEvents.effective_type(n))
		r["kept"] = String(n.content.get("enemy", "")) == keep["enemy"] and n.content.get("strength", null) == keep["strength"]
		rows.append(r)
	if run.events != null:
		run.events.enemy_hp_mult = float(eff[Mod171Config.HP]["value"])
		run.events.enemy_stamina_mult = float(eff[Mod171Config.STAMINA]["value"])
		run.events.boss_hp_mult = float(eff[Mod171Config.BOSS_HP]["value"])
		run.events.boss_speed_mult = float(eff[Mod171Config.BOSS_SPEED]["value"])
	var bad: Array = []
	for r in rows:
		if not bool(r["kept"]):
			bad.append({"field": "kind_or_strength", "node": r["node"]})
	return {"ok": bad.is_empty(), "why": "" if bad.is_empty() else "check", "effective": eff, "rows": rows, "check": bad}


## 一点的预览读数（内容副本按有效值写，再走原 spec_of 只读编译）
static func look(run: RunState, cfg: Mod171Config, content: Dictionary, type: StringName) -> Dictionary:
	var copy := content.duplicate(true)
	stamp(copy, type, effective(run, cfg))
	return {"mults": _read(copy), "stats": stats_of(run, copy), "enemy": String(copy.get("enemy", "")), "strength": copy.get("strength", null)}


static func stats_of(run: RunState, content: Dictionary) -> Dictionary:
	var spec := EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
	if spec == null or spec.baseline == null:
		return {}
	var out := {"spec_max_hp": spec.max_hp}
	for st in [BattleStats.MAX_HP, BattleStats.MAX_STAMINA, BattleStats.REGEN_STAMINA]:
		out[String(st)] = StatMath.to_float(spec.baseline.total_of(st))
	var haste := 0
	for it in spec.items:
		if it.stats != null and it.stats.has(BattleStats.HASTE):
			haste += it.stats.total_of(BattleStats.HASTE)
	out["haste"] = haste
	return out
