## MOD-285：战记筛选与回放进度同步，只读。
##
## 行来自原 [method BattleNarrator.lines]（每行 {time, group, side, at, text, kind, uid}），按行的原顺序保留同刻次序，
## 不按时刻合并：同一刻同名的两件道具各有自己的 uid 与组。显示范围 = 已播放到的事件下标 upto（at ≤ upto 的行；
## 末行战报 at = 日志长度，放完才出现）；上限按原战记栏截法，在已播放的行里留最后 cap 行，再按筛选留。
## 筛选与回放簿同一套：一方、关掉的类型组、只看某件（side + uid）；末行战报总显示。不替代 MOD-234 的战报结论。
class_name Mod285Filter
extends RefCounted

const K := preload("res://core/run/mod_285/mod285_keys.gd")
## 类型组（与回放簿的按钮同序）：下标 → 含的行类型
const GROUPS: Array = [["damage"], ["status"], ["dot"], ["fade"], ["reaction"], ["heal"], ["down", "mech"]]


## 筛选：{side: -1 两方, hidden: [组下标], item: [side, uid]（uid 0 = 不筛）}
static func passes(line: Dictionary, filter: Dictionary) -> bool:
	var kind := String(line.get("kind", "mech"))
	if kind == "report":
		return true
	var side := int(filter.get("side", -1))
	if side >= 0 and int(line.get("side", -1)) != side:
		return false
	var item: Array = filter.get("item", [-1, 0])
	if item.size() == 2 and int(item[1]) != 0 and (int(line.get("side", -1)) != int(item[0]) or int(line.get("uid", 0)) != int(item[1])):
		return false
	for g in filter.get("hidden", []):
		var gi := int(g)
		if gi >= 0 and gi < GROUPS.size() and (GROUPS[gi] as Array).has(kind):
			return false
	return true


## 一份视图：{on, why, upto, played, dropped, rows (行下标，原顺序), shown, stamp}
static func view(lines: Array, upto: int, filter: Dictionary = {}, cap: int = BattleNarrator.MAX_LINES, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var played: Array[int] = []
	for i in lines.size():
		if int((lines[i] as Dictionary).get("at", 0)) <= upto:
			played.append(i)
	var dropped := maxi(0, played.size() - cap) if cap > 0 else 0
	var rows: Array[int] = []
	for j in range(dropped, played.size()):
		if passes(lines[played[j]], filter):
			rows.append(played[j])
	return {"on": true, "why": k["why"], "upto": upto, "played": played.size(), "dropped": dropped, "rows": rows,
		"shown": rows.size(), "stamp": stamp_of(lines, upto, filter, cap)}


## 当前播放下标对应的已贴行数（原战记栏的 _line_next：按行序走到第一条 at > upto 为止）
static func ticker_count(lines: Array, upto: int) -> int:
	var n := 0
	while n < lines.size() and int((lines[n] as Dictionary).get("at", 0)) <= upto:
		n += 1
	return n


## 行序是否单调（at 不倒退）；原栏按行序贴，倒退会让后面的行被前面的挡住
static func monotonic(lines: Array) -> bool:
	for i in range(1, lines.size()):
		if int(lines[i]["at"]) < int(lines[i - 1]["at"]):
			return false
	return true


## 判旧：行的指纹（行数 + 每行 at/kind/side/uid/group）、播放下标、筛选、上限
static func stamp_of(lines: Array, upto: int, filter: Dictionary, cap: int) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for l in lines:
		ctx.update(("%d|%s|%d|%d|%d;" % [int(l["at"]), String(l["kind"]), int(l["side"]), int(l["uid"]), int(l["group"])]).to_utf8_buffer())
	return "%s@%d@%s@%d" % [ctx.finish().hex_encode().substr(0, 16), upto, JSON.stringify(filter), cap]


static func still_valid(lines: Array, upto: int, filter: Dictionary, old: Dictionary, cap: int = BattleNarrator.MAX_LINES) -> bool:
	return bool(old.get("on", false)) and String(old.get("stamp", "")) == stamp_of(lines, upto, filter, cap)
