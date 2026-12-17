## MOD-23：马库斯阵型八个 ID 分开停用。布局、计划、战斗全是原规则（[method P07MarcusFormationPractice.play] /
## [method P07MarcusFormationPractice.plan_of] / [method P07MarcusFormationEffect.rule_for]）。
##
## 关着的牌：这一场交给原服务的持牌里拿掉它（原规则按「没持」算：不出计划、不挂效果、不记它的行）；持牌事实、槽位、
## 选好的件（s1..s4）都不动，回执另记全部持牌 held_all 与关掉的 off {牌: 原因}。军功牌铜 / 银成长、马库斯固有减耗照旧。
## 开场快照：[method lock] 在开打前冻结一次（off 表），这一场只读快照；之后改配置下一场才生效。
## 原演练的 play 读场景行里的持牌，没有开关入口（阻断调用点 [constant BLOCKED]）。
class_name Mod23Fight
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")

const BLOCKED := [
	{"at": "P07MarcusFormationPractice.play / me / plan_of read the scene row's held (core/run/faith/p07_marcus_formation_practice.gd)", "need": "held filter: play(scene, fight, tune) takes tune.off_cards, plan_of keeps the reason as off"},
]


## 开场快照：{version, off [牌], reasons {牌: 原因}}
static func lock(cfg: Mod23Config) -> Dictionary:
	var reasons := {}
	for key in Mod23Keys.ORDER:
		if not cfg.on(key):
			reasons[Mod23Keys.card_of(key)] = String(cfg.reasons.get(key, "disabled"))
	return {"version": Mod23Keys.VERSION, "off": cfg.off_cards(), "reasons": reasons}


## 这一场原本持的牌（场景行，tune 覆盖）
static func held_of(scene: String, tune: Dictionary = {}) -> Array:
	var row := P.row_of(scene)
	return (tune.get("held", row.get("held", [])) as Array).duplicate()


## 关着的牌拿掉后的持牌
static func held_on(held: Array, snap: Dictionary) -> Array:
	var off: Array = snap.get("off", [])
	return held.filter(func(c: Variant) -> bool: return not off.has(String(c)))


## 一场：原 play，持牌按快照拿掉关着的牌。回执另加 held_all、off {牌: 原因（只列持着的）}、snapshot
static func play(scene: String, fight: int, tune: Dictionary, snap: Dictionary, seed_value: int = P.SEED) -> Dictionary:
	var all := held_of(scene, tune)
	var t := tune.duplicate(true)
	t["held"] = held_on(all, snap)
	var out := P.play(scene, fight, t, seed_value)
	var off := {}
	for c in all:
		if (snap.get("off", []) as Array).has(String(c)):
			off[String(c)] = String((snap.get("reasons", {}) as Dictionary).get(String(c), "disabled"))
	out["held_all"] = all
	out["off"] = off
	out["snapshot"] = snap.duplicate(true)
	return out


## 只看计划（不打）：原 plan_of，持牌按快照拿掉关着的牌；回执另加 held_all / off
static func plan(scene: String, fight: int, tune: Dictionary, snap: Dictionary) -> Dictionary:
	var row := P.row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var all := held_of(scene, tune)
	var picks := {}
	for k in ["s1", "s2", "s3", "s3_sec", "s4"]:
		if row.has(k) and not P._unset(row[k]):
			picks[k] = row[k]
	var mine := P.me(String(row.get("layout", "line")), int(row.get("fight", fight)), held_on(all, snap), picks, row.get("moves", {}),
		{})
	var p: Dictionary = mine["plan"]
	p["held_all"] = all
	p["off"] = snap.get("off", []).filter(func(c: Variant) -> bool: return all.has(String(c)))
	return p


## 各 ID 的三种情形在本配置下：原 THREE 的「用」那一行打一场，与「不持」逐事件比对。
## {card, enabled, used_differs (用了与不持不同), same_as_none}
static func three_way(card: String, snap: Dictionary) -> Dictionary:
	var rows: Array = P.THREE.get(card, [])
	if rows.size() != 2:
		return {}
	var used_row: Dictionary = rows[1]
	var used := play("a1_line", 1, used_row, snap)
	var none := P.play("a1_line", 1, {"layout": used_row["layout"], "held": []})
	var differs := String(used["sig"]) != String(none["sig"])
	return {"card": card, "enabled": not (snap.get("off", []) as Array).has(card), "used_differs": differs, "same_as_none": not differs}


## 八个 ID 在本配置下：{expected (开着的), tested (用了确有差), diff}
static func eight(snap: Dictionary) -> Dictionary:
	var expected: Array[String] = []
	var tested: Array[String] = []
	for c in P07MarcusFormation.CARDS:
		if not (snap.get("off", []) as Array).has(c):
			expected.append(c)
		var r := three_way(c, snap)
		if not r.is_empty() and bool(r["used_differs"]):
			tested.append(c)
	var diff: Array[String] = []
	for c in expected:
		if not tested.has(c):
			diff.append(c)
	for c in tested:
		if not expected.has(c):
			diff.append(c)
	return {"expected": expected, "tested": tested, "diff": diff}
