## GALLERY-01 陈列室规则：做雕像（头一座免费、一局一座）、摆放和转向、金线、底座柜、存读、出征墙挑哪几局
extends RefCounted

const Gallery := preload("res://core/meta/gallery.gd")


static func item(run_id: String, ref: String, cells: Array, more: Dictionary = {}) -> Dictionary:
	return {"kind": "item", "ref": ref, "names": {"zh": ref, "en": ref}, "cells": cells, "run": run_id, "map": "m", "diff": "d", "char": "c", "rarity": 1}.merged(more, true)


static func foe(run_id: String, ref: String, side: int, used: Array) -> Dictionary:
	var cells: Array = []
	for i in side * side:
		cells.append([i % side, floori(float(i) / side)])
	return {"kind": "enemy", "ref": ref, "names": {"zh": ref, "en": ref}, "cells": cells, "run": run_id, "map": "m2", "diff": "d", "char": "c",
		"boss": side == 3, "sec": 12.5, "used": used, "last": "sword", "last_names": {"zh": "剑", "en": "Sword"}, "nth": 1}


static func run_make(t: TestCase) -> void:
	t.begin("GALLERY-01 · 头一座免费、之后 100；一局一座；自动挨着能连金线的摆")
	var g := Gallery.new()
	t.eq(g.cost(), 0, "头一座免费")
	var boss := g.make(foe("r1", "boss", 3, ["sword"]))
	t.eq([boss["at"], g.cost()], [[0, 0], 100], "摆在左上，之后 100 金")
	t.check(g.make(foe("r1", "x", 2, [])).is_empty() and g.statues.size() == 1, "同一局不能再做")
	var other := g.make(item("r2", "bow", [[0, 0]]))
	t.check(g.links().is_empty(), "没用过的武器挨着也没有线")
	t.eq(other["at"], [3, 0], "普通的靠左上找空位")
	var sword := g.make(item("r3", "sword", [[0, 0], [0, 1], [0, 2]]))
	t.eq(g.links(), [{"enemy": boss["id"], "item": sword["id"]}], "打它用过的武器：自动挨着，连一道")
	t.eq(Gallery.cells_on(sword).size(), 3, "按真实形状占三格")


static func run_place(t: TestCase) -> void:
	t.begin("GALLERY-01 · 形状、转向、占格、出界、收进柜")
	var g := Gallery.new()
	var l := g.make(item("a", "l", [[0, 0], [0, 1], [1, 1]]))
	var id: int = l["id"]
	t.check(g.place(id, Vector2i(6, 4), 1), "转一下放右下角")
	var want := Gallery.shape_of(l).cells_rotated(1).map(func(c: Vector2i) -> Vector2i: return c + Vector2i(6, 4))
	t.eq(Gallery.cells_on(l), want, "占的就是转过以后的格")
	t.check(not g.place(id, Vector2i(7, 4), 0) and l["at"] == [6, 4], "出界：不动")
	var dot := g.make(item("b", "dot", [[0, 0]]))
	t.check(not g.place(dot["id"], want[0], 0), "压着别的：不行")
	var gap := Vector2i(6, 4)
	for y in 2:
		for x in 2:
			if not want.has(Vector2i(6 + x, 4 + y)):
				gap = Vector2i(6 + x, 4 + y)
	t.check(g.place(dot["id"], gap, 0), "缺的那一角能塞进去")
	t.check(g.shelve(dot["id"]) and not g.shelve(dot["id"]) and g.statue_at(gap).is_empty(), "收进柜，格子空出来")


static func run_full(t: TestCase) -> void:
	t.begin("GALLERY-01 · 30 座：摆不下的进底座柜，一座不丢")
	var g := Gallery.new()
	for i in 30:
		g.make(foe("r%d" % i, "e%d" % i, 2, []))
	t.eq([g.statues.size(), g.statues.filter(Gallery.placed).size()], [30, 12], "12 座 2×2 摆满，18 座在柜里")
	var last := g.statues[29]
	t.check(g.find_spot(last).is_empty(), "满了：没有空位")
	g.shelve(g.statues[0]["id"])
	t.eq(g.find_spot(last), {"at": Vector2i(0, 0), "rot": 0}, "空出来就放得下")


static func run_save(t: TestCase) -> void:
	t.begin("GALLERY-01 · 存读一样；老存档是空的、不写键；坏数据丢掉那一座")
	var db := ItemDatabase.new()
	db.load_dir()
	var m := MetaState.new()
	m.gallery.make(foe("r1", "boss", 3, ["sword"]))
	m.gallery.make(item("r2", "sword", [[0, 0], [0, 1]], {"dmg": 120, "affixes": {"rolls": [{"id": "flat", "value": 3}]}}))
	m.gallery.note_wins([{"enemy": "boss"}, {"enemy": "boss"}])
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var back := MetaState.from_dict(d, db)
	t.eq(back.gallery.to_dict(), m.gallery.to_dict(), "存读一样")
	t.eq(back.gallery.links().size(), 1, "金线还在")
	t.check(back.gallery.make(item("r2", "x", [[0, 0]])).is_empty(), "读回来同一局也不能再做")
	var old := d.duplicate(true)
	old.erase("gallery")
	old["runs"] = 9
	var o := MetaState.from_dict(old, db)
	t.check(o.gallery.statues.is_empty() and not o.gallery.counted_all and not o.to_dict().has("gallery"), "老存档：空的、不写键")
	old["runs"] = 0
	t.check(MetaState.from_dict(old, db).gallery.counted_all, "还没打过一局：从头数")
	d["gallery"]["statues"].append({"kind": "item"})
	d["gallery"]["statues"].append(foe("r3", "clash", 2, []).merged({"at": [0, 0], "rot": 0}))
	var bad := MetaState.from_dict(d, db)
	t.eq([bad.gallery.statues.size(), Gallery.placed(bad.gallery.statues[2])], [3, false], "缺格子的丢掉；压着别人的留在柜里")


static func run_wall(t: TestCase) -> void:
	t.begin("GALLERY-01 · 出征墙：有出发背包的才挂，最多 12，收藏的先挂，新的在前")
	var rows: Array[Dictionary] = []
	for i in 20:
		rows.append({"run_no": 20 - i, "depart": {"size": [1, 1], "rows": []}, "pinned": i == 18})
	rows[0].erase("depart")
	var w := Gallery.wall(rows)
	t.eq([w.size(), w[0]["run_no"], w[11]["run_no"]], [12, 19, 2], "12 张，第 20 局没有记录，收藏的第 2 局也在")
