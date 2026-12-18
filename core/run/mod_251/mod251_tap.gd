## MOD-251：普通冷却装备每次尝试的旁听 —— 挂 ctx.trace（原 trace 在就不挂），只收记录，不改战斗。
## 原 fire_scheduled：先 commit（按此刻属性算死下一次 + 受寒拉长并让寒冷减半），再重新入堆，再付费出手（RULE_FIRE）或付不起跳过（RULE_SKIP cost）。
## 每次尝试一行：{side, uid, order, at, kind fired / skipped:原因, due（这次原排定的就绪）, late, ready_at（下次就绪）, gap, period（此刻一轮，不含寒冷）,
## haste, chill_before / chill_after（这一刻这方寒冷层数减半前后）}
class_name Mod251Tap
extends BattleTrace

var ctx: BattleContext
var rows: Array = []
var _due: Dictionary = {}       # "side:uid:order" → 下次就绪（上次 commit 写的）
var _chill: Array = [[-1, 0, 0], [-1, 0, 0]]     # 每方：[时刻, 减半前, 减半后]（本刻首个 weapon_fired 减半）


static func attach(p_ctx: BattleContext) -> Mod251Tap:
	var tap := Mod251Tap.new()
	tap.ctx = p_ctx
	for f in Mod251Clock.first_schedule(p_ctx):
		tap._due["%d:%d:%d" % [int(f["side"]), int(f["uid"]), int(f["order"])]] = int(f["ready_at"])
	p_ctx.trace = tap
	return tap


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if kind == BattleTrace.EVENT:
		var p: Dictionary = data.get("payload", {})
		if String(data.get("name", "")) == String(BattleEvent.STATUS_UNSTACKED) and String(p.get("buff", "")) == "chill" and String(p.get("reason", "")) == "decay" and (side == 0 or side == 1):
			var after := int(p.get("stacks", 0))
			_chill[side] = [t, after - int(p.get("delta", 0)), after]
		return
	if kind != BattleTrace.RULE_FIRE and kind != BattleTrace.RULE_SKIP:
		return
	if side != 0 and side != 1 or data.has("call") or String(data.get("kind", "auto")) != "auto":
		return
	var uid := int(data.get("uid", 0))
	var order := int(data.get("order", -1))
	var who := ctx.sides[side] as CombatantRuntime
	var rt: RuleRuntime = null
	for r in Mod251Clock.rules_of(who):
		if int(r["uid"]) == uid and int(r["order"]) == order:
			rt = r["rt"]
	if rt == null:
		return
	var key := "%d:%d:%d" % [side, uid, order]
	var ready := int(data.get("ready_at", -1))
	var due := int(_due.get(key, -1))
	var period := Mod251Clock.duration_now(who, rt)
	var ch: Array = _chill[side]
	var halved := int(ch[0]) == t
	var row := {"side": side, "uid": uid, "order": order, "at": t,
		"kind": "fired" if kind == BattleTrace.RULE_FIRE else "skipped:%s" % String(data.get("reason", "")),
		"due": due, "late": t - due if due >= 0 else -1, "ready_at": ready, "gap": ready - t if ready >= 0 else -1, "period": period,
		"haste": who.item_stat(uid, BattleStats.HASTE, StatMath.ONE),
		"chill_before": int(ch[1]) if halved else who.stacks_of(&"chill"), "chill_after": int(ch[2]) if halved else who.stacks_of(&"chill"), "halved": halved}
	if halved:
		_chill[side] = [-1, 0, 0]     # 一次减半只归一行
	rows.append(row)
	if ready >= 0:
		_due[key] = ready
