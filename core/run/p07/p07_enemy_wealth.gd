class_name P07EnemyWealth
extends RefCounted
## P07-L1-14 敌人身家（docs/collaboration/推进/发布/P07-L1-14.md，设计 docs/plans/2026-12-16-andreus-wealth.md 第 1 节）。
##
## 走到战点之前看懂这一战值多少钱（卡面的说法在字库外，界面暂写「敌人身家」，交 Codex 定）：一个只读查询，从公开敌情算出收益行，三态 ——
## - 隐藏 [constant HIDDEN]：没有敌人、敌情没揭示、点已经用过（打赢了 / 只剩地面物）。什么都不给，连空行也不给
## - 仅基础 [constant BASE]：敌人看得见，但到手前修正还会变（大地【万象】：路上或这个点会多一种没见过的点）：只给基础额
## - 可预计 [constant EXPECTED]：修正已定：基础 → 军功后 → 钱包加成后，两次各自取整（同 [method NodeEvents._pay_battle_reward] 与 [method Wallet.earn]）
## 基础额 = [method NodeEvents.ransom_price] 取倍数 1（同一份强度、深度、难度；求饶价也从基础算：30 × 3 = 90，不是 40 × 3）。
## 不发钱、不写钱包、不动时钟与随机流、不建物品。候选开关（[member GameSettings.earth_trial]）关着时地图照旧。

const HIDDEN := &"hidden"
const BASE := &"base"
const EXPECTED := &"expected"

