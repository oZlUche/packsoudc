## MOD-234：战后战报定位到实际事件，对照 [method PostBattleFacts.of]（最多两条、原排序、按场次日志算）。
## 事实照原版出；这里给每条加定位：哪一场（结果凭据）、哪一方、第一条证据的日志下标与时刻，并回查那一行确实是这类证据
## （耐力错失 = 该方带 short=stamina 的跳过、格挡 = 该方挨打时格挡真减了点、护甲 = 真吸收了、反击 = 对面挨的带 counter 的那下）。
## 证据不够（下标越界、对不上、格挡缺来源）就不点名；跳转请求核场次，切了场的旧请求不跳。不重算胜负，不写奖励或统计。
class_name Mod234Links
extends RefCounted


## 一场结果的凭据（日志条数 + 内容）
static func stamp(result: BattleResult) -> String:
	if result == null:
		return ""
	return JSON.stringify(result.to_dict()).md5_text()


## 第 [param i] 行是不是这条事实说的那种证据
static func check(result: BattleResult, fact: Dictionary) -> String:
	var i := int(fact.get("event", -1))
	if result == null or i < 0 or i >= result.log.size():
		return "stale_index"
	var ev := result.log[i] as BattleEvent
	if ev.time != int(fact.get("at", -2)):
		return "mismatch"
	var side := int(fact.get("side", 0))
	var uid := int(fact.get("uid", 0))
	match StringName(String(fact.get("kind", ""))):
		PostBattleFacts.STAMINA_MISS:
			if ev.name == BattleEvent.ITEM_SKIPPED and ev.side == side and ev.get_int(&"uid") == uid \
					and String(ev.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA):
				return ""
		PostBattleFacts.BLOCK:
			if ev.name == BattleEvent.DAMAGE and ev.side == side and ev.get_int(&"block") > 0 \
					and maxi(0, ev.get_int(DamageResolver.BLOCK_UID, 0)) == uid:
				return ""
		PostBattleFacts.ARMOR:
			if ev.name == BattleEvent.DAMAGE and ev.side == side and ev.get_int(&"absorbed") > 0:
				return ""
		PostBattleFacts.COUNTER:
			if ev.name == BattleEvent.DAMAGE and ev.side == 1 - side and ev.get_int(&"source_side", -1) == side \
					and ev.get_bool(DamageResolver.COUNTER) and ev.get_int(&"uid") == uid:
				return ""
	return "mismatch"


## 原版事实 + 定位：[{...原字段, link: {battle, side, event, at, ok, why, named}}]
static func facts(result: BattleResult, side: int = 0, cfg: Variant = null) -> Array:
	var on := bool(Mod234Keys.resolve(cfg)["on"])
	var out: Array = []
	var st := stamp(result)
	for f in PostBattleFacts.of(result, side):
		var row: Dictionary = (f as Dictionary).duplicate()
		if on:
			var why := check(result, row)
			row["link"] = {"battle": st, "side": side, "event": int(row["event"]), "at": int(row["at"]), "ok": why == "",
				"why": why, "named": why == "" and int(row["uid"]) > 0}
		out.append(row)
	return out


## 跳转请求：{ok, why, event}。[param current] = 此刻战记打开的那一场
static func resolve(link: Dictionary, current: BattleResult) -> Dictionary:
	if link.is_empty():
		return {"ok": false, "why": "no_link", "event": -1}
	if String(link.get("battle", "")) != stamp(current):
		return {"ok": false, "why": "other_battle", "event": -1}
	if not bool(link.get("ok", false)):
		return {"ok": false, "why": String(link.get("why", "mismatch")), "event": -1}
	return {"ok": true, "why": "", "event": int(link["event"])}


## 显示文字：证据不够就不点名（同原版不点名的写法）
static func text(row: Dictionary, names: Dictionary = {}) -> String:
	var link: Dictionary = row.get("link", {})
	var named := bool(link.get("named", false)) if not link.is_empty() else int(row.get("uid", 0)) > 0
	return PostBattleFacts.text(row, names if named else {})
