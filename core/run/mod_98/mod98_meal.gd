## MOD-98：出发失败后保留食堂备饭。把 MOD-05 的出发吃饭操作单（[method Mod05CampRules.depart_meal]）与出发成功回执绑定：
## 出发前 [method quote] 只读报一张单（这一趟吃不吃、锅的材料与摆位、菜单、操作单、这一锅的效果）；
## 出发成功拿到回执后 [method commit] 再核一次锅没变，才照单对真实食堂执行一次（按趟记账，同趟不再执行）；
## 取消、出发失败、回执不是这一趟、锅在报价后改过：食堂一格不动，备饭原样留着。只消费食堂结果，不碰出发主流程。
class_name Mod98Meal
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")

const X_OK := ""
const X_FAILED := "failed"         # 出发失败 / 取消：不执行
const X_TRIP := "trip"             # 回执不是这一趟
const X_DONE := "done"             # 这一趟已执行过
const X_STALE := "stale"           # 报价后锅、菜单、设施或开关变了
const X_BAD := "bad"


static func fresh_book() -> Dictionary:
	return {"v": 1, "trips": {}}


## 锅与这一趟吃饭相关的一切（只读）：锅的材料与摆位、照哪份菜单、开过饭标记、上次吃饭、
## 照格摆时（单上的 [param cells]）食材仓库能凑出的那几格、设施、教学、开关。出发吃法本身记在单上（begin 之后会复位）
static func digest(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, cells: Array = []) -> String:
	var c := flow.meta.canteen
	var d := {"pot": Canteen.layout_of(c.pot), "active": c.active, "eaten": c.eaten, "last": c.last,
		"open": flow.canteen_open(), "tutorial": flow.tutorial_chapters().has(chapter), "eat": K.on(snap, K.CANTEEN_EAT)}
	if not cells.is_empty():
		d["cover"] = c.coverage(cells)["ok"]
	return JSON.stringify(d).sha256_text()


## 出发前报单（只读）
static func quote(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, trip: String) -> Dictionary:
	var meal := flow.meal_snapshot(chapter)
	var has_meal := not meal.is_empty()
	var cells: Array = flow.meal_cells.duplicate(true) if flow.meal_mode == GameFlow.MEAL_CELLS else []
	var tutorial := flow.tutorial_chapters().has(chapter)
	var plan := R.depart_meal(snap, {"canteen_open": flow.canteen_open(), "tutorial": tutorial, "has_meal": has_meal,
		"cells_mode": not cells.is_empty()})
	return {"trip": trip, "has_meal": has_meal, "meal": meal, "cells": cells, "menu": flow.meal_menu, "tutorial": tutorial,
		"ops": Array(plan["ops"]), "why": String(plan["why"]), "digest": digest(flow, snap, chapter, cells)}


## 出发前复核（只读）："" = 单子仍对
static func verify(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, ticket: Dictionary) -> String:
	return X_OK if String(ticket.get("digest", "")) == digest(flow, snap, chapter, ticket.get("cells", [])) else X_STALE


## 出发回执（宿主在 begin 之后给）：{ok, trip}
static func receipt_of(run: RunState, trip: String) -> Dictionary:
	return {"ok": run != null, "trip": trip}


## 照单执行一次：{ok, why, book, ops}
static func commit(flow: GameFlow, snap: Dictionary, chapter: ChapterDef, book0: Dictionary, ticket: Dictionary, receipt: Dictionary) -> Dictionary:
	var trip := String(ticket.get("trip", ""))
	if trip == "":
		return {"ok": false, "why": X_BAD, "book": book0, "ops": []}
	if (book0["trips"] as Dictionary).has(trip):
		return {"ok": false, "why": X_DONE, "book": book0, "ops": (book0["trips"][trip]["ops"] as Array).duplicate()}
	if not bool(receipt.get("ok", false)):
		return {"ok": false, "why": X_FAILED, "book": book0, "ops": []}
	if String(receipt.get("trip", "")) != trip:
		return {"ok": false, "why": X_TRIP, "book": book0, "ops": []}
	var w := verify(flow, snap, chapter, ticket)
	if w != X_OK:
		return {"ok": false, "why": w, "book": book0, "ops": []}
	var host := H.new(flow, snap)
	var did: Dictionary = host.depart_meal(bool(ticket["has_meal"]), ticket["cells"], bool(ticket["tutorial"]))
	if (did["ops"] as Array).has("load_cells"):
		flow.meta.canteen.active = flow.meta.canteen.menu_index(String(ticket["menu"])) if String(ticket["menu"]) != "" else -1
	var book := book0.duplicate(true)
	(book["trips"] as Dictionary)[trip] = {"ops": Array(did["ops"]), "meal": int((ticket["meal"] as Dictionary).get("count", 0))}
	return {"ok": true, "why": X_OK, "book": book, "ops": Array(did["ops"])}
