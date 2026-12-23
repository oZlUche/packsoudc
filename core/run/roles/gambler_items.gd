## GAMBLER-03 押道具与两张专属牌的上限（docs/plans/2026-12-15-gambler.md「上限与专属牌」「道具逐件配奖」）。
## 押上的道具留在棋盘原处（[method ItemInstance.is_staked]）：占格计重照旧，不参战、不能卖、不能用、不能再押。
## 赢了原件解锁，每件从本图普通掉落里另配一件同稀有度的，落在地上；输了押上的全没。
extends RefCounted

const RAISE := &"card_gambler_raise"
const HIGH := &"card_gambler_high"
## 没有牌、加注、大赌局：金币基础、体力、道具件数、最高稀有度（0 白 1 绿 2 蓝 3 紫）、蓝及以上合计几件、紫几件
const TIERS := [
	{"coin": 30, "heart": 2, "item": 2, "top": 1, "blue": 0, "purple": 0},
	{"coin": 60, "heart": 3, "item": 3, "top": 2, "blue": 1, "purple": 0},
	{"coin": 100, "heart": 4, "item": 4, "top": 3, "blue": 2, "purple": 1},
]
const BLUE := 2
const PURPLE := 3
## 每趟最多赢几件紫的
const PURPLE_WINS := 1


## 现在按哪一档的上限：选了牌，下一手就按新的
static func limits(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return TIERS[0]
	return TIERS[2 if lv.count_of(HIGH) > 0 else (1 if lv.count_of(RAISE) > 0 else 0)]


#region 哪些能押
## 棋盘上的这一件为什么押不了；空 = 能押。代码用，界面写 `bet.item_<原因>`
static func refuse(run: RunState, st: Dictionary, inst: ItemInstance, prizes: Dictionary = {}) -> String:
	if inst == null or inst.def == null or inst.def.is_bag:
		return "kept"
	var d := inst.def
	if d.is_unique() or d.is_ticket() or d.is_token() or d.is_commission() or d.is_keepsake() or d.is_signature() or d.is_bullion() or d.is_sealed():
		return "kept"
	if inst.is_issued() or inst.is_pinned() or inst.is_locked_by_player() or run.board.keeps(inst.uid) or inst.state.has("role_loan") or d.id == &"scrap_launcher":
		return "kept"
	var r := inst.rarity()
	if r > int(limits(run)["top"]):
		return "tier"
	if r == PURPLE and int(st.get("purple_won", 0)) >= PURPLE_WINS:
		return "purple_done"
	if not prizes.has(r):
		prizes[r] = not pool(run, r)[0].is_empty()
	return "" if prizes[r] else "no_prize"


## 棋盘上能押的（按编号）
static func open_items(run: RunState, st: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var prizes := {}
	for inst: ItemInstance in run.board.items():
		if refuse(run, st, inst, prizes) == "":
			out.append(inst.uid)
	out.sort()
	return out


## 这几件能不能一起押；空 = 能
static func check(run: RunState, st: Dictionary, uids: Array) -> String:
	var top := limits(run)
	if uids.is_empty() or uids.size() > int(top["item"]):
		return "count"
	var seen := {}
	var blue := 0
	var purple := 0
	for uid: int in uids:
		var inst := run.board.get_item(uid)
		var why := refuse(run, st, inst)
		if seen.has(uid) or why != "":
			return "kept" if why == "" else why
		seen[uid] = true
		blue += 1 if inst.rarity() >= BLUE else 0
		purple += 1 if inst.rarity() == PURPLE else 0
	if purple > int(top["purple"]):
		return "purple"
	return "blue" if blue > int(top["blue"]) else ""
#endregion


#region 押上、解锁
static func uids_of(h: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for row: Array in h.get("items", []):
		out.append(int(row[0]))
	return out


## 押上，返回记进账里的 `[[编号, 稀有度]…]`
static func lock(run: RunState, uids: Array) -> Array:
	var rows: Array = []
	for uid: int in uids:
		var inst := run.board.get_item(uid)
		inst.set_staked(true)
		rows.append([uid, inst.rarity()])
	run.board.touch()
	return rows


static func unlock(run: RunState, h: Dictionary) -> void:
	for uid in uids_of(h):
		var inst := run.board.get_item(uid)
		if inst != null:
			inst.set_staked(false)
	run.board.touch()


## 押上的有没有哪件已经不在棋盘上了（被剧情拿走、毁掉）：这一手作废
static func missing(run: RunState, h: Dictionary) -> bool:
	return uids_of(h).any(func(uid: int) -> bool: return not run.board.has_item(uid))


## 输了：押上的全拿走
static func take(run: RunState, h: Dictionary) -> void:
	run.board.begin_batch()
	for uid in uids_of(h):
		run.board.remove(uid)
	run.board.end_batch()
#endregion


#region 奖品
## 本图普通搜索掉得出来的、正好这一档的：`[候选, 权重]`
static func pool(run: RunState, rarity: int) -> Array:
	var ids: Array[StringName] = []
	var weights: Array[float] = []
	var rules: SearchRules = run.node_rules.search if run.node_rules != null else null
	if rules == null or run.items == null:
		return [ids, weights]
	var all := SearchSession.candidates(rules, run.items)
	var here := run.current_node()
	var w := SearchSession.item_weights(all, rules, run.items, 0.0, 0, here.produce if here != null else {})
	for i in all.size():
		if w[i] > 0.0 and run.items.get_def(all[i]).rarity == rarity:
			ids.append(all[i])
			weights.append(w[i])
	return [ids, weights]


## 赢了：每件各抽一件新的，落在地上（[param last] = 这一局就此结束，地上的带不走，先往背包里放）。返回奖品 `[{"uid", "id"}…]`
static func award(run: RunState, st: Dictionary, h: Dictionary, last: bool) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, "gambler_prize", int(h["id"])])
	for row: Array in h.get("items", []):
		var got := pool(run, int(row[1]))
		if got[0].is_empty():
			continue
		var at := MapRng.pick_index(got[1], rng)
		var prize := ItemInstance.create(run.items.get_def(got[0][maxi(0, at)]))
		if not (last and run.board.try_add(prize)) and not run.storage.insert(prize):
			continue
		run.record_source(prize, "bet")
		if int(row[1]) == PURPLE:
			st["purple_won"] = int(st.get("purple_won", 0)) + 1
		out.append({"uid": prize.uid, "id": String(prize.def.id)})
	return out
#endregion


#region 两张牌什么时候出现
## 【加注】：真正结过 3 手，至少两种玩法。【大赌局】：选过加注，结过 6 手，图上有的玩法各结过一次
static func raise_ready(done: Dictionary) -> bool:
	return _hands(done) >= 3 and done.size() >= 2


static func high_ready(done: Dictionary, kinds: Array, raised: bool) -> bool:
	return raised and _hands(done) >= 6 and kinds.all(func(g: String) -> bool: return done.has(g))


static func _hands(done: Dictionary) -> int:
	var n := 0
	for g: String in done:
		n += int(done[g])
	return n
#endregion
