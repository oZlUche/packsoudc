## MOD-19 A1：返程新判定、07S4 预备加时、07S2 失手再试分开停用。走路、判定、命中、批次全是原演练
## （[P07ScavengerReturnPractice] 的 look / step_to / walk_to / again），本层只在调用前后按开关收放：
##
## 发现关：照常走路（到访、首访、战斗、07P4 回访记录都照常），过任何点都不掷骰、不额外扣时、不造批次；判定行写 off。
##   原演练进点即判、没有开关入口（阻断调用点见 [constant BLOCKED]）：本层在这一步把本章成功次数临时记满，让原规则自己
##   判「不判」，走完原值放回，再把那一行原因改写为 off。已完成的判定不动，重开也不补抽。
## 预备关：不收额外一步；带着旧意图（已备好的口袋）也先收起。基础 35% 与每章三次上限照旧。
## 再试关：失手后不留等待（当场放弃 = 原「不找了」），走路不被困；旧档里正等着再试的，走之前先放弃。
## 发现关时：已生成的待选可以按原批保留一次（keep），不能新开交换 / 拆件。
class_name Mod19Return
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")

const OFF := "off"
const X_DISABLED := "disabled"

## 原演练里没有开关入口、只能在外面收放的点（交一线：最小接口 = 演练上一个 judge_gate 可调用对象）
const BLOCKED := [
	{"at": "P07ScavengerReturnPractice._move → _judge (core/run/faith/p07_scavenger_return_practice.gd)", "need": "judge_gate(id) -> bool: false = pass without rolling"},
]


## 进点会怎样：原 look；发现关时原本要判的写 off
static func look(p: P07ScavengerReturnPractice, id: int, cfg: Mod19Config) -> Dictionary:
	var out := p.look(id)
	if String(out["why"]) == P07ScavengerReturnPractice.X_OK and String(out["judge"]) == R.J_OK and not cfg.ok(p, Mod19Keys.JUDGE):
		out["judge"] = OFF
	return out


