## MOD-19 A2：07P3 携带减重、07P4 返程盾各自停用。持牌与回访事实照原演练记（关闭只去这一来源，不删点、不改牌）；
## 已落地、待安置的物品仍按原编号拿放（[method pick] / [method put] 不看开关）。
class_name Mod19Carry
extends RefCounted


## 减重表（uid → 减几）：关着 / 没牌 = 空
static func cuts(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> Dictionary:
	return p.cuts() if cfg.ok(p, Mod19Keys.LIGHT) else {}


## 赶路负重：开着 = 原 move_weight；关着 = 包里原重量之和
static func move_weight(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> int:
	if cfg.ok(p, Mod19Keys.LIGHT):
		return p.move_weight()
	var w := 0
	for inst in p.bag.items():
		w += ItemWeight.of((inst as ItemInstance).def)
	return w


## 下一场的开场盾：开着 = 原 shield_now；关着 = 0（本章回访点数照记，重开按当时点数）
static func shield(p: P07ScavengerReturnPractice, cfg: Mod19Config) -> int:
	return p.shield_now() if cfg.ok(p, Mod19Keys.SHIELD) else 0


static func points(p: P07ScavengerReturnPractice) -> int:
	return ((p.record["p4"] as Dictionary).get(str(p.chapter()), []) as Array).size()


static func pick(p: P07ScavengerReturnPractice, uid: int) -> String:
	return p.pick(uid)


static func put(p: P07ScavengerReturnPractice, uid: int) -> String:
	return p.put(uid)
