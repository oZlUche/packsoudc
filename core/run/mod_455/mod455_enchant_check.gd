## MOD-455：武器附加火伤的固定下限与伤害途径（只读核对，不改 [FireEnchant] / [DamageResolver]）。
##
## 每次施加（[Mod455ProbeEnchant] 记下的出手件当时伤害属性）独立复算：
##   固定 = 定点(fixed)；比例 = 伤害属性 × percent / 100（四舍五入，属性不为正时为 0）；原量 = 两者取大，不为正就不出伤害
##   途径：强制 1 → 攻击（直接）；强制 0 → 效果（间接）；不强制 → 有出手件即攻击
## 再按这一包在受击方身上的管线逐级复算（火伤轴 → 格挡只减物理所以恒 0 → 庇护只减攻击途径 → 护甲 → 扣血），
## 和内部日志的 damage_pipeline 条目、受击方前后生命对照。不用本次普攻的实扣倒推属性
class_name Mod455EnchantCheck
extends RefCounted

const FIRE_STEP := 3     # 火伤轴每层 +3%（[StatAxes] 表里的 fire_damage）


## 原量复算
static func raw_of(fixed: float, percent: int, dmg: int) -> Dictionary:
	var fixed_fp := roundi(fixed * StatMath.ONE)
	var by_pct := 0
	if dmg > 0:
		var p := dmg * percent
		@warning_ignore("integer_division")
		by_pct = (absi(p) * 2 + 100) / 200 * signi(p)
	var raw := maxi(fixed_fp, by_pct)
	var winner := "fixed" if fixed_fp > by_pct else ("percent" if by_pct > fixed_fp else "tie")
	if raw <= 0:
		winner = "none"
	return {"fixed": fixed_fp, "by_pct": by_pct, "raw": raw, "winner": winner}


## 途径复算（不处理来自 buff 的情形：测试里附魔都挂在道具上）
static func route_want(override: int, uid: int) -> int:
	if override >= 0:
		return DamagePacket.Route.ATTACK if override != 0 else DamagePacket.Route.EFFECT
	return DamagePacket.Route.ATTACK if uid != 0 else DamagePacket.Route.EFFECT


## 一包火伤在受击方身上的复算：[param fire_layers] 攻方火伤轴层数，[param aegis] 受击方庇护，[param armor] 护甲，[param hp] 生命
static func land(raw: int, route: int, fire_layers: int, aegis: int, armor: int, hp: int) -> Dictionary:
	@warning_ignore("integer_division")
	var boost := maxi(0, StatMath.ONE + fire_layers * FIRE_STEP * StatMath.ONE / 100)
	var after_axis := StatMath.mul(raw, boost) if fire_layers != 0 else raw
	var cut := mini(aegis, after_axis) if route == DamagePacket.Route.ATTACK and aegis > 0 else 0
	var final := maxi(0, after_axis - cut)
	var absorbed := mini(armor, final)
	var lost := mini(hp, final - absorbed)
	return {"axis_raw": after_axis, "block": 0, "aegis": cut, "final": final, "absorbed": absorbed, "hp_lost": lost}


## 这次施加打出的火伤条目（日志里从施加前位置到施加后位置、同件、同方、火焰类型）
static func packets(trace: BattleTrace, a: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if trace == null or int(a["mark"]) < 0:
		return out
	for i in range(int(a["mark"]), int(a["end"])):
		var e: Dictionary = trace.entries[i]
		if String(e["kind"]) != BattleTrace.DAMAGE:
			continue
		var d: Dictionary = e["data"]
		if String(d.get("type", "")) == "fire" and int(d.get("uid", 0)) == int(a["uid"]) and int(d.get("source_side", -1)) == int(a["side"]):
			out.append(d)
	return out


## 核一次施加。[param ctx] 用来读攻方火伤轴层数、受击方庇护（都是战前配置，不从这一下的结果倒推）
static func check(probe: Mod455ProbeEnchant, a: Dictionary, ctx: BattleContext) -> Dictionary:
	var r := raw_of(probe.fixed, probe.percent, int(a["item_dmg"]))
	var want_route := route_want(probe.direct_override, int(a["uid"]))
	var got := packets(ctx.trace, a)
	var probs: Array[String] = []
	if int(a["route"]) != want_route:
		probs.append("route_pick")
	var rows: Array[Dictionary] = []
	if int(r["raw"]) <= 0:
		if not got.is_empty():
			probs.append("packet_without_raw")
	else:
		var tg: Array = a["targets"]
		if got.size() != tg.size():
			probs.append("packet_count")
		var attacker: CombatantRuntime = ctx.sides[int(a["side"])]
		for i in mini(got.size(), tg.size()):
			var d: Dictionary = got[i]
			var t: Dictionary = tg[i]
			var victim: CombatantRuntime = ctx.sides[int(t["side"])]
			var w := land(int(r["raw"]), want_route, attacker.axis_total(StatAxes.FIRE_DAMAGE), victim.aegis_value(), int(t["armor_before"]), int(t["hp_before"]))
			var real_lost := int(t["hp_before"]) - int(t["hp_after"])
			var row := {"victim": int(t["side"]), "want": w, "raw_in": int(d["raw_in"]), "axis_raw": int(d["raw"]), "route": int(d["route"]),
				"direct": bool(d["direct"]), "block": int(d["block"]), "aegis": int(d["aegis"]), "final": int(d["final"]),
				"absorbed": int(d["absorbed"]), "hp_lost": int(d["hp_lost"]), "real_lost": real_lost, "problems": []}
			var rp: Array[String] = []
			if row["raw_in"] != int(r["raw"]):
				rp.append("raw")
			if row["route"] != want_route or row["direct"] != (want_route == DamagePacket.Route.ATTACK):
				rp.append("route")
			for k in ["axis_raw", "block", "aegis", "final", "absorbed", "hp_lost"]:
				if int(row[k]) != int(w[k]):
					rp.append(k)
			if real_lost != int(w["hp_lost"]):
				rp.append("real_lost")
			row["problems"] = rp
			probs.append_array(rp)
			rows.append(row)
	return {"t": int(a["t"]), "side": int(a["side"]), "uid": int(a["uid"]), "item_dmg": int(a["item_dmg"]), "unit_dmg": int(a["unit_dmg"]),
		"has_item": bool(a["has_item"]), "fixed": probe.fixed, "percent": probe.percent, "override": probe.direct_override,
		"split": r, "route_want": want_route, "route_got": int(a["route"]), "rows": rows, "problems": probs, "ok": probs.is_empty()}


static func check_all(probe: Mod455ProbeEnchant, ctx: BattleContext) -> Dictionary:
	var out: Array[Dictionary] = []
	var bad := 0
	for a in probe.applies:
		var c := check(probe, a, ctx)
		out.append(c)
		if not bool(c["ok"]):
			bad += 1
	return {"applies": out, "bad": bad}
