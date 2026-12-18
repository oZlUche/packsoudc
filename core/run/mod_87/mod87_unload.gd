## MOD-87：卸货按实物身份绑定。选定 = 趟（章）+ 实例 uid + 货键；开场先核唯一归属（这个 uid 恰好一件、货键没变、
## 趟没换）与资格（原 unload_why），全过才合成一份 MOD-78 绑定交 [method Mod78Unload.start]（同一套原 plan_of 复核）；
## 开战后只用冻结的开场计划，战中不再复核、不要求确认。同名替换、卸下、重复 uid、换趟、旧档缺实例证据：只取消卸货，
## 不按货键猜配、不换绑、不多占格；原盾、03P4、03P3 照原规则。原货键版（MOD-78）只留作样例对照。
class_name Mod87Unload
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")

const OK := ""
const NO_EVIDENCE := "no_evidence"    # 没有实例绑定（含旧档）
const TRIP := "trip"
const GONE := "gone"                  # 绑定的实例不在背包里（卸下）
const REPLACED := "replaced"          # 实例不在，但背包里有同名件：不换绑
const DUP := "dup_uid"                # 同一 uid 两件：坏档
const KEY := "key_changed"            # 同一 uid 的货键变了


static func new_state() -> Dictionary:
	return {"v": 1, "bind": {}}


## 选定一件：{ok, why, bind}（只读判定，拒绝不写）
static func choose(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary, uid: int) -> Dictionary:
	if not cfg.on(Mod78Keys.UNLOAD):
		return {"ok": false, "why": cfg.why(Mod78Keys.UNLOAD), "bind": {}}
	var n := bag.count_of(uid)
	if n == 0:
		return {"ok": false, "why": GONE, "bind": {}}
	if n > 1:
		return {"ok": false, "why": DUP, "bind": {}}
	var key := bag.key_of(uid)
	var why := R.unload_why(p.held(), M.good(key), p.carried())
	if why != R.W_OK:
		return {"ok": false, "why": why, "bind": {}}
	var bind := {"trip": Mod78Unload.trip_of(p), "chapter": p.chapter(), "uid": uid, "key": key, "id": String(M.good(key)["id"])}
	st["bind"] = bind
	return {"ok": true, "why": OK, "bind": bind.duplicate()}


## 开场复核（只读）：{why, uid, key}
static func check(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary) -> Dictionary:
	var b: Dictionary = st.get("bind", {}) if st.get("bind") is Dictionary else {}
	var uid := int(b.get("uid", -1))
	var key := String(b.get("key", ""))
	if not cfg.on(Mod78Keys.UNLOAD):
		return {"why": cfg.why(Mod78Keys.UNLOAD), "uid": uid, "key": key}
	if uid < 0:
		return {"why": NO_EVIDENCE, "uid": -1, "key": ""}
	if String(b.get("trip", "")) != Mod78Unload.trip_of(p) or int(b.get("chapter", -1)) != p.chapter():
		return {"why": TRIP, "uid": uid, "key": key}
	var n := bag.count_of(uid)
	if n > 1:
		return {"why": DUP, "uid": uid, "key": key}
	if n == 0:
		var same := bag.rows.any(func(r: Dictionary) -> bool: return String(r["key"]) == key)
		return {"why": REPLACED if same else GONE, "uid": uid, "key": key}
	if bag.key_of(uid) != key or not M.GOODS.has(key) or String(M.good(key)["id"]) != String(b.get("id", "")):
		return {"why": KEY, "uid": uid, "key": key}
	return {"why": OK, "uid": uid, "key": key}


## 开场计划（冻结）：通过 → 合成 MOD-78 绑定交 Mod78Unload.start；不过 → 交一份没选的（只取消卸货）
static func start(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var c := check(p, cfg, bag, st)
	var st78 := Mod78Unload.new_state()
	if String(c["why"]) == OK:
		st78["bind"] = {"trip": Mod78Unload.trip_of(p), "key": String(c["key"]), "id": String(M.good(String(c["key"]))["id"]),
			"layout": Mod78Unload.layout_of(p)}
	var plan := Mod78Unload.start(p, cfg, st78, opts)
	var why := String(c["why"])
	if why == OK and String(plan["m78"]["skip"]) != "":
		why = String(plan["m78"]["skip"])
	plan["m87"] = {"uid": int(c["uid"]) if String(plan["m78"]["s4"]) != "" else -1, "why": why, "rev": bag.rev, "cells": bag.used_cells()}
	return plan.duplicate(true)


## 真打一场（敌人、时长取 [param scene]）：开场计划冻结后整场照它，战中不复核
static func fight(p: P07BrutusLoadPractice, cfg: Mod78Config, bag: Mod87Bag, st: Dictionary, scene: String, opts: Dictionary = {},
		seed_value: int = F.SEED) -> Dictionary:
	var plan := start(p, cfg, bag, st, opts)
	var tune := {"carried": p.carried().duplicate(), "held": Array(plan["held"]), "s4": String(plan["m78"]["s4"]),
		"layers": int(opts.get("layers", 0)), "cap": int(plan["cap"])}
	var out := F.play(scene, tune, seed_value)
	out["m87"] = plan["m87"]
	out["m78"] = plan["m78"]
	out["frozen"] = plan
	return out
