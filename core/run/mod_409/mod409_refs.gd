## MOD-409：模板内容引用与实际解析对象。独立扫一遍文字里的「{种类:id…}」记号（物品、敌人、物品数值、信仰及信仰数值），
## 记种类、原 id、过滤器、有没有闭合、出现次数；再独立从指定库（上下文给的库，没有才用默认库）查目标，
## 与 TextTemplate.refs / render / plain 对照：展开、提取到却未展开、原文保留、回退到默认库四类分列。不做同名参数取值。
class_name Mod409Refs
extends RefCounted

const K := preload("res://core/run/mod_409/mod409_keys.gd")
const KINDS := ["item", "enemy", "item_stat", "faith", "faith_deed", "faith_offer", "faith_perk"]


## 独立扫记号：[{kind, id, filter, closed, raw}]
static func scan(text: String) -> Array:
	var out: Array = []
	var at := 0
	while true:
		var open := text.find("{", at)
		if open < 0:
			break
		var close := text.find("}", open + 1)
		var body := text.substr(open + 1, (close - open - 1) if close >= 0 else -1)
		var raw := text.substr(open, (close - open + 1) if close >= 0 else -1)
		var colon := body.find(":")
		if colon > 0 and KINDS.has(body.substr(0, colon)):
			var kind := body.substr(0, colon)
			var rest := body.substr(colon + 1)
			var filter := ""
			var bar := rest.find("|")
			if bar >= 0:
				filter = rest.substr(bar + 1)
				rest = rest.substr(0, bar)
			var id := rest.split(":")[0] if rest != "" else ""
			out.append({"kind": kind, "id": id, "arg": rest, "filter": filter, "closed": close >= 0, "raw": raw})
		if close < 0:
			break
		at = close + 1
	return out


## 指定库：上下文给了就用它（信仰表为空也算没给），否则默认库
static func library(kind: String, ctx: Dictionary) -> Dictionary:
	match kind:
		"item", "item_stat":
			var given: bool = ctx.get("_items", null) is ItemDatabase
			return {"from": "ctx" if given else "default", "db": ctx["_items"] if given else TextTemplate._default_items()}
		"enemy":
			var e: bool = ctx.get("_enemies", null) is EnemyDatabase
			return {"from": "ctx" if e else "default", "db": ctx["_enemies"] if e else TextTemplate._enemies_of({})}
	var f: Variant = ctx.get("_faiths", null)
	var ok: bool = f is Dictionary and not (f as Dictionary).is_empty()
	return {"from": "ctx" if ok else ("default_empty_ctx" if f is Dictionary else "default"), "db": f if ok else TextTemplate._faiths_of({})}


## 一个记号该解析到谁（独立查）：{found, name, from}
static func target(tok: Dictionary, ctx: Dictionary) -> Dictionary:
	var lib := library(tok["kind"], ctx)
	var obj: Object = null
	match String(tok["kind"]):
		"item", "item_stat":
			obj = (lib["db"] as ItemDatabase).get_def(StringName(tok["id"]))
		"enemy":
			obj = (lib["db"] as EnemyDatabase).enemy(StringName(tok["id"]))
		_:
			obj = (lib["db"] as Dictionary).get(StringName(tok["id"]), null)
	return {"found": obj != null, "name": Names.of(obj) if obj != null else "", "from": lib["from"]}


## 对照：逐个记号归类
static func check(text: String, ctx: Dictionary = {}) -> Dictionary:
	var toks := scan(text)
	var host_refs := TextTemplate.refs(text)
	var shown := TextTemplate.render(text, ctx)
	var plain := TextTemplate.plain(text, ctx)
	var rows: Array = []
	var counts := {}
	for tok in toks:
		var key := "%s:%s" % [tok["kind"], tok["id"]]
		counts[key] = int(counts.get(key, 0)) + 1
		var tg := target(tok, ctx)
		var kept: bool = shown.contains(tok["raw"]) if tok["closed"] else true
		var extracted: bool = host_refs.any(func(r: Dictionary) -> bool: return r["id"] == tok["id"])
		var cls := "expanded"
		if kept and extracted:
			cls = "extracted_not_expanded"
		elif kept:
			cls = "kept_raw"
		var name_ok: bool = tok["kind"] in ["item", "enemy", "faith"] and not kept and tg["found"] and plain.contains(String(tg["name"]))
		rows.append({"kind": tok["kind"], "id": tok["id"], "filter": tok["filter"], "closed": tok["closed"], "class": cls,
			"found": tg["found"], "from": tg["from"], "fallback": String(tg["from"]).begins_with("default"), "name": tg["name"], "name_ok": name_ok})
	return {"rows": rows, "counts": counts, "refs": host_refs.size(), "scanned": toks.size(), "shown": shown, "plain": plain}


static func detail(text: String, ctx: Dictionary = {}, cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := check(text, ctx)
	out["on"] = true
	out["why"] = sw["why"]
	return out
