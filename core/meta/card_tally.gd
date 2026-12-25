## 神牌战绩（万神院稿 · 神牌图鉴，作者 2026-12-24「继续做」）：每张神牌一共选过几次、带着它打完几局、撤离几局、打赢首领撤离几局（从哪儿走都算）。
## 一局里选几次都只算一局；原牌和升级版各记各的。跟着局外档存（[member MetaState.card_tally]），对局记录裁掉了也不丢
class_name CardTally
extends RefCounted

## 每张牌那一行四个数的位置
enum { PICKS, RUNS, WINS, CLEARS }


## 一局打完记进去（只记神牌）
static func add(book: Dictionary, result: RunResult, rules: LevelRules) -> void:
	for c in result.cards:
		var id := String(c["id"])
		if rules.god_of(StringName(id)) == &"":
			continue
		var row := of(book, StringName(id))
		row[PICKS] += int(c["count"])
		row[RUNS] += 1
		if result.outcome == &"extracted":
			row[WINS] += 1
			if result.boss_cleared:
				row[CLEARS] += 1
		book[id] = row


## [选过几次, 几局, 撤离几局, 打赢首领撤离几局]；没选过全是 0
static func of(book: Dictionary, id: StringName) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	var row: Variant = book.get(String(id), null)
	if row is Array:
		for i in mini(4, (row as Array).size()):
			out[i] = maxi(0, int(row[i]))
	return out


static func from_save(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for id in v:
			out[String(id)] = of(v, StringName(String(id)))
	return out