const TEXT := {
	"wealth": {"zh": "敌人身家　%s", "en": "Foe's wealth: %s"},
	"expect": {"zh": "　预计到手 %s", "en": " · Expected: %s"},
	"chain": {"zh": "基础 %d → 军功后 %d → 钱包加成后 %d", "en": "Base %d → after merit %d → after purse bonus %d"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 这一点的收益行：`{state, base, merit, wallet, mult, pct}`（金币都是整数；隐藏时数都是 0）。
## [param path] = 走过去的路（[method MapScreen.preview_path]，含终点），用来判断大地【万象】到手前会不会变；空 = 只看这个点
static func of(run: RunState, node_id: int, path: Array = []) -> Dictionary:
	var out := {"state": HIDDEN, "base": 0, "merit": 0, "wallet": 0, "mult": 1.0, "pct": 0.0}
	if run == null or run.map == null or not run.map.has_node(node_id) or run.economy == null:
		return out
	var node := run.map.get_node(node_id)
	if NodeTooltip.category_of(node) != "battle" or not EnemyKit.has_enemy(node.content) or not run.intel_visible(node_id):
		return out
	var base := base_of(run, node)
	var mult := run.hooks.run_context().battle_reward_mult
	var pct := 0.0
	if run.wallet != null and run.wallet.bonus_pct.is_valid():
		pct = maxf(0.0, float(run.wallet.bonus_pct.call(&"battle")))
	var merit := int(roundf(float(base) * mult))     # 同 NodeEvents._pay_battle_reward
	var wallet := roundi(merit * (1.0 + pct / 100.0)) if merit > 0 and pct > 0.0 else merit     # 同 Wallet.earn
	out["base"] = base
	out["mult"] = mult
	out["pct"] = pct
	out["state"] = EXPECTED if settled(run, node_id, path) else BASE
	if out["state"] == EXPECTED:
		out["merit"] = merit
		out["wallet"] = wallet
	return out


## 基础额：打赢那一下 [NodeEvents] 用的同一份（强度、这个点的深度、章节难度）
static func base_of(run: RunState, node: MapNode) -> int:
	if run.events != null and run.events.economy != null:
		return run.events.ransom_price(node, node.content, 1.0)
	var depth: float = EnemyPlacer.depths_of(run.map).get(node.id, 0.0)
	return run.economy.battle_reward(int(node.content.get("strength", 0)), depth, run.chapter.difficulty if run.chapter != null else 0)


## 修正到手前还会不会变：奉大地且有【万象】时，路上（含这个点）有没见过的点的类型 = 会变
static func settled(run: RunState, node_id: int, path: Array = []) -> bool:
	var lv := LevelModule.of(run)
	if lv == null or lv.god() != &"earth" or not lv.has_card(EarthHeavenPerk.MYRIAD):
		return true
	var seen: Variant = lv.god_state.get(EarthHeavenPerk.TYPES_KEY, [])
	var ids: Array = path.duplicate()
	if not ids.has(node_id):
		ids.append(node_id)
	for id in ids:
		if not run.map.has_node(int(id)):
			continue
		var kind := String(NodeEvents.effective_type(run.map.get_node(int(id))))
		if kind != "" and not (seen is Array and (seen as Array).has(kind)):
			return false
	return true


## 浮窗里的收益行（`[coin=N]` 由界面换成金币图）：隐藏 = 空串（不留空行）；仅基础 = 一行；可预计且有修正 = 「预计到手」+ 三个数一行
static func lines(w: Dictionary) -> String:
	if StringName(String(w.get("state", HIDDEN))) == HIDDEN:
		return ""
	var base := int(w["base"])
	var line := tx("wealth") % CoinShort.coin(base)
	if StringName(String(w["state"])) == EXPECTED and int(w["wallet"]) != base:
		line += tx("expect") % CoinShort.coin(int(w["wallet"]))
		line += "\n" + tx("chain") % [base, int(w["merit"]), int(w["wallet"])]
	return line


#region A2 · 钉住后的只读敌盘
## 浮窗含边框的目标宽度（[HoverTip] 的宽度上限）、棋盘区（左右各留 18）、每格上限与下限（设计稿起测值）
const TIP_W := 360.0
const BOX := Vector2(324.0, 216.0)
const MAX_CELL := 36.0
const MIN_CELL := 24.0


## 棋盘怎么摆：每格 = 两轴里较小的那个比例（不超过 [constant MAX_CELL]），居中；格子小于 [constant MIN_CELL] = 转侧栏（`side`）。
## 返回 `{cell, size, side}`（`size` = 格区像素）
## [param pad] = 外框每边占的宽（界面传棋盘外框的格子缩进）：框也算在棋盘区里
static func board_fit(cells: Vector2i, pad: float = 0.0) -> Dictionary:
	var cols := maxi(1, cells.x)
	var rows := maxi(1, cells.y)
	var room := BOX - Vector2.ONE * pad * 2.0
	var cell := minf(MAX_CELL, minf(room.x / cols, room.y / rows))
	return {"cell": cell, "size": Vector2(cell * cols, cell * rows) + Vector2.ONE * pad * 2.0, "side": cell < MIN_CELL}


## 侧栏里每格多大：按 [param width] 宽放下全部列，不小于 [constant MIN_CELL]、不大于 [constant MAX_CELL]（放不下就横向滚动）
static func side_cell(cells: Vector2i, width: float) -> float:
	return clampf(width / maxi(1, cells.x), MIN_CELL, MAX_CELL)


## 只读敌盘：只在收益行不隐藏时给（敌情看得见、敌人还在、没打过）。按节点内容现建一份棋盘（同战前屏），
## 建完把物品编号计数器还回去 —— 看一眼不改变之后的编号。拿不到 = null
static func board_of(run: RunState, node_id: int) -> GridInventory:
	if of(run, node_id)["state"] == HIDDEN or run.items == null:
		return null
	var saved := ItemInstance._next_uid
	var board := EnemyKit.board_of(run.map.get_node(node_id).content, run.items)
	ItemInstance._next_uid = saved
	return board


## 钉住的浮窗要不要重画：收益行、敌人内容、点的状态、敌情可见性合在一起（换装、加成、重选、敌人离开都会改它）
static func signature(run: RunState, node_id: int, path: Array = []) -> String:
	if run == null or run.map == null or not run.map.has_node(node_id):
		return ""
	var node := run.map.get_node(node_id)
	return JSON.stringify([of(run, node_id, path), node.state, node.type, node.content.get("enemy", ""), node.content.get("items", []), node.content.get("board", [])])
#endregion
