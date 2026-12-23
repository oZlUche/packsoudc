## ROLE-COLLECTOR-01 收藏家【巡展】与【闭展】（docs/plans/2026-12-19-collector.md、2026-12-19-collector-vault.md）。
##
## 展示柜（[member ItemDef.bag_exhibit]）里的真实物品是展品：停用（[Showcase]），但按总价生钱。
## - 巡展：发起移动时锁定柜内估值 V 与组合加成；每实际抵达一个节点（含途经点）发 V × 4% 金币、V × 0.4% 经验，
##   不足 1 的部分留作余数，跟着存档。猎手挂起的进点只在真正进去时发一次，取消不发。
## - 闭展：成功撤离时柜内展品交给收藏家，按交付总值的一半折成营地金币；钱包按五五分账，奇数多的 1 金归玩家。
##   战败按现行规则返还（本卡裁定，不启用战败分账）。
## 算法核过 `codex/cloud-91-collector-codex` fb64d2fd8（余数跨步结转、奇数归玩家、拍卖向下取整），换成整数分母写。
extends RefCounted

const CHARACTER := &"collector"
const CASE := &"display_case"
## RunState 上的存档键
const KEY := "exhibit"
## 每步金币 = V × 4% ×（1 + 金币加成%）→ V × 4 ×（100 + 加成）/ 10000
const GOLD_DENOM := 10000
## 每步经验 = V × 0.4% ×（1 + 经验加成%）→ V × 4 ×（100 + 加成）/ 100000
const XP_DENOM := 100000
const RATE := 4

## 基础三条组合（巡展表前三行）：按标签计件，同一件可以跨组合，每条最多亮一次
const RECIPES := [
	{"id": "crafted", "need": {&"crafted": 3}, "gold": 15, "xp": 0},
	{"id": "material", "need": {&"material": 2}, "gold": 0, "xp": 15},
	{"id": "weapon", "need": {&"weapon": 2}, "gold": 10, "xp": 10},
	# COLLECTOR-07：后五条要牌。card / at = 哪张牌选到第几级才开（【策展手册】三级、【巡回展览】两级）
	{"id": "armory", "need": {&"weapon": 1, &"shield": 1}, "gold": 20, "xp": 0, "card": "handbook", "at": 1},
	{"id": "workshop", "need": {&"component": 2, &"crafted": 1}, "gold": 15, "xp": 15, "card": "handbook", "at": 2},
	{"id": "nature", "need": {&"nature": 3}, "gold": 0, "xp": 30, "card": "handbook", "at": 3},
	{"id": "voyage", "need": {&"supply": 1, &"material": 2}, "gold": 20, "xp": 0, "card": "tour", "at": 1},
	{"id": "quarry", "need": {&"beast_part": 2}, "gold": 15, "xp": 10, "card": "tour", "at": 2},
]
const RECIPE_NAMES := {
	"crafted": {"zh": "工艺展", "en": "Craft Show"},
	"material": {"zh": "原料展", "en": "Raw Goods Show"},
	"weapon": {"zh": "兵器展", "en": "Arms Show"},
	"armory": {"zh": "武备展", "en": "Armory Show"},
	"workshop": {"zh": "百工展", "en": "Workshop Show"},
	"nature": {"zh": "自然展", "en": "Nature Show"},
	"voyage": {"zh": "远行展", "en": "Voyage Show"},
	"quarry": {"zh": "猎获展", "en": "Quarry Show"},
}


