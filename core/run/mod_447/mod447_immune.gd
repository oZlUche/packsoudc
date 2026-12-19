## MOD-447：指定状态免疫与施加效果的阻断时点。
## 名单链路：EnemyDef.immune_buffs →（EnemyKit.spec_of）CompileInput.immune_buffs →（compile 拷贝）CombatantSpec.immune_buffs →
## （BattleInputCodec 往返）→ CombatantRuntime.immune_buffs。实战 ApplyStatus.give：名单上的 id 在反应与增层之前就拦（apply_buff 只记一笔追踪 immune，
## 不发事件、不跑 on_apply）；不在名单上的走元素反应 → apply_buff（不可叠层的再上一次 = 只刷新，发 delta 0 的 status_stacked）→ 发 status_applied → on_apply。
## 元素之躯（has_element_aura）是另一条路：不在名单里，只在 apply_buff 里挡同元素。
## 这里用测试配置的通用双方与状态，同一配置只换免疫名单，按受击方逐次读原追踪与原事件，与独立推算对照。只读，不改宿主。
class_name Mod447Immune
extends RefCounted

const MARK := &"mod447_mark"
const TWIN := &"mod447_mark_twin"     # 与 MARK 同显示名、不同 id
const SOLO := &"mod447_solo"          # 不可叠层：再上一次只刷新
const ICE := &"mod447_ice"            # 元素印：冰
const FIRE := &"mod447_fire"          # 元素印：火（与冰反应「淬裂」）
const HOOK := &"mod447_hook"          # 带 on_apply：给对手再上一层 TAG
const TAG := &"mod447_tag"
const IDS := [MARK, TWIN, SOLO, ICE, FIRE, HOOK, TAG]
const FIGHT_SEC := 0.5

## 同一配置下只换的免疫名单（最后一项另加火之躯，作对照）
const LISTS := [
	{"name": "无名单", "immune": []},
	{"name": "免 mark", "immune": ["mod447_mark"]},
	{"name": "免 mark_twin（同名异 ID）", "immune": ["mod447_mark_twin"]},
	{"name": "免 solo（满层刷新那一下也拦）", "immune": ["mod447_solo"]},
	{"name": "免 fire（已有冰印）", "immune": ["mod447_fire"]},
	{"name": "免 ice（火来时没有冰印）", "immune": ["mod447_ice"]},
	{"name": "免 hook（on_apply 不跑）", "immune": ["mod447_hook"]},
	{"name": "免 tag（hook 照上，关联效果被拦）", "immune": ["mod447_tag"]},
	{"name": "全免", "immune": ["mod447_mark", "mod447_mark_twin", "mod447_solo", "mod447_ice", "mod447_fire", "mod447_hook", "mod447_tag"]},
	{"name": "无名单 + 火之躯（元素之躯，不算名单免疫）", "immune": [], "body": "fire"},
]


# ---------------------------------------------------------------- 构造

static var _buffs: Dictionary = {}


static func buff(id: StringName) -> BuffDef:
	if _buffs.has(id):
		return _buffs[id]
	var b := BuffDef.new()
	b.id = id
	b.display_name = "标记" if id == MARK or id == TWIN else String(id)
	b.is_debuff = true
	match id:
		SOLO:
			b.stackable = false
			b.duration_sec = 5.0
		ICE:
			b.element = &"ice"
		FIRE:
			b.element = &"fire"
		HOOK:
			var on := ApplyStatus.new()
			on.target = CombatEffect.Target.OPPONENT
			on.stacks = 1
			on.buff = buff(TAG)
			b.on_apply = [on] as Array[CombatEffect]
	_buffs[id] = b
	return b


static func give_fx(id: StringName, target: CombatEffect.Target, n: int) -> ApplyStatus:
	var e := ApplyStatus.new()
	e.buff = buff(id)
	e.target = target
	e.stacks = n
	return e


static func _holder(id: String, effects: Array) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	def.tags = [&"weapon"] as Array[StringName]
	var prof := CombatProfile.new()
	prof.base_stats = {"crit_chance": 0.0}
	var r := AbilityRule.new()
	r.trigger = OnBattleStart.new()
	r.cadence = Always.new()
	var fx: Array[CombatEffect] = []
	for e in effects:
		fx.append(e)
	r.effects = fx
	prof.rules = [r] as Array[AbilityRule]
	def.combat = prof
	return def


## 主人（0 号）开战一条规则依次：mark ×2 打双侧；twin ×1；solo ×1 两次；ice ×3；fire ×2；hook ×1（后五项打对手）
static func player_item() -> ItemDef:
	var O := CombatEffect.Target.OPPONENT
	return _holder("mod447_applier", [give_fx(MARK, CombatEffect.Target.BOTH, 2), give_fx(TWIN, O, 1), give_fx(SOLO, O, 1), give_fx(SOLO, O, 1),
		give_fx(ICE, O, 3), give_fx(FIRE, O, 2), give_fx(HOOK, O, 1)])


