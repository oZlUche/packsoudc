## MOD-452：包内给出者的外送倍率。
## 原 BattleCompiler.compile 第 5 步 _apply_adjacency：增益格上每个点亮的接收者各得一份 scaled_mod(mod, give_mult_of(给出者))，
## 增益规则按原样经 _attach 挂一份；装载归属（load_assignments）上每颗晶石给它的法杖一份 scaled_mod(mod, give_mult_of(晶石))，
## 供给规则同样原样挂；受益格（receive_mods）按点亮件数乘份数，不看任何包。
## give_mult_of = 给出者整件所在、而且对口（bag_target_tags）的那个包的 bag_give_mult；跨包、不对口、不在包里 = 1。
## 这里用测试配置的通用给出者 / 晶石 / 接收者 / 包，经原 compile 编译、经原 run_context 打一下，
## 按接收者 UID 读加算与乘算合计、附加规则、首次命中原值，和按给出者 UID 的整件归属与标签独立推算的结果对照。
## 包的自身回复倍率与加次（MOD-445）一律写 1 / 0，不在这里。只读，不改宿主。
class_name Mod452Outbound
extends RefCounted

const ONE := StatMath.ONE
## 给出的修饰：正负加算、正负乘算
const MODS := [["damage", StatModifier.Mode.ADD, 3.0], ["damage", StatModifier.Mode.MULT, 20.0],
	["damage", StatModifier.Mode.MULT, -5.0], ["max_hp", StatModifier.Mode.ADD, -2.0]]
## 受益格反例：邻居点亮几件给几份
const RECV_MODS := [["damage", StatModifier.Mode.ADD, 2.0], ["damage", StatModifier.Mode.MULT, 10.0]]
const STATS := ["damage", "max_hp"]
const BASE := {"damage": 10.0, "max_hp": 10.0, "crit_chance": 0.0}
const RULE_GAIN := 4.0     # 附加规则里的固定获得量（原样挂，不乘倍率）
const OWN_MAX := 5000
const FIGHT_SEC := 1.5
const GEAR := "mod452_gear"


# ---------------------------------------------------------------- 构造

static func _mods(spec: Array) -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	for m: Array in spec:
		out.append(StatModifier.make(StringName(String(m[0])), m[1], float(m[2])))
	return out