static func is_collector(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER


## 能当展品生钱、成功撤离时交付的：真实物品。借件、随身之物、委托物、金银（钱换来的）、包不算
static func eligible(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or inst.def.is_bag:
		return false
	return not inst.is_pinned() and not inst.is_issued() and not inst.state.has("role_loan") and not inst.def.is_commission() and not inst.def.is_bullion()


## 柜内展品（碰到展示柜的、能计价的），uid 升序
static func exhibits(board: GridInventory) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	var shown := Showcase.exhibits(board)
	var uids: Array = shown.keys()
	uids.sort()
	for uid in uids:
		var inst := board.get_item(int(uid))
		if eligible(inst):
			out.append(inst)
	return out


## 估一次柜子：{"value": V, "uids": [...], "combos": [配方 id], "gold_pct", "xp_pct"}。
## 要牌的组合按 [param run] 手上的牌开；不给 run 只算基础三条
static func appraise(board: GridInventory, run: RunState = null) -> Dictionary:
	var value := 0
	var uids: Array = []
	var counts := {}
	for inst in exhibits(board):
		value += ItemValue.of_instance(inst)     # 损坏照常折价；堆叠按实际数量；不乘背包倍率
		uids.append(inst.uid)
		for tag in inst.def.tags:
			counts[tag] = int(counts.get(tag, 0)) + 1     # 计件：一件就是一件，多格、堆叠都不多算
	var combos: Array = []
	var gold_pct := 0
	var xp_pct := 0
	for r in RECIPES:
		var ok := recipe_open(r, run)
		for tag in r.need:
			if int(counts.get(tag, 0)) < int(r.need[tag]):
				ok = false
				break
		if ok:
			combos.append(r.id)
			gold_pct += int(r.gold)
			xp_pct += int(r.xp)
	return {"value": value, "uids": uids, "combos": combos, "gold_pct": gold_pct, "xp_pct": xp_pct}


static func recipe_open(recipe: Dictionary, run: RunState) -> bool:
	if not recipe.has("card"):
		return true
	return run != null and preload("res://core/run/role_rules.gd").rank(run, String(recipe["card"])) >= int(recipe["at"])


## 余数（金、经验）
static func state_of(run: RunState) -> Dictionary:
	return run.exhibit if run != null else {}


## 一步的收益（不改余数）：{"gold", "xp", "gold_rem", "xp_rem"}
static func step(appraisal: Dictionary, gold_rem: int, xp_rem: int) -> Dictionary:
	var v := maxi(0, int(appraisal.get("value", 0)))
	var g := gold_rem + v * RATE * (100 + int(appraisal.get("gold_pct", 0)))
	var x := xp_rem + v * RATE * (100 + int(appraisal.get("xp_pct", 0)))
	@warning_ignore("integer_division")
	var out := {"gold": g / GOLD_DENOM, "xp": x / XP_DENOM, "gold_rem": g % GOLD_DENOM, "xp_rem": x % XP_DENOM}
	return out


## 箱盖读数：现在的估值、下一步实发多少、亮了哪几条
static func preview(run: RunState) -> Dictionary:
	if not is_collector(run):
		return {}
	var a := appraise(run.board, run)
	var st := state_of(run)
	var s := step(a, int(st.get("gold_rem", 0)), int(st.get("xp_rem", 0)))
	a["gold"] = s.gold
	a["xp"] = s.xp
	return a


## 发起移动：锁定柜内清单（之后挪物不影响这一趟）
static func lock(run: RunState) -> void:
	if not is_collector(run):
		return
	var a := appraise(run.board, run)
	run.exhibit["locked"] = {"value": a.value, "gold_pct": a.gold_pct, "xp_pct": a.xp_pct}


## 实际抵达：这一趟走过几个节点（终点 + 途经）就结几次。先入账，再轮到新节点的事
static func arrive(run: RunState, intent: MoveIntent) -> Dictionary:
	if not is_collector(run) or intent == null:
		return {}
	var locked: Dictionary = run.exhibit.get("locked", {})
	run.exhibit.erase("locked")
	var a: Dictionary = locked if not locked.is_empty() else appraise(run.board, run)
	var gold := 0
	var xp := 0
	var gold_rem := int(run.exhibit.get("gold_rem", 0))
	var xp_rem := int(run.exhibit.get("xp_rem", 0))
	for _i in 1 + intent.passes_through.size():
		var s := step(a, gold_rem, xp_rem)
		gold += int(s.gold)
		xp += int(s.xp)
		gold_rem = int(s.gold_rem)
		xp_rem = int(s.xp_rem)
	run.exhibit["gold_rem"] = gold_rem
	run.exhibit["xp_rem"] = xp_rem
	if gold > 0 and run.wallet != null:
		run.wallet.earn(gold, &"exhibit")
	var lv := LevelModule.of(run)
	if xp > 0 and lv != null:
		lv.gain(float(xp), &"exhibit")
	return {"gold": gold, "xp": xp}


## 闭展：成功撤离时交付的展品与拍卖款、钱包分账。[param balance] 是付完撤离费后的钱包
static func close_out(board: GridInventory, balance: int) -> Dictionary:
	var delivered: Array = []
	var total := 0
	for inst in exhibits(board):
		delivered.append(inst.uid)
		total += ItemValue.of_instance(inst)
	@warning_ignore("integer_division")
	var cut := maxi(0, balance) / 2     # 收藏家取整向下，奇数多出的 1 金归玩家
	@warning_ignore("integer_division")
	var auction := total / 2
	return {"delivered": delivered, "total": total, "auction": auction,
		"collector": cut, "player": maxi(0, balance) - cut}


static func recipe_name(id: String) -> String:
	return UiText.pick(RECIPE_NAMES.get(id, {"zh": id, "en": id}))
