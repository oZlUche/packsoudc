## MOD-495：真实入口台架。真开一局（RunState.start，自由模式章节，标准模块含保险箱与倒计时），挂真实的 extract_default 事件，
## 从 NodeEvents.option_state 读「撤离」（ExtractOpen）与「托付」（EntrustReady）两项。台架只改一个点的类型、揭晓类型、收费与关门时刻，
## 往保险箱里放 1 格的道具、确认托付、暂停或恢复模块、让时钟走一步。
## 独立账只记自己设过的点内容、自己放进去的件数与模块开关，按「有效类型、收费、关门、托付开着」列预期，另算余位；
## 不调 entrust_at / extract_closed。剩几步（left）是倒计时本身的读数，作为输入照读。
class_name Mod495Bench
extends RefCounted

const EID := &"extract_default"

var cfg: Dictionary
var run: RunState = null
var node: MapNode = null
var safe: SafeModule = null
var i_ext := -1
var i_ent := -1
var filler: ItemDef = null
## 独立账：自己设的点内容
var own_type := ""
var own_resolved := ""
var own_fee := 0
var own_closes := -1
## 独立账：自己放进保险箱的 1 格件数、自己确认过的件数、模块暂停
var put_count := 0
var sealed_count := 0
var off := {"safe": false, "countdown": false}


static func make(raw: Variant = {}) -> Mod495Bench:
	var b := Mod495Bench.new()
	b.cfg = Mod495Keys.resolve(raw)
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	for s in range(1, 40):
		b.run = RunState.start(chapter, s, items, enemies)
		if b.run != null:
			break
	b.safe = SafeModule.of(b.run)
	for id in items.ids():
		var d := items.get_def(StringName(id))
		if d != null and not d.is_bag and d.cell_count() == 1:
			b.filler = d
			break
	var def: EventDef = b.run.events.def_by_id(EID)
	if def == null:     # 自由模式开局不预载事件表：按真实资源路径读进来
		def = load(ContentPaths.asset_file("events", String(EID)))
		b.run.events.event_defs[EID] = def
	for i in def.options.size():
		for c in (def.options[i] as EventOption).requires:
			if c is ExtractOpen:
				b.i_ext = i
			elif c is EntrustReady:
				b.i_ent = i
	var entry: int = b.run.map.entry_ids[0]
	b.node = b.run.map.get_node(int(b.run.map.neighbors(entry)[0]))
	b.shape("extract", "", 0, -1)
	return b


## 设这个点：原类型、揭晓类型（空 = 没揭晓）、收费、关门时刻（-1 = 不关）
func shape(type: String, resolved: String, fee: int, closes: int) -> void:
	node.type = StringName(type)
	for k in ["resolved_type", "fee", "closes_at"]:
		node.content.erase(k)
	if resolved != "":
		node.content["resolved_type"] = resolved
	if fee > 0:
		node.content["fee"] = fee
	if closes >= 0:
		node.content["closes_at"] = closes
	own_type = type
	own_resolved = resolved
	own_fee = fee
	own_closes = closes
	run.events.set_pending(node, run.events.def_by_id(EID), StringName(type))


## 倒计时还剩几步（倒计时本身的读数）
func left() -> int:
	var cd := CountdownModule.of(run)
	return cd.left() if cd != null else -1


func step(n: int = 1) -> void:
	run.travel.clock.spend(n)


func pause(mid: String, on: bool) -> bool:
	off[mid] = on
	return run.set_module_enabled(StringName(mid), not on)


## 往保险箱里放 n 件 1 格的；返回放进几件
func put(n: int) -> int:
	var got := 0
	for i in n:
		if safe.inventory.try_add(ItemInstance.create(filler)):
			got += 1
	put_count += got
	return got


func seal() -> bool:
	var ok := safe.lock()
	if ok:
		sealed_count = put_count
	return ok


func area() -> int:
	return safe.size.x * safe.size.y


## 宿主：两项资格与原因、两个钩子
func host() -> Dictionary:
	var se := run.events.option_state(i_ext)
	var sn := run.events.option_state(i_ent)
	return {"ext_ok": se.ok, "ext_why": se.why, "ent_ok": sn.ok, "ent_why": sn.why,
		"hook_entrust": run.hooks.entrust_open(node), "hook_closed": run.hooks.extract_closed(node)}


## 独立账：有效类型、收费、关门与托付开关列预期；余位 = 格数 − 自己放进的件数。明细关时为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var eff := own_resolved if own_resolved != "" else own_type
	var lf := left()
	var closed: bool = not off.countdown and lf >= 0 and own_closes >= 0 and lf <= own_closes
	var free: int = area() - put_count
	return {"eff": eff, "fee": own_fee, "closed": closed, "ext_ok": not closed,
		"ent_ok": not off.safe and eff == "extract" and own_fee <= 0 and not closed,
		"free": free, "space": free > 0, "fresh": put_count - sealed_count}


## 查询前后比这几样：封存、钱包、行动点、箱里件数
func snap() -> Dictionary:
	var keys := safe.sealed.keys()
	keys.sort()
	return {"sealed": keys, "wallet": run.wallet.balance, "clock": run.travel.clock.total, "count": safe.item_count()}


## 无模块：不过一局，直接用空钩子表与没有钩子的上下文问两条件
static func bare(with_hooks: bool) -> Dictionary:
	var ctx := EventContext.new()
	ctx.node = MapNode.new()
	ctx.node.type = &"extract"
	ctx.hooks = RunHooks.new() if with_hooks else null
	return {"ent": EntrustReady.new().check(ctx), "ext": ExtractOpen.new().check(ctx)}


func dispose() -> void:
	if run != null:
		run.dispose()
	run = null
