## MOD-20 A2：03P1 负重开场盾、03P4 大件格挡分别停用。盾与格挡全是原规则（[method P07BrutusLoadFight.plan_of] /
## [method P07BrutusLoadFight.play] 与 [P07BrutusLoadEffect]）；本层只把关着那项的牌从这一场的持牌里拿掉 —— 关闭只去这一来源，
## 别的牌（03S4、03P3）与另一项照旧。一场开打时锁定（[method lock]），锁定后切开关这一场按原快照，下一场重读。
class_name Mod20Guard
extends RefCounted


## 演练里此刻的开场盾（A1 地图上那一行）：关着 = 0
static func shield(p: P07BrutusLoadPractice, cfg: Mod20Config) -> int:
	return p.shield_now() if cfg.ok(p, Mod20Keys.SHIELD) else 0


## 这一场的计划（原 plan_of，持牌去掉关着的）
static func plan(carried: Array, held: Array, cfg: Mod20Config, picks: Dictionary = {}, cap: int = -1) -> Dictionary:
	var out := P07BrutusLoadFight.plan_of(carried, cfg.filter(held), picks, cap)
	out["off"] = cfg.off_cards().filter(func(c: String) -> bool: return held.has(c))
	return out


## 开打锁定：之后切开关不改这一份
static func lock(carried: Array, held: Array, cfg: Mod20Config, picks: Dictionary = {}, cap: int = -1) -> Dictionary:
	var out := plan(carried, held, cfg, picks, cap).duplicate(true)
	out["locked"] = true
	return out


## 真打一场原场景（持牌去掉关着的）
static func play(scene: String, cfg: Mod20Config, tune: Dictionary = {}, seed_value: int = P07BrutusLoadFight.SEED) -> Dictionary:
	var row := P07BrutusLoadFight.row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var t := tune.duplicate()
	t["held"] = cfg.filter(row.get("held", []))
	return P07BrutusLoadFight.play(scene, t, seed_value)


## 03P1 在这个重量、容量下给的开场盾（原 shield_of；没持或关着 = 0）
static func shield_at(weight: int, cap: int, held: Array, cfg: Mod20Config) -> int:
	return P07BrutusLoad.shield_of(weight, cap) if cfg.filter(held).has("03P1") else 0
