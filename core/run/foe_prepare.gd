## HUNTER-02：敌人的本事里要看玩家才知道的数，按此刻的背包填进 [CombatantSpec]。
## 战前敌情和开战那一下走同一个函数，写的就是打的；挪动或放下东西再问一次就是新数
class_name FoePrepare
extends RefCounted


static func apply(run: RunState, foe: CombatantSpec) -> void:
	if run == null or foe == null:
		return
	foe.taken_by_type = RainSnow.taken(Weather.now(run))     # RAIN-SNOW-02：玩家那份在 [method RunState.compile_player]
	match foe.trick:
		&"cold_bite":
			var cold := ChillModule.of(run)
			foe.trick_value = cold.opening_stacks() if cold != null else 0
		&"cargo_weight":
			foe.trick_value = CargoWeight.percent_of(material_count(run.battle_board()))
		&"root_drink":     # MAP06-C
			foe.trick_value = run.hooks.root_cells()
		&"ballast_load":     # MAP07-B
			var board := run.battle_board()
			var top := heaviest(board)
			foe.trick_value = ItemWeight.of_in(top, board) if top != null else 0
			foe.trick_names.assign([Names.of_item(top)] if top != null else [])
		&"coin_grab":
			foe.trick_value = mini(CoinGrab.CAP, run.wallet.balance) if run.wallet != null else 0
		&"cage_song":
			foe.trick_names = noisy_names(run.battle_board(), run.compile_player(true))
		&"loop_snare":     # HUNTER-03
			var hardest := strongest_uid(run.battle_board(), run.compile_player(true))
			foe.trick_uids.assign([hardest] if hardest > 0 else [])
			foe.trick_names.assign([Names.of_item(run.battle_board().get_item(hardest))] if hardest > 0 else [])
		&"hollow_pack":
			foe.trick_value = HollowPack.bonus_of(run.battle_board().free_cell_count())
		&"nest_rob":     # ELITE-04
			foe.trick_names = healing_names(run.battle_board(), run.compile_player(true))
		&"rope_cut":
			foe.trick_uids = bottom_uids(run.battle_board(), run.compile_player(true))
			foe.trick_names.clear()
			for uid in foe.trick_uids:
				foe.trick_names.append(Names.of_item(run.battle_board().get_item(uid)))
		&"anchor_drop":     # MAP07-D：船歪了以后，占格最多的那一列
			var hull := HullModule.of(run)
			var board := run.battle_board()
			foe.trick_value = AnchorDrop.column_of(board, hull.low() if hull != null else BoardSlide.FLAT)
			foe.trick_uids = AnchorDrop.weapons_on(board, run.compile_player(true), foe.trick_value)
			foe.trick_names.clear()
			for uid in foe.trick_uids:
				foe.trick_names.append(Names.of_item(board.get_item(uid)))
		BagCatalog.ID:     # RUINS-BOSS-03
			BagCatalog.mark(foe, run.battle_board())
		&"seed_spit":     # FOE-NEW-01
			foe.trick_uids = SeedSpit.weapons_of(run.battle_board(), run.compile_player(true))
		&"net_throw":     # FOE-NEW-01：战前写的是头一网
			var nets := NetThrow.plan(run.battle_board(), run.compile_player(true))
			foe.trick_uids.clear()
			foe.trick_rows.clear()
			foe.trick_names.clear()
			for i in nets.size():
				for uid: int in nets[i]:
					foe.trick_uids.append(uid)
					foe.trick_rows.append(i)
					if i == 0:
						foe.trick_names.append(Names.of_item(run.battle_board().get_item(uid)))
		&"lamp_sweep":     # MINE-BOSS-03
			LampSweep.aim(foe, run.battle_board(), run.compile_player(true))
		&"ring_count":     # WOOD-BOSS-03
			RingCount.aim(foe, run.compile_player(true))
		&"hull_choir":     # HULK-BOSS-03
			var tilt := HullModule.of(run)
			HullChoir.aim(foe, run.battle_board(), run.compile_player(true), tilt.low() if tilt != null else BoardSlide.FLAT)
		&"tide_rise":
			var wet := TideRise.reach(run.battle_board(), run.compile_player(true))
			var order: Array = wet.keys()
			order.sort_custom(func(a: int, b: int) -> bool: return wet[a] < wet[b] or (wet[a] == wet[b] and a < b))
			foe.trick_uids.assign(order)
			foe.trick_rows.clear()
			foe.trick_names.clear()
			for uid: int in order:
				foe.trick_rows.append(int(wet[uid]))
				foe.trick_names.append(Names.of_item(run.battle_board().get_item(uid)))


