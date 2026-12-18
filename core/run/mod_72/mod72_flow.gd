## MOD-72 流程：背包 ↔ 开打。状态是一个字典 {phase (bag / fight), scene, held, bag, preset, fights, snap, tune, plan}。
## 只有在背包（phase = bag）才能改背包和写预设；开打时一次冻结 MOD-23 关闭项（[method Mod23Fight.lock]）与出战目标
## （同一份有效预设 → [method tune]），这一场的计划预览和自动开场都读这份冻结；之后改开关或预设，下一场才生效。
## 关 formation.preset = 原演练：出战目标照场景行的件名（同名新件会被原演练自动当成目标）。
class_name Mod72Flow
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")

const BAG := "bag"
const FIGHT := "fight"

const X_OK := ""
const X_NOT_IN_BAG := "not_in_bag"
const X_NOT_IN_FIGHT := "not_in_fight"
const X_BAD := "bad"

const BLOCKED := [
	{"at": "P07MarcusFormationPractice.play / plan_of take picks as layout item names and rebuild the board each fight (core/run/faith/p07_marcus_formation_practice.gd)",
		"need": "picks by item uid from the run's bag (a same-named new item must not take an old pick); the bag layer passes names only for valid slots"},
]


## [param scene]：敌人与借用数字取这一行；持牌 [param held]；背包 [param bag]（[method Mod72Bag.fresh]）
static func fresh(scene: String, held: Array, bag: Dictionary) -> Dictionary:
	return {"phase": BAG, "scene": scene, "held": held.duplicate(), "bag": bag, "preset": {}, "fights": 0, "snap": {}, "tune": {}, "plan": {}}


## 写预设（只在背包）
static func write(st: Dictionary, picks: Dictionary) -> String:
	if String(st["phase"]) != BAG:
		return X_NOT_IN_BAG
	var r := Mod72Preset.make(st["bag"], picks)
	if String(r["why"]) == X_OK:
		st["preset"] = r["preset"]
	return String(r["why"])


## 改背包（只在背包）：op = move / turn / unequip / equip / swap
static func bag_do(st: Dictionary, op: String, key: String, at := Vector2i.ZERO, rot := 0) -> String:
	if String(st["phase"]) != BAG:
		return X_NOT_IN_BAG
	var b: Dictionary = st["bag"]
	match op:
		"move":
			return Mod72Bag.move(b, key, at, rot)
		"turn":
			return Mod72Bag.turn(b, key, rot)
		"unequip":
			return Mod72Bag.unequip(b, key)
		"equip":
			return Mod72Bag.equip(b, key)
		"swap":
			return Mod72Bag.swap(b, key)
	return X_BAD


## 这一场交给原演练的 tune：布局、场次、持牌、背包位置；开着 = 目标只取有效预设槽（drop 清空：背包自己管卸下）
static func tune(st: Dictionary, cfg: Mod72Config) -> Dictionary:
	var b: Dictionary = st["bag"]
	var t := {"layout": String(b["layout"]), "fight": int(b["fight"]), "held": (st["held"] as Array).duplicate(), "moves": Mod72Bag.practice_moves(b), "drop": []}
	if cfg.on(Mod72Keys.PRESET):
		t.merge(Mod72Preset.picks_of(b, st["preset"]), true)
	return t


## 背包里的只读预览：{check, tune, plan}（plan = 按当前开关的原 plan_of）
static func look(st: Dictionary, cfg: Mod72Config) -> Dictionary:
	var t := tune(st, cfg)
	return {"check": Mod72Preset.check(st["bag"], st["preset"]), "tune": t,
		"plan": Mod23Fight.plan(String(st["scene"]), int(st["bag"]["fight"]), t, Mod23Fight.lock(cfg.c23))}


## 开打：冻结开关快照与出战目标，计划由这份冻结算出
static func start(st: Dictionary, cfg: Mod72Config) -> String:
	if String(st["phase"]) != BAG:
		return X_NOT_IN_BAG
	st["snap"] = Mod23Fight.lock(cfg.c23)
	st["tune"] = tune(st, cfg)
	st["plan"] = Mod23Fight.plan(String(st["scene"]), int(st["bag"]["fight"]), st["tune"], st["snap"])
	st["phase"] = FIGHT
	return X_OK


## 自动开场打这一场（只读冻结的快照与目标）
static func fight(st: Dictionary) -> Dictionary:
	if String(st["phase"]) != FIGHT:
		return {"why": X_NOT_IN_FIGHT}
	var out := Mod23Fight.play(String(st["scene"]), int(st["bag"]["fight"]), st["tune"], st["snap"])
	out["why"] = X_OK
	return out


## 打完回背包
static func end(st: Dictionary) -> String:
	if String(st["phase"]) != FIGHT:
		return X_NOT_IN_FIGHT
	st["phase"] = BAG
	st["fights"] = int(st["fights"]) + 1
	st["snap"] = {}
	st["tune"] = {}
	st["plan"] = {}
	return X_OK
