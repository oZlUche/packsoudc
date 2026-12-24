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
		# orig = 原代码实际会写的（只看难度与档案章，不看开关）：用来核图上的值归不归这一项
		var orig := raw if diff != null and not exempt else 1.0
		if k == Mod171Config.HP:     # LINK-01：第二张图多的那份，不归难度开关管
			var more := LinkedTrip.hp_mult(run)
			raw *= more
			orig *= more
			v *= more
		out[k] = {"value": v, "raw": raw, "orig": orig, "source": src, "difficulty": String(diff.id) if diff != null else ""}
	return out


## 这一类敌人内容该有的最终值（中性 = 1）。field = "value"（按开关）或 "orig"（原代码会写的）。
## 关首领额外生命只去掉首领那一因子，普通生命因子照常（核心 = 普通 × 首领）
static func targets(type: StringName, eff: Dictionary, field: String = "value") -> Dictionary:
	var core := type == &"core"
	var hp := float(eff[Mod171Config.HP][field]) * (float(eff[Mod171Config.BOSS_HP][field]) if core else 1.0)
	return {EnemyKit.HP_MULT: hp, EnemyKit.STAMINA_MULT: float(eff[Mod171Config.STAMINA][field]),
		EnemyKit.SPEED_MULT: float(eff[Mod171Config.BOSS_SPEED][field]) if core else 1.0}


static func _read(content: Dictionary) -> Dictionary:
	var out := {}
	for k in KEYS_IN_CONTENT:
		out[k] = float(content.get(k, 1.0))
	return out


## 写最终值：有敌人才写。先核归属：图上这一项 = 原代码会写的值，或 = 本层上次写的值，才归本项，可以改写（中性去键）；
## 都不是 = 内容原值或别处写的（不归本项），原样保留、列进 foreign。written：本层上次给这一点写的 {键: 值}。
## 返回 {before, after, changed, enemy, foreign, written}
static func stamp(content: Dictionary, type: StringName, eff: Dictionary, written: Dictionary = {}) -> Dictionary:
	var before := _read(content)
	if not EnemyKit.has_enemy(content):
		return {"before": before, "after": before, "changed": false, "enemy": false, "foreign": [], "written": {}}
	var want := targets(type, eff)
	var orig := targets(type, eff, "orig")
	var foreign: Array = []
	var wrote := {}
	for k in want:
		var cur := float(before[k])
		var owned := is_equal_approx(cur, float(orig[k])) or (written.has(k) and is_equal_approx(cur, float(written[k])))
		if not owned:
			foreign.append(k)
			continue
		var v := float(want[k])
		if is_equal_approx(v, 1.0):
			content.erase(k)
		else:
			content[k] = v
		wrote[k] = v
	var after := _read(content)
	return {"before": before, "after": after, "changed": JSON.stringify(before) != JSON.stringify(after), "enemy": true, "foreign": foreign,
		"written": wrote}


## 猎手：渐变 × 猎手专属生命 × 共用普通生命因子。只有共用因子跟开关，渐变与专属倍率、伤害倍率保留
static func hunter_factors(run: RunState, cfg: Mod171Config) -> Dictionary:
	var eff := effective(run, cfg)
	var hs := run.hunters if run != null else null
	var ramp := hs.config.hp_for_steps(hs.step_count()) if hs != null and hs.config != null else 1.0
	var own := run.difficulty.hunter_hp_mult() if run != null and run.difficulty != null else 1.0
	var shared := float(eff[Mod171Config.HP]["value"])
	var hp := ramp * own * shared if run != null and run.difficulty != null else ramp
	var orig_hp := ramp * own * run.enemy_hp_mult() if run != null and run.difficulty != null else ramp     # = 原 HunterSystem.hp_mult
	return {"ramp": ramp, "hunter_hp": own, "shared_hp": shared, "hp": hp, "orig_hp": orig_hp,
		"stamina": float(eff[Mod171Config.STAMINA]["value"]), "orig_stamina": run.enemy_stamina_mult() if run != null else 1.0}


## 猎手内容（原 HunterSystem.build_content 写过之后）：核归属后改写生命与耐力两项，伤害不动
static func stamp_hunter(content: Dictionary, run: RunState, cfg: Mod171Config) -> Dictionary:
	var f := hunter_factors(run, cfg)
	var before := _read(content)
	var foreign: Array = []
	for pair in [[EnemyKit.HP_MULT, "hp", "orig_hp"], [EnemyKit.STAMINA_MULT, "stamina", "orig_stamina"]]:
		var k: String = pair[0]
		if not is_equal_approx(float(before[k]), float(f[pair[2]])):
			foreign.append(k)
			continue
		var v := float(f[pair[1]])
		if is_equal_approx(v, 1.0):
			content.erase(k)
		else:
			content[k] = v
	return {"before": before, "after": _read(content), "factors": f, "foreign": foreign}


## 图上已有敌人重写 + NodeEvents 四个输入同步
static func apply(run: RunState, cfg: Mod171Config, written: Dictionary = {}) -> Dictionary:
	if run == null or run.map == null:
		return {"ok": false, "why": "bad_request"}
	var eff := effective(run, cfg)
	var rows: Array = []
	var wrote := {}
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		var keep := {"enemy": String(n.content.get("enemy", "")), "strength": n.content.get("strength", null)}
		var r := stamp(n.content, NodeEvents.effective_type(n), eff, written.get(str(id), {}))
		if not bool(r["enemy"]):
			continue
		wrote[str(id)] = r["written"]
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
	return {"ok": bad.is_empty(), "why": "" if bad.is_empty() else "check", "effective": eff, "rows": rows, "check": bad, "written": wrote}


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