const SNATCHED := &"snatched"


## RUINS-FOE-01：分出胜负时动钱包 —— 赢了摸走的全还（等于没动）、另加几金；没赢就没了
static func settle_coins(wallet: Wallet, foe: CombatantSpec, result: BattleResult, won: bool) -> void:
	if wallet == null or foe.trick != &"coin_grab":
		return
	if won:
		wallet.earn(CoinGrab.TIP, SNATCHED)
	else:
		wallet.spend(mini(wallet.balance, CoinGrab.total_of(result)), SNATCHED)


## 背包里最重的一件（包和搬货器具不算；一样重取先放进来的）；没有带重量的东西返回 null
static func heaviest(board: GridInventory) -> ItemInstance:
	var best: ItemInstance = null
	var most := 0
	for raw in (board.items() if board != null else []):
		var item := raw as ItemInstance
		var w := ItemWeight.of_in(item, board)
		if w > most or (w == most and best != null and item.uid < best.uid):
			best = item
			most = w
	return best


## 伤害最高、会自己出手的那把武器（没有 = 0）；一样高取最靠上、再取最靠左的
static func strongest_uid(board: GridInventory, me: CombatantSpec) -> int:
	var best := 0
	var most := -1
	var at := Vector2i.ZERO
	for it in (me.items if me != null and board != null else []):
		if not it.tags.has(&"weapon") or not it.is_active() or it.stopped or not board.has_item(it.source_uid):
			continue
		var damage := it.stats.total_of(BattleStats.DAMAGE, 0) if it.stats != null else 0
		var top := BranchSnare._top_left(board.get_item(it.source_uid))
		if damage > most or (damage == most and (top.y < at.y or (top.y == at.y and top.x < at.x))):
			best = it.source_uid
			most = damage
			at = top
	return best


## 身上几件材料：背包里标着材料的，一件算一件（包不算）
static func material_count(board: GridInventory) -> int:
	var n := 0
	for raw in (board.items() if board != null else []):
		var item := raw as ItemInstance
		if item.def != null and not board.acts_as_bag(item.def) and item.def.has_tag(&"material"):
			n += 1
	return n


## 会发动的非武器道具叫什么（同名只写一次），从上到下、从左到右
static func noisy_names(board: GridInventory, me: CombatantSpec) -> Array[String]:
	return _names_where(board, me, func(it: CompiledItem, item: ItemInstance) -> bool: return not it.rules.is_empty() and not item.def.has_tag(&"weapon"))


## ELITE-04：会给自己回血的道具叫什么，写法同上
static func healing_names(board: GridInventory, me: CombatantSpec) -> Array[String]:
	return _names_where(board, me, func(it: CompiledItem, _item: ItemInstance) -> bool: return NestRob.heals(it))


static func _names_where(board: GridInventory, me: CombatantSpec, want: Callable) -> Array[String]:
	var hits: Array[ItemInstance] = []
	for it in (me.items if me != null else []):
		var item := board.get_item(it.source_uid) if board != null else null
		if item != null and want.call(it, item):
			hits.append(item)
	hits.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid if a.origin == b.origin else (a.origin.x < b.origin.x if a.origin.y == b.origin.y else a.origin.y < b.origin.y))
	var out: Array[String] = []
	for item in hits:
		var n := Names.of_item(item)
		if not out.has(n):
			out.append(n)
	return out


## 棋盘上有东西的最下面那一行，占着它、又停得下来的那几件（有出手或触发的规则的）；包不算东西。从左到右
static func bottom_uids(board: GridInventory, me: CombatantSpec) -> Array[int]:
	var row := -1
	var at := {}
	for raw in (board.items() if board != null else []):
		var item := raw as ItemInstance
		if item.def == null or board.acts_as_bag(item.def) or not item.def.haul.is_empty() or item.is_benched() or Showcase.shown(board, item):
			continue
		for c in item.cells():
			var p := item.origin + c
			if p.y > row:
				row = p.y
				at.clear()
			if p.y == row:
				at[item.uid] = mini(int(at.get(item.uid, p.x)), p.x)
	var out: Array[int] = []
	for uid: int in at:
		var it := me.item_of(uid) if me != null else null
		if it != null and not it.rules.is_empty():
			out.append(uid)
	out.sort_custom(func(a: int, b: int) -> bool: return at[a] < at[b])
	return out
