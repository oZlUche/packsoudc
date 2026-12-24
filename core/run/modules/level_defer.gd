## TECH-TREE-03【暂缓】：选牌时让一张牌避开这一次和随后两次同类选牌，这一次照【禁用】的办法补位，次数也记在 [member LevelModule.removals_used]。
##
## 同一张一局只能暂缓一次。没有别的牌可出时不扣次数；改信重选那几次不能用。
## 一整类保底的牌（奉的神的牌、拿过某张牌后必出的那类）都在暂缓时，那一类照常出。
## 记在 [member LevelModule.deferred]：牌 id → 还要避开几次（0 = 回来了，留着是为了不能再缓）
class_name LevelDefer
extends RefCounted

const ROUNDS := 2


## 这一次选牌不能拿来出的牌。没有暂缓过的牌恒为空，抽牌的随机数也就不变
static func hidden(lv: LevelModule, qual: bool) -> Array[String]:
	var out: Array[String] = []
	var r := lv.rules()
	for id in lv.deferred:
		if int(lv.deferred[id]) > 0 and r.is_qual(StringName(String(id))) == qual and lv.eligible(StringName(String(id))):
			out.append(String(id))
	if out.is_empty():
		return out
	var pool: Array[String] = []
	for cid in r.card_ids():
		if lv.eligible(cid) and r.is_qual(cid) == qual:
			pool.append(String(cid))
	var groups: Array = [pool, pool.filter(func(c: String) -> bool: return r.god_of(StringName(c)) != &""),
		pool.filter(func(c: String) -> bool:
			var by := String(r.card(StringName(c)).get("guaranteed_by", ""))
			return by != "" and lv.count_of(StringName(by)) > 0)]
	for group: Array in groups:
		if not group.is_empty() and group.all(func(c: String) -> bool: return out.has(c)):
			out = out.filter(func(c: String) -> bool: return not group.has(c))
	return out


## 这一张现在为什么不能暂缓；空串 = 能
static func why_not(lv: LevelModule, id: String) -> String:
	if lv.repicking():
		return UiText.t("level.defer_repick")
	if lv.deferred.has(id):
		return UiText.t("level.defer_again") % lv.title_of(StringName(id))
	return ""


## 关掉一次选牌：同类的都少等一次
static func on_close(lv: LevelModule, qual: bool) -> void:
	for id in lv.deferred:
		if int(lv.deferred[id]) > 0 and lv.rules().is_qual(StringName(String(id))) == qual:
			lv.deferred[id] = int(lv.deferred[id]) - 1
