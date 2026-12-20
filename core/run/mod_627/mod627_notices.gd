## MOD-627：告示卷的读数与「只撤出生提示」的副本做法。告示层由调用方给（core 不认识界面，按方法名读）。
## 出生提示 = 三句：开局屏出发不了的原因「先在地图上点一面旗」、地图屏挑出生点阶段的「挑一个出生点」、
## 那个阶段点了不是出生点的「先在地图上挑一个出生点」。按当前语言的原文比对，别的告示一概不碰。
class_name Mod627Notices
extends RefCounted

const SPAWN_KEYS := ["setup.pick_spawn_flag", "map.pick_spawn", "notice.pick_spawn"]
const SOURCE := {
	"setup.pick_spawn_flag": "开局屏·出发不了的原因",
	"map.pick_spawn": "地图屏·挑出生点阶段",
	"notice.pick_spawn": "地图屏·点了不是出生点",
}


## 这句话是哪儿来的（出生提示给出处；别的给「其他」）
static func source_of(text: String) -> String:
	for k in SPAWN_KEYS:
		if text == UiText.t(k):
			return SOURCE[k]
	return "其他"


static func is_spawn(text: String) -> bool:
	return source_of(text) != "其他"


## 告示层此刻：[{text, source, urgent, left, age, state（挂着 / 排队）}]，挂着的在前、老的在前
static func snapshot(layer) -> Array:
	var out: Array = []
	if layer == null:
		return out
	for l in layer.get("_lines"):
		var text := String(l["scroll"].text)
		out.append({"text": text, "source": source_of(text), "urgent": bool(l["urgent"]), "left": float(l["left"]),
			"age": float(l["age"]), "state": "挂着"})
	for p in layer.get("_pending"):
		out.append({"text": String(p["text"]), "source": source_of(String(p["text"])), "urgent": bool(p["urgent"]),
			"left": float(p["left"]), "age": 0.0, "state": "排队"})
	return out


## 副本做法：成功站上出生点之后只撤这三句（挂着的、排队的都撤），返回撤了几句
static func retract(layer) -> int:
	if layer == null:
		return 0
	var n := 0
	for k in SPAWN_KEYS:
		var text := UiText.t(k)
		while _has(layer, text):
			layer.dismiss(text)
			n += 1
	return n


static func _has(layer, text: String) -> bool:
	return (layer.lines() as Array).has(text) or (layer.pending() as Array).has(text)


## 一行读数：「来源：原文（挂着，还剩 2.4 秒）」
static func text_of(snap: Array) -> String:
	if snap.is_empty():
		return "—"
	var parts: PackedStringArray = []
	for s in snap:
		parts.append("%s「%s」（%s%s，还剩 %.1f 秒）" % [s["source"], s["text"], s["state"], "·要紧" if bool(s["urgent"]) else "", float(s["left"])])
	return "<br>".join(parts)