## 对手（1 号）自己的道具开战给自己上 mark ×1（同 ID 不同来源）
static func foe_item() -> ItemDef:
	return _holder("mod447_self", [give_fx(MARK, CombatEffect.Target.SELF, 1)])


static func _typed(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in list:
		out.append(StringName(String(x)))
	return out


static func _compile(item: ItemDef, immune: Array, body: String = "") -> CombatantSpec:
	var board := GridInventory.new(Vector2i(1, 1), 0, false)
	board.place(ItemInstance.create(item), Vector2i.ZERO, 0)
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": 200.0, "max_stamina": 20.0, "regen_stamina": 0.0, "max_armor": 50.0}
	inp.baseline = b
	inp.immune_buffs = _typed(immune)
	inp.element_body = StringName(body)
	return BattleCompiler.compile(board, inp)


# ---------------------------------------------------------------- 名单链路

## 敌人定义 → EnemyKit.spec_of → 编译 → 编码往返（含 JSON）→ 实战单位；中途改输入与定义，核拷贝
static func chain(immune: Array) -> Dictionary:
	var def := EnemyDef.new()
	def.id = &"mod447_enemy"
	def.base_stats = {"max_hp": 100.0}
	def.immune_buffs = _typed(immune)
	var db := EnemyDatabase.new()
	db.register_enemy(def)
	var spec := EnemyKit.spec_of({"enemy": "mod447_enemy", "board": [1, 1]}, db, null, ItemDatabase.new())
	if spec == null:
		return {"ok": false, "why": "no_spec"}
	var rules: Array[AbilityRule] = []
	var coded := BattleInputCodec.encode(spec, rules, {})
	var back := BattleInputCodec.decode(JSON.parse_string(JSON.stringify(coded)), rules)
	var rt := CombatantRuntime.from_spec(back, 1)
	var want := _typed(immune)
	var out := {"def": Array(def.immune_buffs).duplicate(), "spec": Array(spec.immune_buffs).duplicate(), "coded": coded.get("immune_buffs", []), "decoded": Array(back.immune_buffs).duplicate(),
		"runtime": Array(rt.immune_buffs).duplicate()}
	# 改定义的名单：已编出的单位不跟着变（编译时拷贝）
	def.immune_buffs.append(&"mod447_late")
	out["spec_after_def_edit"] = Array(spec.immune_buffs)
	out["ok"] = spec.immune_buffs == want and back.immune_buffs == want and rt.immune_buffs == want and out["spec_after_def_edit"] == Array(want)
	var hits := {}
	for id in IDS:
		hits[String(id)] = rt.is_immune(id)
	out["is_immune"] = hits
	return out


# ---------------------------------------------------------------- 实战

static func fight(immune: Array, body: String = "") -> Dictionary:
	var me := _compile(player_item(), [])
	var foe := _compile(foe_item(), immune, body)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.trace = BattleTrace.new()
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx, FIGHT_SEC)
	var trace: Array = []     # 1 号身上的 buff 追踪：[id, delta, 余层, 原因]
	var reactions: Array = []
	var applied: Array = []     # status_applied [id, delta, 施加方]：只给规则听、不进可见日志，按原追踪读
	for en: Dictionary in ctx.trace.entries:
		var d: Dictionary = en["data"]
		if int(en["side"]) != 1:
			continue
		if String(en["kind"]) == BattleTrace.BUFF and IDS.has(StringName(String(d.get("buff", "")))):
			trace.append([String(d["buff"]), int(d["delta"]), int(d["stacks"]), String(d["reason"])])
		elif String(en["kind"]) == BattleTrace.EVENT and String(d.get("name", "")) == "reaction":
			var p: Dictionary = d["payload"]
			reactions.append([String(p["present"]), String(p["incoming"]), int(p["stacks"])])
		elif String(en["kind"]) == BattleTrace.EVENT and String(d.get("name", "")) == String(BattleEvent.STATUS_APPLIED):
			var q: Dictionary = d["payload"]
			if IDS.has(StringName(String(q.get("buff", "")))):
				applied.append([String(q["buff"]), int(q.get("delta", 0)), int(q.get("source_side", -1))])
	var stacked: Array = []     # 可见事件：status_stacked [id, delta, reason]
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.side != 1:
			continue
		var id := String(ev.payload.get("buff", ""))
		if not IDS.has(StringName(id)):
			continue
		if ev.name == BattleEvent.STATUS_STACKED:
			stacked.append([id, int(ev.payload.get("delta", 0)), String(ev.payload.get("reason", ""))])
	var final := {}
	var own := {}
	for id in IDS:
		final[String(id)] = ctx.sides[1].stacks_of(id)
		own[String(id)] = ctx.sides[0].stacks_of(id)
	var hit := {}
	for id in IDS:
		hit[String(id)] = ctx.sides[1].is_immune(id)
	return {"final": final, "own": own, "trace": trace, "reactions": reactions, "stacked": stacked, "applied": applied, "is_immune": hit,
		"aura_fire": ctx.sides[1].has_element_aura(&"fire")}


# ---------------------------------------------------------------- 独立推算（无元素之躯）