static func _tags(a: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in a:
		out.append(StringName(String(x)))
	return out


static func _cells(a: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in a:
		out.append(c)
	return out


## 附加规则：冷却很长，这一场不出手，只数挂了几份、量有没有被放大
static func extra_rule() -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 999.0
	cd.use_haste = false
	r.cadence = cd
	var cr := ChangeResource.new()
	cr.target = CombatEffect.Target.SELF
	cr.resource_key = BattleStats.RES_STAMINA
	cr.amount = RULE_GAIN
	r.effects = [cr] as Array[CombatEffect]
	return r


static func _shape(wide: bool) -> ItemShape:
	var s := ItemShape.new()
	if wide:
		s.cells = _cells([Vector2i(0, 0), Vector2i(1, 0)])
	return s


## 增益格给出者：1×1 给左右两格；wide = 横两格，只给右边隔一格（用来跨包）
static func giver(wide: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"mod452_giver_wide" if wide else &"mod452_giver"
	def.shape = _shape(wide)
	def.tags = _tags([GEAR])
	var adj := AdjacencyProfile.new()
	adj.grant_cells = _cells([Vector2i(2, 0)] if wide else [Vector2i(1, 0), Vector2i(-1, 0)])
	adj.grant_mods = _mods(MODS)
	adj.grant_rules = [extra_rule()] as Array[AbilityRule]
	def.adjacency = adj
	return def


## 供给晶石
static func crystal(wide: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = &"mod452_crystal_wide" if wide else &"mod452_crystal"
	def.shape = _shape(wide)
	def.tags = _tags(["crystal", GEAR])
	var adj := AdjacencyProfile.new()
	adj.feed_mods = _mods(MODS)
	adj.feed_rules = [extra_rule()] as Array[AbilityRule]
	def.adjacency = adj
	return def


## 只占格的邻居（受益格反例的提供者）
static func provider() -> ItemDef:
	var def := ItemDef.new()
	def.id = &"mod452_provider"
	def.shape = _shape(false)
	def.tags = _tags([GEAR])
	return def


static func _damage_rule() -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = 1.0
	cd.use_haste = false
	r.cadence = cd
	r.effects = [DealDamage.new()] as Array[CombatEffect]
	return r


## 接收者：plain = 普通武器；staff = 非轮读法杖（左右两格装载）；recv = 左右两格受益
static func weapon(kind: String) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName("mod452_" + kind)
	def.shape = _shape(false)
	def.tags = _tags(["weapon", "staff"] if kind == "staff" else ["weapon"])
	var prof := CombatProfile.new()
	prof.base_stats = BASE.duplicate()
	prof.rules = [_damage_rule()] as Array[AbilityRule]
	def.combat = prof
	if kind == "staff":
		var adj := AdjacencyProfile.new()
		adj.load_cells = _cells([Vector2i(-1, 0), Vector2i(1, 0)])
		def.adjacency = adj
	elif kind == "recv":
		var adj2 := AdjacencyProfile.new()
		adj2.receive_cells = _cells([Vector2i(-1, 0), Vector2i(1, 0)])
		adj2.receive_mods = _mods(RECV_MODS)
		def.adjacency = adj2
	return def


## 通用包：2×2；只写外送倍率，自身回复倍率 1、加次 0（MOD-445 的不在这里）
static func bag(id: String, mult: float, targets: Array = []) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.is_bag = true
	def.shape = ItemShape.new()
	def.shape.cells = _cells([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	def.bag_give_mult = mult
	def.bag_target_tags = _tags(targets)
	return def


static func put(board: GridInventory, def: ItemDef, at: Vector2i) -> int:
	var inst := ItemInstance.create(def)
	if not board.place(inst, at, 0):
		return -1
	return inst.uid


static func compile(board: GridInventory) -> CombatantSpec:
	var inp := CompileInput.new()
	var b := CombatantBaseline.new()
	b.base_stats = {"max_hp": float(OWN_MAX), "max_stamina": 20.0, "regen_stamina": 0.0}
	inp.baseline = b
	return BattleCompiler.compile(board, inp)


# ---------------------------------------------------------------- 布局

## 4×2 棋盘，A 包 (0,0)、B 包 (2,0)。gives = 每件给出者按手写的归属与标签该拿的倍率（独立推算的输入）
static func layout(path: String, name: String) -> Dictionary:
	var board := GridInventory.new(Vector2i(4, 2), 1, true)
	var mk := (func(w: bool) -> ItemDef: return giver(w)) if path == "grant" else (func(w: bool) -> ItemDef: return crystal(w))
	var a := 1.5
	var b := 1.0
	var ta: Array = []
	var wide := false
	var second := false
	var gives: Array = [1.5]
	match name:
		"给出者入包":
			pass
		"只有接收者入包":
			a = 1.0
			b = 1.5
			gives = [1.0]
		"跨包":
			b = 1.5
			wide = true
			gives = [1.0]
		"标签不符":
			ta = ["mod452_other"]
			gives = [1.0]
		"标签相符":
			ta = [GEAR]
		"两份同定义不同 UID":
			b = 2.0
			second = true
			gives = [1.5, 2.0]
	put(board, bag("mod452_bag_a", a, ta), Vector2i(0, 0))
	put(board, bag("mod452_bag_b", b), Vector2i(2, 0))
	var defs: Array = []
	var uids: Array = []
	var gdef: ItemDef = mk.call(wide)
	defs.append(gdef)
	uids.append(put(board, gdef, Vector2i(1, 0)))
	var rdef := weapon("plain" if path == "grant" else "staff")
	var ruid := put(board, rdef, Vector2i(3, 0) if wide else Vector2i(2, 0))
	if second:
		var g2: ItemDef = mk.call(false)
		defs.append(g2)
		uids.append(put(board, g2, Vector2i(3, 0)))
	return {"path": path, "name": name, "board": board, "recv": ruid, "rdef": rdef, "gdefs": defs, "guids": uids, "gives": gives}


const NAMES := ["给出者入包", "只有接收者入包", "跨包", "标签不符", "标签相符", "两份同定义不同 UID"]


# ---------------------------------------------------------------- 读与推算

static func _item(spec: CombatantSpec, uid: int) -> CompiledItem:
	for it in spec.items:
		if (it as CompiledItem).source_uid == uid:
			return it
	return null


static func read(spec: CombatantSpec, uid: int, origins: Array) -> Dictionary:
	var it := _item(spec, uid)
	var st := {}
	for s: String in STATS:
		var v := it.stats.ensure(StringName(s))
		st[s] = {"base": v.base, "flat": v.flat, "percent": v.percent}
	var att := 0
	var gains: Array = []
	for a: Dictionary in it.attached:
		if origins.has(StringName(a["origin"])):
			att += 1
			gains.append(float((it.rules[int(a["rule_index"])] as AbilityRule).effects[0].get("amount")))
	return {"stats": st, "attached": att, "gains": gains, "damage": it.stats.total_of(&"damage")}


## 独立推算：每件给出者按自己的倍率给一份；加算 = 量 × 倍率，乘算 = 量 × 倍率 ÷ 100，各自取到定点再相加
static func expect(gives: Array, times: int = 1, spec: Array = MODS) -> Dictionary:
	var st := {}
	for s: String in STATS:
		st[s] = {"base": roundi(float(BASE[s]) * ONE), "flat": 0, "percent": 0}
	for m in gives:
		for md: Array in spec:
			var k := String(md[0])
			var amt: float = float(md[2]) * float(m)
			if md[1] == StatModifier.Mode.ADD:
				st[k]["flat"] += roundi(amt * ONE) * times
			else:
				st[k]["percent"] += roundi(amt / 100.0 * ONE) * times
	var d: Dictionary = st["damage"]
	var p := int(d["base"]) * maxi(0, ONE + int(d["percent"]))
	@warning_ignore("integer_division")
	var scaled := (p + ONE / 2) / ONE if p >= 0 else -((-p + ONE / 2) / ONE)
	var gains: Array = []
	for _g in gives:
		gains.append(RULE_GAIN)
	return {"stats": st, "attached": gives.size() if spec == MODS else 0, "gains": gains, "damage": scaled + int(d["flat"])}


## 首次命中：原 run_context 打 FIGHT_SEC 秒，接收者第一包的原值
static func first_hit(board: GridInventory, uid: int) -> int:
	var me := compile(board)
	var foe := compile(GridInventory.new(Vector2i(1, 1), 0, false))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var ctx := BattleContext.create(CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	ctx.trace = BattleTrace.new()
	BattleSim.run_context(ctx, FIGHT_SEC)
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and int(ev.payload.get("uid", 0)) == uid and int(ev.payload.get("source_side", 0)) == 0:
			return int(ev.payload.get("raw", -1))
	return -1


## 原件：给出的修饰与规则量、接收者基础值，编译后仍是写的数
static func def_intact(L: Dictionary) -> bool:
	for g: ItemDef in L["gdefs"]:
		var mods: Array = g.adjacency.grant_mods if L["path"] == "grant" else g.adjacency.feed_mods
		var rules: Array = g.adjacency.grant_rules if L["path"] == "grant" else g.adjacency.feed_rules
		for i in MODS.size():
			if not is_equal_approx((mods[i] as StatModifier).amount, float(MODS[i][2])):
				return false
		if not is_equal_approx(float((rules[0] as AbilityRule).effects[0].get("amount")), RULE_GAIN):
			return false
	return (L["rdef"] as ItemDef).combat.base_stats == BASE


static func one(path: String, name: String) -> Dictionary:
	var L := layout(path, name)
	var board: GridInventory = L["board"]
	var origins: Array = []
	var mults: Array = []
	for i in (L["gdefs"] as Array).size():
		origins.append((L["gdefs"][i] as ItemDef).id)
		mults.append(BattleCompiler.give_mult_of(board, int(L["guids"][i])))
	var spec := compile(board)
	var got := read(spec, int(L["recv"]), origins)
	got["first"] = first_hit(board, int(L["recv"]))
	got["mults"] = mults
	got["loads"] = spec.loads.duplicate()
	var want := expect(L["gives"])
	want["first"] = want["damage"]
	want["mults"] = L["gives"]
	var ok: bool = got["stats"] == want["stats"] and got["attached"] == want["attached"] and got["gains"] == want["gains"] \
		and got["damage"] == want["damage"] and got["first"] == want["first"] and got["mults"] == want["mults"]
	var intact := def_intact(L)
	return {"path": path, "name": name, "got": got, "want": want, "intact": intact, "ok": ok and intact}


static func cases() -> Array:
	var out: Array = []
	for p: String in ["grant", "feed"]:
		for n: String in NAMES:
			out.append(one(p, n))
	return out


## 受益格反例：提供者放在外送 2 倍的包里，受益者照点亮件数拿原量，不乘倍率
static func receive_case(n: int) -> Dictionary:
	var board := GridInventory.new(Vector2i(4, 2), 1, true)
	put(board, bag("mod452_bag_a", 2.0), Vector2i(0, 0))
	put(board, bag("mod452_bag_b", 2.0), Vector2i(2, 0))
	var pu := [put(board, provider(), Vector2i(1, 0))]
	var rdef := weapon("recv")
	var ruid := put(board, rdef, Vector2i(2, 0))
	if n > 1:
		pu.append(put(board, provider(), Vector2i(3, 0)))
	var mults: Array = []
	for u: int in pu:
		mults.append(BattleCompiler.give_mult_of(board, u))
	var got := read(compile(board), ruid, [])
	got["first"] = first_hit(board, ruid)
	var want := expect([1.0], n, RECV_MODS)
	want["first"] = want["damage"]
	var scaled := expect([2.0], n, RECV_MODS)     # 若一概套倍率会是这样（反例，不该相等）
	var ok: bool = got["stats"] == want["stats"] and got["damage"] == want["damage"] and got["first"] == want["first"] \
		and got["damage"] != scaled["damage"] and rdef.adjacency.receive_mods[0].amount == float(RECV_MODS[0][2])
	return {"name": "受益格点亮 %d 件（提供者在 2 倍包里）" % n, "n": n, "mults": mults, "got": got, "want": want,
		"if_scaled": scaled["damage"], "ok": ok}


static func run_all() -> Dictionary:
	return {"cases": cases(), "receive": [receive_case(1), receive_case(2)]}


static func look(cfg: Mod452Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
