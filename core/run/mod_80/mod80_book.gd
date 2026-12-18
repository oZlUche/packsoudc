## MOD-80：花匠动作簿。每笔写入的动作记一行：按趟、章、存档修订和动作序号索引，存原演练的动作参数（acts 的那一行）、
## 当次有效资格（被拿掉的被动牌、四项开关终值与原因、有效持牌）、结果、成交号（06S3 / 06S4 的请求号）和写后记录摘要。
## 证据从「起点快照」开始（新开的演练 = 开局；没有本簿的旧档 = 读入时的现状）：起点之前没有依据，不倒推。
## 原演练的 undone() 用今天的真实持牌重跑全部历史；本簿在隔离副本上按每行当时的资格重建，摘要逐行核对。
class_name Mod80Book
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")

const VERSION := 1


## 坏值只停该项：非布尔的键当关（原因 invalid）；其余同 MOD-21（未写 = 开，服务不在 = absent，未知键留）
static func config(raw: Variant, have: Variant = null) -> Mod21Config:
	var src: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	var bad: Array = []
	for key in Mod21Keys.ORDER:
		if src.has(String(key)) and not (src[String(key)] is bool):
			bad.append(key)
			src[String(key)] = false
	var c := Mod21Config.from(src, have)
	for key in bad:
		c.sources[key] = "invalid"
		if String(c.reasons[key]) != "absent":
			c.reasons[key] = "invalid"
	return c


## 新簿：起点 = [param p] 此刻（记录、动作表、真实槽位都深拷贝）
static func open(p: P07GardenerSeedPractice, trip: String = "t1") -> Dictionary:
	return {"v": VERSION, "trip": trip, "rev": 0, "base": snap(p), "rows": [], "redo": [], "done": {}, "undone": {},
		"from_old": false}


static func snap(p: P07GardenerSeedPractice) -> Dictionary:
	return {"record": p.record.duplicate(true), "acts": p.acts.duplicate(true), "faithless": p.faithless}


## 写后记录摘要（键排序的整份记录）
static func digest(rec: Dictionary) -> String:
	return JSON.stringify(rec, "", true).sha256_text()


## 当时的资格：{off（被拿掉的被动牌）, effective（有效持牌）, keys {key: {on, reason}}}
static func eligibility(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var keys := {}
	for key in Mod21Keys.ORDER:
		keys[String(key)] = {"on": cfg.on(key), "reason": String(cfg.reasons.get(key, ""))}
	return {"off": Array(cfg.off_cards()), "effective": cfg.filter(p.held()), "keys": keys}


static func row_id(st: Dictionary, ch: int, n: int) -> String:
	return "%s:%d:%d:%d" % [String(st["trip"]), ch, int(st["rev"]), n]


## 记录与本簿对得上：真实动作表 = 起点动作表 + 每行动作
static func covers(p: P07GardenerSeedPractice, st: Dictionary) -> bool:
	var want: Array = (st["base"]["acts"] as Array).duplicate(true)
	for r in st["rows"]:
		want.append((r as Dictionary)["act"])
	return JSON.stringify(P.ints(want)) == JSON.stringify(P.ints(p.acts))


## 在 [param w]（隔离件）上按 [param row] 当时的资格重做一行；原演练答 ok 且写后摘要相同才算成
static func apply(w: P07GardenerSeedPractice, row: Dictionary) -> String:
	var off: Array = row["elig"]["off"]
	var tmp := P07GardenerSeedPractice.new()
	tmp.faithless = w.faithless
	tmp.picks = w.picks.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	tmp.record = w.record
	tmp.acts = w.acts
	var why := tmp.replay(P.ints(row["act"]))
	w.record = tmp.record
	w.acts = tmp.acts
	if why != String(row["why"]):
		return "mod80:diverged"
	if digest(w.record) != String(row["after"]):
		return "mod80:diverged"
	return ""


## 从起点按前 [param upto] 行重建的隔离件（真实槽位 = [param p] 的）；{why, w}
static func rebuild(p: P07GardenerSeedPractice, st: Dictionary, upto: int) -> Dictionary:
	var w := P07GardenerSeedPractice.new()
	var b: Dictionary = st["base"]
	w.faithless = bool(b.get("faithless", p.faithless))
	w.picks = p.picks.duplicate(true)
	w.record = P.ints((b["record"] as Dictionary).duplicate(true))
	w.acts = P.ints((b["acts"] as Array).duplicate(true))
	var rows: Array = st["rows"]
	for i in upto:
		var why := apply(w, rows[i])
		if why != "":
			return {"why": why, "w": null, "at": i}
	return {"why": "", "w": w, "at": upto}
