## MOD-646 纯判断：首步邻点在屏幕上到底点不点得到。每个邻点一行：
## {id, at（视口逻辑坐标）, view（地图视图在视口里的框）, safe（扣掉顶栏与底部读数的那块）, reach（节点命中半径，屏幕像素）,
##  hit（那一点上鼠标真正落到的控件名）, hit_map（落在地图视图上）, coach（教程罩着）}
## 分类：off_view 移出视口 / tutorial 教程拦截 / hud 读数部件挡着（点不到）/ under_bar 在顶栏那一条里但点击穿过去落在地图上 /
## below_safe 在底部读数那一条里但落在地图上 / ok 安全区里、落在地图上。
## 副本只在**所有**可走邻点都不是 ok 时给出视野平移（把这些邻点的包围盒挪进安全区，挪不下就只挪到最多的那几个）。
class_name Mod646Reach
extends RefCounted

const OFF := "off_view"
const TUTORIAL := "tutorial"
const HUD := "hud"
## 落在地图上，但正好压着「自己在屏外」那枚小棋子（按下 = 镜头回到自己，不走）
const INDICATOR := "indicator"
const UNDER_BAR := "under_bar"
const BELOW := "below_safe"
const OK := "ok"
## 挪进安全区时离边留多少（屏幕像素，另加命中半径）
const MARGIN := 12.0


static func classify(row: Dictionary) -> String:
	var at: Vector2 = row["at"]
	if not (row["view"] as Rect2).has_point(at):
		return OFF
	if bool(row.get("coach", false)) and not bool(row["hit_map"]):
		return TUTORIAL
	if not bool(row["hit_map"]):
		return HUD
	if bool(row.get("indicator", false)):
		return INDICATOR
	var safe: Rect2 = row["safe"]
	if at.y < safe.position.y:
		return UNDER_BAR
	if not safe.has_point(at):
		return BELOW
	return OK


## 点得到（鼠标落在地图上）：ok / under_bar / below_safe
static func clickable(kind: String) -> bool:
	return kind == OK or kind == UNDER_BAR or kind == BELOW


## 一组邻点的分类计数
static func tally(rows: Array) -> Dictionary:
	var out := {OFF: 0, TUTORIAL: 0, HUD: 0, INDICATOR: 0, UNDER_BAR: 0, BELOW: 0, OK: 0}
	for r: Dictionary in rows:
		var k := classify(r)
		out[k] = int(out[k]) + 1
	return out


## 副本的对照：所有邻点都不在安全区里（或没有邻点可走）才给平移；否则 {need: false}
static func plan(rows: Array) -> Dictionary:
	if rows.is_empty():
		return {"need": false, "why": "no_moves"}
	for r: Dictionary in rows:
		if classify(r) == OK:
			return {"need": false, "why": "has_ok"}
	var safe: Rect2 = rows[0]["safe"]
	var pad := MARGIN + float(rows[0].get("reach", 0.0))
	var box := Rect2(rows[0]["at"], Vector2.ZERO)
	for r: Dictionary in rows:
		box = box.expand(r["at"])
	var inner := safe.grow(-pad)
	var d := Vector2.ZERO
	for i in 2:
		var lo := box.position[i]
		var hi := box.end[i]
		if hi - lo > inner.size[i]:
			d[i] = inner.position[i] + inner.size[i] / 2.0 - (lo + hi) / 2.0     # 装不下：中心对中心
		elif lo < inner.position[i]:
			d[i] = inner.position[i] - lo
		elif hi > inner.end[i]:
			d[i] = inner.end[i] - hi
	return {"need": d != Vector2.ZERO, "why": "all_blocked", "delta": d, "box": box, "inner": inner}