## 每次施加到 1 号身上：名单有它 → 只留一笔 immune 追踪，层数 0、无事件、无反应、无 on_apply；
## 否则：mark 来自主人 2 层 + 自己 1 层（两条 applied，施加方 0 / 1）；twin 1；solo 第一次 +1、第二次只刷新（stacked delta 0 refresh，无 applied）；
## ice 3；fire 2 —— 身上有冰印则反应 min(3, 2) = 2 层，冰余 1、火不上、无 fire 事件；hook 1 → on_apply 给 1 号 tag 1（tag 在名单 → 拦）。
## 主人自己（0 号）不在任何名单里：mark 2 层
static func expect(immune: Array) -> Dictionary:
	var L := _typed(immune)
	var final := {}
	var blocked := {}
	for id in IDS:
		final[String(id)] = 0
		blocked[String(id)] = 0
	var applied: Array = []
	var stacked: Array = []
	var reactions: Array = []
	var add := func(id: StringName, n: int, src: int) -> void:
		final[String(id)] = int(final[String(id)]) + n
		applied.append([String(id), n, src])
		stacked.append([String(id), n, ""])
	# mark：主人那一下与对手自己那一下各一次
	for pair in [[2, 0], [1, 1]]:
		if L.has(MARK):
			blocked["mod447_mark"] = int(blocked["mod447_mark"]) + 1
		else:
			add.call(MARK, int(pair[0]), int(pair[1]))
	if L.has(TWIN):
		blocked["mod447_mark_twin"] = 1
	else:
		add.call(TWIN, 1, 0)
	if L.has(SOLO):
		blocked["mod447_solo"] = 2
	else:
		add.call(SOLO, 1, 0)
		stacked.append(["mod447_solo", 0, "refresh"])
	if L.has(ICE):
		blocked["mod447_ice"] = 1
	else:
		add.call(ICE, 3, 0)
	if L.has(FIRE):
		blocked["mod447_fire"] = 1
	elif int(final["mod447_ice"]) > 0:
		var n := mini(int(final["mod447_ice"]), 2)
		reactions.append(["ice", "fire", n])
		final["mod447_ice"] = int(final["mod447_ice"]) - n
		if 2 - n > 0:
			add.call(FIRE, 2 - n, 0)
	else:
		add.call(FIRE, 2, 0)
	if L.has(HOOK):
		blocked["mod447_hook"] = 1
	else:
		# 原 give：先发 hook 的 stacked / applied，再跑 on_apply（tag）
		add.call(HOOK, 1, 0)
		if L.has(TAG):
			blocked["mod447_tag"] = 1
		else:
			add.call(TAG, 1, 0)
	return {"final": final, "blocked": blocked, "applied": applied, "stacked": stacked, "reactions": reactions, "own_mark": 2}


static func _sorted(a: Array) -> Array:
	var b := a.duplicate(true)
	b.sort_custom(func(x, y) -> bool: return str(x) < str(y))
	return b


## 从原追踪里数「拦下」的次数（reason immune），不靠有没有图标
static func blocked_of(got: Dictionary) -> Dictionary:
	var out := {}
	for id in IDS:
		out[String(id)] = 0
	for t: Array in got["trace"]:
		if String(t[3]) == "immune":
			out[String(t[0])] = int(out[String(t[0])]) + 1
	return out


static func run_one(entry: Dictionary) -> Dictionary:
	var immune: Array = entry["immune"]
	var body := String(entry.get("body", ""))
	var got := fight(immune, body)
	var ch := chain(immune)
	var r := {"name": entry["name"], "immune": immune, "body": body, "got": got, "chain": ch, "blocked": blocked_of(got)}
	if body != "":
		r["want"] = {}
		r["ok"] = bool(ch["ok"])
		return r
	var want := expect(immune)
	var stacked_got: Array = []
	for s: Array in got["stacked"]:
		stacked_got.append([s[0], s[1], s[2] if String(s[2]) == "refresh" else ""])
	r["want"] = want
	r["checks"] = {
		"final": got["final"] == want["final"],
		"blocked": r["blocked"] == want["blocked"],
		"applied": _sorted(got["applied"]) == _sorted(want["applied"]),
		"stacked": _sorted(stacked_got) == _sorted(want["stacked"]),
		"reactions": got["reactions"] == want["reactions"],
		"own": int(got["own"]["mod447_mark"]) == 2,
		"is_immune": _immune_ok(got["is_immune"], immune),
		"chain": bool(ch["ok"]),
	}
	var ok := true
	for k in r["checks"]:
		ok = ok and bool(r["checks"][k])
	r["ok"] = ok
	return r


static func _immune_ok(hit: Dictionary, immune: Array) -> bool:
	for id in IDS:
		if bool(hit[String(id)]) != immune.has(String(id)):
			return false
	return true


static func run_all() -> Dictionary:
	var rows: Array = []
	for e: Dictionary in LISTS:
		rows.append(run_one(e))
	return {"rows": rows, "twin_same_name": buff(MARK).display_name == buff(TWIN).display_name and MARK != TWIN}


## 开关关 / 非布尔：只停明细
static func look(cfg: Mod447Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