## 走之前：再试关着还在等再试 = 先放弃（原「不找了」）；预备关着口袋还备着 = 收起
static func _before(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	var done := {}
	if String(p.pending().get("kind", "")) == "again" and not cfg.ok(p, Mod19Keys.AGAIN):
		p.pass_again()
		done["again"] = "passed"
	if bool(p.record["pocket"]) and not cfg.ok(p, Mod19Keys.POCKET):
		p.arm_pocket(false)
		done["pocket"] = "disarmed"
	return done


## 走之后：再试关着又落下等待（失手）= 当场放弃
static func _after(p: P07ScavengerReturnPractice, cfg: Mod19Config, out: Dictionary) -> void:
	if String(p.pending().get("kind", "")) == "again" and not cfg.ok(p, Mod19Keys.AGAIN):
		p.pass_again()
		out["again"] = "passed"
		out["pending"] = not p.pending().is_empty()


## 一步。[param opts] pocket = 这一判用 07S4（预备关着 = 不用、不收时间，pocket_why 写原因）
static func step_to(p: P07ScavengerReturnPractice, id: int, cfg: Mod19Config, opts: Dictionary = {}) -> Dictionary:
	var pre := _before(p, cfg)
	var o := opts.duplicate()
	var pocket_why := ""
	if bool(o.get("pocket", false)) and not cfg.ok(p, Mod19Keys.POCKET):
		o.erase("pocket")
		pocket_why = String(cfg.allowed(p, Mod19Keys.POCKET)["reason"])
	var out: Dictionary
	var gate := String(p.look(id).get("judge", "")) == R.J_OK and not cfg.ok(p, Mod19Keys.JUDGE)
	if gate:
		out = _step_unjudged(p, id, o)
	else:
		out = p.step_to(id, o)
	_after(p, cfg, out)
	for k in pre:
		out["before_" + String(k)] = pre[k]
	if pocket_why != "":
		out["pocket_why"] = pocket_why
	return out


## 发现关时要判的那一步：本章成功次数临时记满，原规则自己不判；走完放回原值，那一行原因改写 off
static func _step_unjudged(p: P07ScavengerReturnPractice, id: int, opts: Dictionary) -> Dictionary:
	var hits: Dictionary = p.record["hits"]
	var c := str(p.chapter())
	var had := hits.has(c)
	var keep: Variant = hits.get(c, 0)
	var o := opts.duplicate()
	if bool(o.get("pocket", false)):
		var pw := p.arm_pocket(true)     # 不判就不付：口袋按原规则先备着，留给下一判
		o.erase("pocket")
		if pw != P07ScavengerReturnPractice.X_OK:
			return {"why": pw, "id": id, "time": 0, "judge": "", "landed": 0, "pending": false, "held": false}
	hits[c] = R.MAX_HITS
	var out := p.step_to(id, o)
	if had:
		hits[c] = keep
	else:
		hits.erase(c)
	if String(out.get("judge", "")) == R.J_FULL:
		out["judge"] = OFF
		var lines: Array = p.record["log"]
		for i in range(lines.size() - 1, -1, -1):
			var line: Dictionary = lines[i]
			if String(line.get("act", "")) == "pass" and int(line.get("id", -1)) == id:
				line["why"] = OFF
				break
	return out


## 连走（与原 walk_to / walk_on 同一个停法：落了东西、等待、遭遇就停；余下路线留着），每一步过开关
static func walk_to(p: P07ScavengerReturnPractice, to: int, cfg: Mod19Config, stop: bool = true) -> Dictionary:
	_before(p, cfg)
	var why := p.busy_why()
	if why != P07ScavengerReturnPractice.X_OK:
		return {"why": why}
	var route := p.walk_path(to)
	if route.is_empty():
		return {"why": P07ScavengerReturnPractice.X_NO_ROAD}
	p.record["walk"] = {"route": route.duplicate(), "stop": stop, "to": to}
	p._log({"act": "walk", "to": to, "route": route.duplicate(), "stop": stop})
	return walk_on(p, cfg)


static func walk_on(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	var w: Dictionary = p.record["walk"]
	var route: Array = w["route"]
	if route.is_empty():
		return {"why": P07ScavengerReturnPractice.X_NO_WALK}
	var steps: Array = []
	while not route.is_empty():
		var r := step_to(p, int(route.pop_front()), cfg)
		steps.append(r)
		if String(r["why"]) != P07ScavengerReturnPractice.X_OK:
			route.clear()
			break
		if bool(r["pending"]) or bool(r["held"]) or (bool(w["stop"]) and int(r["landed"]) > 0):
			break
	return {"why": P07ScavengerReturnPractice.X_OK, "steps": steps, "left": route.duplicate(), "at": p.here()}


## 07S2 再找一遍：关着拒绝（可以放弃）
static func again(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	if not cfg.ok(p, Mod19Keys.AGAIN):
		return {"why": X_DISABLED, "reason": String(cfg.allowed(p, Mod19Keys.AGAIN)["reason"])}
	return p.again()


static func pass_again(p: P07ScavengerReturnPractice) -> Dictionary:
	return p.pass_again()


## 07S4 先备好口袋：关着拒绝
static func arm_pocket(p: P07ScavengerReturnPractice, on: bool, cfg: Mod19Config) -> String:
	if on and not cfg.ok(p, Mod19Keys.POCKET):
		return X_DISABLED
	return p.arm_pocket(on)


## 遭遇结束：原样；再试关着、遭遇后轮到再试 = 当场放弃
static func end_encounter(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	var out := p.end_encounter()
	_after(p, cfg, out)
	return out


## 待选：保留原批一次照常；发现关着不新开交换 / 拆件
static func keep_batch(p: P07ScavengerReturnPractice) -> Dictionary:
	return p.keep_batch()


static func swap_batch(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	if not cfg.ok(p, Mod19Keys.JUDGE):
		return {"why": X_DISABLED}
	return p.swap_batch()


static func split_item(p: P07ScavengerReturnPractice, uid: int, cfg: Mod19Config) -> Dictionary:
	if not cfg.ok(p, Mod19Keys.JUDGE):
		return {"why": X_DISABLED}
	return p.split_item(uid)
