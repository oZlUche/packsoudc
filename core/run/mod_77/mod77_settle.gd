## MOD-77：03S3 喘息预约与 03P3 硬撑分开，跨场结算。全部数是原规则：资格 [method P07BrutusLoad.breather_why]，
## 损失 [method P07BrutusLoad.loss_of]（喘息与不屈科技减免取高，正损最低 1），层数 [method P07BrutusLoad.layers_after]
## （存活才按实损加层，封顶 5），回复在原战斗 [P07BrutusLoadFight]（首次低于 40% 且活着，回 5 × 层）。
## - 喘息在背包里预设（[method preset]），开战时按种类锁定资格（普通、精英可用，核心不行）；战中不问；
## - 硬撑的层数在战后结算，下一场开战才装上；关着：旧层冻结（不新积、这一场不带层、不回血），重开照旧层；
## - 一场开打即锁（同号再开回锁定），结算一次（重复战果回原结果，不再扣不再加层）；
## - 不屈科技照原样传给 loss_of，不改战败保险。
## 状态 st = {vit, layers, s3 (背包预设), fights {号: {lock, res}}, order}
class_name Mod77Settle
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")

const X_OPEN := "mod77:open"            # 有一场开着没结：不能改预设、不能开新的一场
const X_NO_FIGHT := "mod77:no_fight"    # 这个号没开过
const X_DOWN := "mod77:down"            # 耐力已尽：这一趟不再开战
const W_NOT_SET := "not_set"            # 背包里没预设喘息

const V := 1


static func fresh(vitality: int = F.VITALITY) -> Dictionary:
	return {"v": V, "vit": vitality, "layers": 0, "s3": false, "fights": {}, "order": []}


static func _open_id(st: Dictionary) -> String:
	for id in st["order"]:
		if ((st["fights"] as Dictionary)[id] as Dictionary)["res"] == null:
			return String(id)
	return ""


## 背包预设：下一场起要不要预约喘息（战中不能改）
static func preset(st: Dictionary, s3: bool) -> String:
	if _open_id(st) != "":
		return X_OPEN
	st["s3"] = s3
	return ""


## 开战锁定 [param id]：{id, kind, cost, tech, booked, why (喘息没用上的原因), endure, layers_in, held}。同号回锁定
static func begin(st: Dictionary, cfg: Mod77Config, held: Array, id: String, kind: String, cost: int = -1, tech: int = 0) -> Dictionary:
	var fights: Dictionary = st["fights"]
	if fights.has(id):
		var again: Dictionary = ((fights[id] as Dictionary)["lock"] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var open := _open_id(st)
	if open != "":
		return {"why": X_OPEN, "open": open}
	if int(st["vit"]) <= 0:
		return {"why": X_DOWN}
	var why := ""
	if not bool(st["s3"]):
		why = W_NOT_SET
	elif not cfg.on(Mod77Keys.BREATHER):
		why = String(cfg.reasons.get(Mod77Keys.BREATHER, "disabled"))
	else:
		why = R.breather_why(held, kind)
	var endure := cfg.on(Mod77Keys.ENDURE) and held.has("03P3")
	var lock := {"id": id, "kind": kind, "cost": cost if cost >= 0 else (2 if kind == "elite" else 1), "tech": tech,
		"booked": why == R.W_OK, "why": why, "endure": endure, "layers_in": int(st["layers"]) if endure else 0,
		"held": cfg.filter(held), "replay": false}
	fights[id] = {"lock": lock.duplicate(true), "res": null}
	(st["order"] as Array).append(id)
	return lock


## 用锁定的持牌与层数真打一场原场景（tune 里的 held / layers 由锁定决定）
static func play(st: Dictionary, id: String, scene: String, tune: Dictionary = {}) -> Dictionary:
	var lock: Dictionary = ((st["fights"] as Dictionary)[id] as Dictionary)["lock"]
	var t := tune.duplicate()
	t["held"] = lock["held"]
	t["layers"] = int(lock["layers_in"])
	return F.play(scene, t)


## 结算 [param id]（[param lost] 打输了）：{ok, why, replay, cost, cut, by, lost, vit, layers_in, layers_out}
static func settle(st: Dictionary, id: String, lost: bool) -> Dictionary:
	var fights: Dictionary = st["fights"]
	if not fights.has(id):
		return {"ok": false, "why": X_NO_FIGHT, "replay": false}
	var f: Dictionary = fights[id]
	if f["res"] != null:
		var again: Dictionary = (f["res"] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var lock: Dictionary = f["lock"]
	var bill := R.loss_of(int(lock["cost"]) if lost else 0, bool(lock["booked"]), int(lock["tech"]))
	st["vit"] = int(st["vit"]) - int(bill["lost"])
	var before := int(st["layers"])
	if bool(lock["endure"]):
		st["layers"] = R.layers_after(before, int(bill["lost"]), int(st["vit"]) > 0)
	var res := {"ok": true, "why": "", "replay": false, "cost": int(bill["cost"]), "cut": int(bill["cut"]), "by": String(bill["by"]),
		"lost": int(bill["lost"]), "vit": int(st["vit"]), "layers_in": before, "layers_out": int(st["layers"])}
	f["res"] = res.duplicate(true)
	return res


## 存读（JSON 往返后整数还原）
static func round_trip(st: Dictionary) -> Dictionary:
	var d: Dictionary = JSON.parse_string(JSON.stringify(st))
	var out := {"v": int(d["v"]), "vit": int(d["vit"]), "layers": int(d["layers"]), "s3": bool(d["s3"]), "fights": {},
		"order": (d["order"] as Array).map(func(x: Variant) -> String: return String(x))}
	for id in d["fights"]:
		var f: Dictionary = d["fights"][id]
		var lock: Dictionary = f["lock"]
		for k in ["cost", "tech", "layers_in"]:
			lock[k] = int(lock[k])
		var res: Variant = f["res"]
		if res is Dictionary:
			for k in ["cost", "cut", "lost", "vit", "layers_in", "layers_out"]:
				(res as Dictionary)[k] = int((res as Dictionary)[k])
		(out["fights"] as Dictionary)[String(id)] = {"lock": lock, "res": res}
	return out
