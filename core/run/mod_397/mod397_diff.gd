## MOD-397：内容快照旧表对现表，逐件独立分类（新增 / 不变 / 改名 / 退役 / 变形 / 没交代），再核别名落点。
## 「已登记」和「已迁移」分开：登记了改名，但一跳之后仍不在现表的，单列「未落到现物」。
## 只在副本上造变化；原 ContentSnapshot.problems 照调，用来对照它报了哪些。不更新快照或迁移表。
class_name Mod397Diff
extends RefCounted

const KINDS := ["tags", "faiths", "chapters", "enemies"]


## 一件的格子换成整数对（JSON 读回是浮点）
static func _cells(v: Variant) -> Array:
	var out: Array = []
	for c in (v if v is Array else []):
		if c is Array and (c as Array).size() >= 2:
			out.append([int(c[0]), int(c[1])])
	return out


static func _pair(v: Variant) -> Array:
	return [int(v[0]), int(v[1])] if v is Array and (v as Array).size() >= 2 else []


## 两份条目怎么变的：{shape, size, bag, cells_same}
static func change_of(was: Dictionary, is_now: Dictionary) -> Dictionary:
	var a := _cells(was.get("shape", []))
	var b := _cells(is_now.get("shape", []))
	return {
		"shape": a != b,
		"size": _pair(was.get("size", [])) != _pair(is_now.get("size", [])),
		"bag": bool(was.get("bag", false)) != bool(is_now.get("bag", false)),
		"cells_same": a.size() == b.size(),
	}


## 改名一跳之后落在哪：{target, hops, lands, chain}
## hops 按表一直走（最多 8 步，防环）；lands = 一跳后在现表；chain = 一跳目标本身还是表里的旧名
static func follow(table: Dictionary, id: StringName, now_has: Callable) -> Dictionary:
	var one: StringName = IdAliases.resolve(table, id)
	var path: Array = [String(id)]
	var cur := id
	var loop := false
	for i in 8:
		if not table.has(cur):
			break
		cur = StringName(String(table[cur]))
		if String(cur) in path:
			loop = true
			path.append(String(cur))
			break
		path.append(String(cur))
	return {"target": String(one), "lands": bool(now_has.call(String(one))), "chain": table.has(one) and one != id,
		"path": path, "end": String(cur), "end_lands": bool(now_has.call(String(cur))), "loop": loop}


## 道具逐件分类。tables = {items, retired_items, reshaped}（不给用 IdAliases 原表）
static func items(old: Dictionary, now: Dictionary, tables: Dictionary = {}) -> Array:
	var alias: Dictionary = tables.get("items", IdAliases.ITEMS)
	var retired: Dictionary = tables.get("retired_items", IdAliases.RETIRED_ITEMS)
	var reshaped: Dictionary = tables.get("reshaped", IdAliases.RESHAPED)
	var old_items: Dictionary = old.get("items", {})
	var now_items: Dictionary = now.get("items", {})
	var has_now := func(x: String) -> bool: return now_items.has(x)
	var rows: Array = []
	var all_ids: Array = old_items.keys()
	for k in now_items:
		if not old_items.has(k):
			all_ids.append(k)
	all_ids.sort()
	for id in all_ids:
		var sid := StringName(String(id))
		var row := {"id": String(id), "kind": "", "registered": [], "lands": true, "note": ""}
		if alias.has(sid):
			row["registered"].append("alias")
		if retired.has(sid):
			row["registered"].append("retired")
		if reshaped.has(sid):
			row["registered"].append("reshaped")
		if not old_items.has(id):
			row["kind"] = "added"
		elif not now_items.has(id):
			if alias.has(sid):
				var f := follow(alias, sid, has_now)
				row["kind"] = "renamed"
				row["follow"] = f
				row["lands"] = bool(f["lands"])
				if retired.has(sid):
					row["note"] = "同时在退役表"
			elif retired.has(sid):
				var how: Dictionary = retired[sid]
				row["kind"] = "retired"
				row["how"] = how
				if how.has("replace"):
					row["lands"] = now_items.has(String(how["replace"]))
				else:
					row["lands"] = true
			else:
				row["kind"] = "gone"
				row["lands"] = false
		else:
			var ch := change_of(old_items[id], now_items[id])
			row["change"] = ch
			var changed: bool = bool(ch["shape"]) or bool(ch["size"]) or bool(ch["bag"])
			if not changed:
				row["kind"] = "kept"
				if reshaped.has(sid):
					row["note"] = "登记了变形，但这两份之间没变"
			else:
				row["kind"] = "reshaped" if reshaped.has(sid) else "reshaped_unregistered"
			if alias.has(sid):
				row["note"] = (String(row["note"]) + "；" if String(row["note"]) != "" else "") + "仍在现表，却也在改名表（旧名还被用着）"
		rows.append(row)
	return rows


