## KIT-01（docs/plans/2026-12-15-faction-kits.md「隔热餐套」「封蜡秤」）：两件器具的局内额度与记价。
##
## - 隔热餐套：吃下一份紧挨着餐套的食物时，它按步数算的正向效果多几步（不重复即时回复）。蓝 +1 一次、紫 +2 一次、
##   金 +2 两次且两份食物不同。几只餐套同时挨着取最高档；额度按名字算一局，卸下、换同名都不重发已用的。
## - 封蜡秤（设计线程 12-23 改版，卡片 PR #3046）：在一家店给一件本局拾取的普通商货封蜡记价；带到另一家店卖出时，
##   按记下的价加 10% / 15% / 20%（蓝 / 紫 / 金），每件最多多 20 金，成交后补进钱包，卖出就销记。蓝、紫一局封一件，金两件。
##   只能封本局拾取的（开局带入、店里买来的、配发的不能封）；同一家店不加价；同一件买回再卖、反复进出、存读都只加一次。
##   本图只有一家店时不掉落、不上架，已带着的悬停写「本图只有一家店」。
## 读价只用 [method ShopSession.sell_price_of]，不改报价算法。进度跟这一局的存档走（`modules.kits`）
## KIT-02 的四件（测距轮、足印拓板、分光镜、抄经夹）在 [KitTools]，由这里持有、接线、存读。
class_name KitModule
extends RunModule

const ID := &"kits"
const SLEEVE := "insulated_sleeve"
const SEAL := "seal_scale"
## 档位 → [每次多几步, 一局几次]
const SLEEVE_TIERS := {2: [1, 1], 3: [2, 1], 4: [2, 2]}
## 档位 → [一局能封几件, 加价百分比]
const SEAL_TIERS := {2: [1, 10], 3: [1, 15], 4: [2, 20]}
## 每件最多多几金
const SEAL_CAP := 20
## 能封的来源：本局拾取的（搜到、敌人掉的、重访、地上捡的）。开局带入、店里买来的、仓库取的、配发的都不行
const SEAL_FROM := ["search", "loot", "revisit", "found"]

## 餐套已延长过的食物 id（按顺序，一条一次）
var sleeve_used: Array[String] = []
## 封蜡秤记下的：uid（字符串）→ {"node": 店所在点, "price": 那家的卖价, "def": 道具 id}
var seals: Dictionary = {}
## 一局记过几件（卖掉、作废都不退）
var seals_made: int = 0
## 补过的加价合计（对账用）
var seal_paid: int = 0
## 加过价的 uid（同一件只加一次）
var seal_done: Array[String] = []
## KIT-02 四件器具的账
var tools := KitTools.new()
var _wired_events: NodeEvents = null


static func of(run: RunState) -> KitModule:
	return run.module(ID) as KitModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	tools.bind(run)
	if run.items != null:
		run.items.set_run_hidden((seal_ids(run.items) if shop_count(run.map) <= 1 else []) + tools.hidden_ids(run.items))
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	if run.events != null and _wired_events != run.events:
		_wired_events = run.events
		run.events.shop_opened.connect(_on_shop_opened)
		run.events.battle_finished.connect(_on_battle)


func to_dict() -> Dictionary:
	return {"sleeve_used": sleeve_used.duplicate(), "seals": seals.duplicate(true), "seals_made": seals_made, "seal_paid": seal_paid, "seal_done": seal_done.duplicate(), "tools": tools.to_dict()}


func restore(d: Dictionary) -> void:
	sleeve_used.clear()
	for s in d.get("sleeve_used", []):
		sleeve_used.append(String(s))
	seals = (d.get("seals", {}) as Dictionary).duplicate(true)
	seals_made = int(d.get("seals_made", 0))
	seal_paid = int(d.get("seal_paid", 0))
	seal_done.clear()
	for s in d.get("seal_done", []):
		seal_done.append(String(s))
	tools.restore(d.get("tools", {}) as Dictionary)


func dispose() -> void:
	if _wired_events != null and _wired_events.shop_opened.is_connected(_on_shop_opened):
		_wired_events.shop_opened.disconnect(_on_shop_opened)
	if _wired_events != null and _wired_events.battle_finished.is_connected(_on_battle):
		_wired_events.battle_finished.disconnect(_on_battle)
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	_wired_events = null
	if _run != null and _run.items != null:
		_run.items.set_run_hidden([])
	super()


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if not paused and _run != null:
		tools.on_moved(intent, _run.travel.last_fresh)


func _on_battle(node: MapNode, _result: BattleResult, won: bool) -> void:
	tools.on_battle(node, won)


## 这件是哪种器具（"insulated_sleeve" / "seal_scale" / KIT-02 的四种 / ""）
static func kind_of(def: ItemDef) -> String:
	if def == null:
		return ""
	var s := String(def.id)
	if s.begins_with(SLEEVE):
		return SLEEVE
	if s.begins_with(SEAL):
		return SEAL
	return KitTools.kind_of(def)


#region 隔热餐套
## 紧挨着 [param food] 的餐套里最高的档（没有 = 0）
static func sleeve_tier_near(board: GridInventory, food: ItemInstance) -> int:
	var best := 0
	for uid in neighbors_of(board, food):
		var it := board.get_item(uid)
		if it != null and kind_of(it.def) == SLEEVE and SLEEVE_TIERS.has(it.def.rarity):
			best = maxi(best, it.def.rarity)
	return best