## 标签 / 信仰 / 章节 / 敌人：只看 id 有没有
static func ids(old: Dictionary, now: Dictionary, alias_tables: Dictionary = ContentSnapshot.ALIAS_TABLES, retired: Dictionary = IdAliases.RETIRED) -> Array:
	var rows: Array = []
	for kind in KINDS:
		var table: Dictionary = alias_tables.get(kind, {})
		var gone_ok: Array = retired.get(kind, [])
		var now_ids: Array = (now.get(kind, []) as Array).map(func(x): return String(x))
		var has_now := func(x: String) -> bool: return x in now_ids
		for id in old.get(kind, []):
			var s := String(id)
			if s in now_ids:
				continue
			var row := {"kind_of": kind, "id": s, "kind": "gone", "lands": false}
			if table.has(StringName(s)):
				var f := follow(table, StringName(s), has_now)
				row["kind"] = "renamed"
				row["follow"] = f
				row["lands"] = bool(f["lands"])
			elif gone_ok.has(id) or gone_ok.has(StringName(s)) or gone_ok.has(s):
				row["kind"] = "retired"
				row["lands"] = true
			rows.append(row)
	return rows


## 原 problems 报了哪些 id（道具按「道具 X 」，其他按「kind 里的 X 」）
static func host_ids(problems: Array) -> Dictionary:
	var out := {"items": [], "ids": []}
	for p in problems:
		var s := String(p)
		if s.begins_with("道具 "):
			out["items"].append(s.substr(3).get_slice(" ", 0))
		elif s.contains(" 里的 "):
			out["ids"].append(s.get_slice(" 里的 ", 0) + ":" + s.get_slice(" 里的 ", 1).get_slice(" ", 0))
	return out


## 一次对照：我的分类 + 原检查 + 两边差
static func compare(old: Dictionary, now: Dictionary, tables: Dictionary = {}) -> Dictionary:
	var rows := items(old, now, tables)
	var id_rows := ids(old, now, tables.get("alias_tables", ContentSnapshot.ALIAS_TABLES), tables.get("retired", IdAliases.RETIRED))
	var probs := ContentSnapshot.problems(old, now, tables.get("items", IdAliases.ITEMS), tables.get("retired_items", IdAliases.RETIRED_ITEMS),
		tables.get("reshaped", IdAliases.RESHAPED), tables.get("retired", IdAliases.RETIRED), tables.get("alias_tables", ContentSnapshot.ALIAS_TABLES))
	var host := host_ids(probs)
	var mine_items: Array = []
	var not_landed: Array = []
	var count := {}
	for r in rows:
		count[r["kind"]] = int(count.get(r["kind"], 0)) + 1
		if r["kind"] in ["gone", "reshaped_unregistered"]:
			mine_items.append(r["id"])
		if r["kind"] in ["renamed", "retired"] and not bool(r["lands"]):
			not_landed.append(r["id"])
	var mine_ids: Array = []
	for r in id_rows:
		count["id_" + String(r["kind"])] = int(count.get("id_" + String(r["kind"]), 0)) + 1
		if r["kind"] == "gone":
			mine_ids.append("%s:%s" % [r["kind_of"], r["id"]])
		elif not bool(r["lands"]):
			not_landed.append("%s:%s" % [r["kind_of"], r["id"]])
	var a := (host["items"] as Array).duplicate()
	var b := mine_items.duplicate()
	a.sort()
	b.sort()
	var c := (host["ids"] as Array).duplicate()
	var d := mine_ids.duplicate()
	c.sort()
	d.sort()
	return {"rows": rows, "id_rows": id_rows, "problems": probs, "host": host, "mine_items": b, "mine_ids": d,
		"same": a == b and c == d, "not_landed": not_landed, "count": count}


## 别名表自查：多个旧名指同一目标、目标不在现表、链式、指向自己
static func alias_audit(table: Dictionary, now_has: Callable) -> Array:
	var rows: Array = []
	var targets := {}
	for old in table:
		targets[String(table[old])] = true
	for tgt in targets:
		var olds := IdAliases.old_names(table, StringName(tgt))
		rows.append({"target": tgt, "olds": olds.map(func(x): return String(x)), "exists": bool(now_has.call(tgt)),
			"chain": table.has(StringName(tgt)), "self": olds.has(StringName(tgt))})
	return rows


static func look(old: Dictionary, now: Dictionary, cfg: Variant = {}, tables: Dictionary = {}) -> Dictionary:
	var why := Mod397Config.from(cfg).why()
	if why != "":
		return {"why": why, "problems": ContentSnapshot.problems(old, now)}
	var r := compare(old, now, tables)
	r["why"] = ""
	return r