## 和 [param inst] 有边相邻的其他物品 uid（去重）
static func neighbors_of(board: GridInventory, inst: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	if board == null or inst == null or not board.has_item(inst.uid):
		return out
	var mine := {}
	for c in inst.cells():
		mine[inst.origin + c] = true
	for c in mine:
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if mine.has(n):
				continue
			var uid := board.cell_uid(n)
			if uid > GridInventory.EMPTY_UID and uid != inst.uid and not out.has(uid):
				out.append(uid)
	for uid in RuleBreakers.peers(board, inst.uid):     # UNIQUE-01：搭桥镜连上的也算挨着
		if not out.has(uid):
			out.append(uid)
	return out


## 这一份饱食是不是「正向」：有按步数算的效果，没有负数
static func positive(food: FoodModule, entry: Dictionary) -> bool:
	if food == null:
		return false
	var any := false
	for v in food.stats_of(entry).values():
		if float(v) < 0.0:
			return false
		any = any or float(v) > 0.0
	for v in food.axes_of(entry).values():
		if int(v) < 0:
			return false
		any = any or int(v) > 0
	var regen := food.fruit_regen_of(entry)
	return any or regen.x > 0.0 or regen.y > 0.0


## 吃之前问一句：这一份要多几步（0 = 不加）。加了就记下额度。由 [method FoodModule.eat] 在拿走食物前调用
func sleeve_extra(food: FoodModule, inst: ItemInstance, entry: Dictionary) -> int:
	if paused or _run == null or inst == null:
		return 0
	var tier := sleeve_tier_near(_run.board, inst)
	if tier == 0 or not positive(food, entry):
		return 0
	var row: Array = SLEEVE_TIERS[tier]
	var id_ := String(inst.def.id)
	if sleeve_used.size() >= int(row[1]):
		return 0
	if tier == 4 and sleeve_used.has(id_):
		return 0     # 金档：两份不同的食物
	sleeve_used.append(id_)
	return int(row[0])
#endregion


#region 封蜡秤
## 棋盘上最高档的封蜡秤（没有 = 0）
func seal_tier() -> int:
	var best := 0
	if _run == null or _run.board == null:
		return best
	for it in _run.board.items():
		var inst := it as ItemInstance
		if kind_of(inst.def) == SEAL and SEAL_TIERS.has(inst.def.rarity):
			best = maxi(best, inst.def.rarity)
	return best


## 在当前这家店给 [param inst] 记价，为什么不行（空串 = 可以）
func seal_why(inst: ItemInstance) -> String:
	if paused or _run == null:
		return "kit.seal_off"
	var shop := _run.events.current_shop if _run.events != null else null
	if shop == null:
		return "kit.seal_no_shop"
	var tier := seal_tier()
	if tier == 0:
		return "kit.seal_no_scale"
	if inst == null or inst.def == null or not _run.board.has_item(inst.uid) or kind_of(inst.def) != "":
		return "kit.seal_bad_item"
	if not SEAL_FROM.has(String((_run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))):
		return "kit.seal_not_found"
	if seals.has(str(inst.uid)) or seal_done.has(str(inst.uid)):
		return "kit.seal_already"
	var field := FieldBagModule.of(_run)
	if field != null and field.is_bundled(inst):
		return "kit.seal_bundled"     # BAG-FIELD-01：成对卖和封蜡不叠在同一件上
	if seals_made >= int(SEAL_TIERS[tier][0]):
		return "kit.seal_used_up"
	if shop.sell_price_of(inst.def, inst) <= 0:
		return "kit.seal_bad_item"
	return ""


## 记价：按这家店的普通卖价。返回成没成
func seal(inst: ItemInstance) -> bool:
	if seal_why(inst) != "":
		return false
	var shop := _run.events.current_shop
	seals[str(inst.uid)] = {"node": shop.node.id if shop.node != null else -1, "price": shop.sell_price_of(inst.def, inst), "def": String(inst.def.id), "pct": int(SEAL_TIERS[seal_tier()][1])}
	seals_made += 1
	return true


## 这件记过的价（没记 = 空）
func seal_of(inst: ItemInstance) -> Dictionary:
	return seals.get(str(inst.uid), {}) if inst != null else {}


## 在 [param node_id] 那家卖掉 [param inst] 要加多少（同一家、没记、加过的都 = 0）：记下的价 × 封蜡时的档位百分比，向下取整，最多 [constant SEAL_CAP]
func seal_bonus(inst: ItemInstance, node_id: int) -> int:
	var rec := seal_of(inst)
	if rec.is_empty() or int(rec.get("node", -1)) == node_id or seal_done.has(str(inst.uid)) or seal_tier() == 0:
		return 0     # 卸下封蜡秤就不加（器具通则：卸下停止效果）
	return mini(SEAL_CAP, floori(int(rec.get("price", 0)) * int(rec.get("pct", 10)) / 100.0))


## 本图有几家店（只有一家时封蜡秤没地方比，不掉落、不上架）
static func shop_count(map: MapGraph) -> int:
	var n := 0
	if map == null:
		return n
	for node in map.nodes.values():
		if (node as MapNode).type == &"shop":
			n += 1
	return n


## 道具库里所有封蜡秤的 id
static func seal_ids(items: ItemDatabase) -> Array:
	return items.ids_where(func(d: ItemDef) -> bool: return kind_of(d) == SEAL) if items != null else []


## 店里要不要给这件列「封蜡记价」：开着店、棋盘上有封蜡秤、这件不是器具本身（能不能封另由 [method seal_why] 说）
func seal_offered(inst: ItemInstance) -> bool:
	return not paused and _run != null and _run.events != null and _run.events.current_shop != null \
		and inst != null and kind_of(inst.def) == "" and seal_tier() > 0


## 悬停多写的一句（空 = 不说）：封蜡秤在只有一家店的图上；封了价的货写记下的价
func tip_line(inst: ItemInstance) -> String:
	if _run == null or inst == null or inst.def == null:
		return ""
	if kind_of(inst.def) == SEAL and shop_count(_run.map) <= 1:
		return TipTone.tell(UiText.t("kit.seal_one_shop"), false)
	var rec := seal_of(inst)
	if not rec.is_empty():
		return UiText.t("kit.sealed_at") % int(rec.get("price", 0))
	return tools.tip_line(inst)


func _on_shop_opened(node: MapNode, session: ShopSession) -> void:
	if session == null or node == null:
		return
	if not session.dealt.is_connected(_on_dealt):
		session.dealt.connect(_on_dealt.bind(node.id))


func _on_dealt(_got: Array, gave: Array, _paid: int, _change: int, node_id: int) -> void:
	for item: ItemInstance in gave:
		var key := str(item.uid)
		if not seals.has(key):
			continue
		var bonus := seal_bonus(item, node_id)
		if bonus > 0 and _run.wallet != null:
			seal_paid += _run.wallet.earn(bonus, &"seal_scale")
		seal_done.append(key)     # 封过的这件一局只用一次：卖了（哪家都算）就不能再封
		seals.erase(key)     # 卖出就销记（同一家卖掉也销）
#endregion
