## MOD-195：出发预设的选用、报价与实际扣款。对照 [method GameFlow.presets_of] / [method GameFlow.start_refusal] /
## [method GameFlow.preset_price] / [method GameFlow.preset_value] / [method GameFlow.preset_ticket_ok] → [method GameFlow.begin]：
## 原 begin 收界面传来的 preset_cost、preset_ticket，只拦「钱不够 / 没券」，不核这两个数是不是这套预设的；带入价值也由界面加好传进来。
## 这里用同一份章节、预设与仓库快照先报价（收费、券种、带入价值、可带现金分开给），出发时重报一次对上了才调原 begin，
## 再按出发前后核实扣：局外钱少了「价钱 + 带入现金」、券少了 0 或 1 张、局内钱包 = 带入现金、带入价值进了倒计时。
## 同一请求号只出发一次；begin 没成（生成失败、写盘失败）原样不扣。免费与自备照原路，不收钱不用券。用过的券照原规则不退。
class_name Mod195PresetPay
extends RefCounted

const FREE := "free"
const PAID := "paid"
const ADVANCED := "advanced"
const SELF := "self"     # 不挑预设（自备）

const NOT_LISTED := "mod195:not_listed"
const MISSING_DEF := "mod195:missing_def"
const NO_TICKET := "mod195:no_ticket"
const SHORT_FUNDS := "mod195:short_funds"
const STALE := "mod195:stale"
const BUSY := "mod195:busy"
const BEGIN_FAILED := "mod195:begin_failed"
const NO_META := "mod195:no_meta"

## 报价里要对上的键（余额、券数只作参考，不比）
const BOUND: Array[String] = ["chapter", "preset", "kind", "items", "price", "ticket", "value", "cash", "extra_value"]

var flow: GameFlow = null
## 请求号 → 出发回执（同一请求号重放回执，不再出发）
var receipts: Dictionary = {}


func _init(f: GameFlow) -> void:
	flow = f


## 报价。[param carry_funds] = 想带进去的现金；[param extra_value] = 从仓库带的东西的价值（同原 begin 的 carry_value）。
## 返回 [code]{ok, why, ticket, missing, funds, tickets}[/code]
func quote(chapter: ChapterDef, preset: LoadoutDef, carry_funds: int = 0, extra_value: int = 0) -> Dictionary:
	var f := flow
	var out := {"ok": false, "why": "", "ticket": {}, "missing": [], "funds": 0, "tickets": 0}
	if f == null or f.meta == null:
		out["why"] = NO_META
		return out
	out["funds"] = f.meta.funds
	var kind := SELF
	if preset != null:
		kind = PAID if preset.is_paid() else (ADVANCED if preset.is_advanced() else FREE)
	var ids: Array = []
	if preset != null:
		for id in preset.items:
			ids.append(String(id))
			if f.items == null or f.items.get_def(id) == null:
				(out["missing"] as Array).append(String(id))
	var price := f.preset_price(preset)
	var value := f.preset_value(preset)
	var tk := String(preset.ticket) if kind == ADVANCED else ""
	out["tickets"] = f.preset_ticket_count(preset)
	var cash := clampi(carry_funds, 0, maxi(0, f.meta.funds - price))
	out["ticket"] = {"chapter": String(chapter.id) if chapter != null else "", "preset": String(preset.id) if preset != null else "",
		"kind": kind, "items": "|".join(PackedStringArray(ids)).md5_text().substr(0, 12), "price": price, "ticket": tk,
		"value": value, "cash": cash, "extra_value": maxi(0, extra_value)}
	if preset != null and not f.presets(chapter).has(preset):
		out["why"] = NOT_LISTED
	elif kind == PAID and not (out["missing"] as Array).is_empty():
		out["why"] = MISSING_DEF     # 缺定义的件原价钱算 0：收费的报不准，不收
	elif kind == ADVANCED and not f.preset_ticket_ok(preset):
		out["why"] = NO_TICKET
	elif f.meta.funds < price:
		out["why"] = SHORT_FUNDS
	out["ok"] = out["why"] == ""
	return out


## 出发。[param args] 给 begin 的其余参数：[code]{seed, from_warehouse, character, layout, difficulty, scale, spawn, faith}[/code]。
## 返回 [code]{ok, why, run, receipt, diff, replayed}[/code]；回执 [code]{paid, tickets_spent, cash, value, kit_ok}[/code]
func confirm(chapter: ChapterDef, preset: LoadoutDef, ticket: Dictionary, args: Dictionary, req: String) -> Dictionary:
	var f := flow
	var out := {"ok": false, "why": "", "run": null, "receipt": {}, "diff": [], "replayed": false}
	if req != "" and receipts.has(req):
		out["ok"] = true
		out["receipt"] = receipts[req]
		out["replayed"] = true
		out["run"] = f.run
		return out
	if f.run != null and not f.run.is_over():
		out["why"] = BUSY
		return out
	var now := quote(chapter, preset, int(ticket.get("cash", 0)), int(ticket.get("extra_value", 0)))
	for key in BOUND:
		if str(now["ticket"].get(key, "")) != str(ticket.get(key, "")):
			(out["diff"] as Array).append(key)
	if not (out["diff"] as Array).is_empty():
		out["why"] = STALE
		return out
	if not bool(now["ok"]):
		out["why"] = now["why"]
		return out
	var t: Dictionary = now["ticket"]
	var funds0 := f.meta.funds
	var tickets0 := f.meta.ticket_count(StringName(String(t["ticket"]))) if String(t["ticket"]) != "" else 0
	var wh: Array[int] = []
	for uid in args.get("from_warehouse", []):
		wh.append(int(uid))
	var run := f.begin(chapter, preset, int(args.get("seed", 1)), wh, args.get("character", null), args.get("layout", []),
		args.get("difficulty", null), StringName(String(args.get("scale", ""))), int(t["value"]) + int(t["extra_value"]),
		int(args.get("spawn", -1)), int(t["cash"]), int(t["price"]), StringName(String(t["ticket"])), preset,
		StringName(String(args.get("faith", ""))))
	if run == null:
		out["why"] = BEGIN_FAILED
		out["receipt"] = {"paid": funds0 - f.meta.funds, "tickets_spent": tickets0 - _tickets(t)}
		return out
	var kit_ok := true
	if preset != null:
		var want: Array = []
		for id in preset.items:
			want.append(String(id))
		var got: Array = []
		for inst in run.board.items() + run.storage.items():
			got.append(String((inst as ItemInstance).def.id))
		for id in want:
			if not got.has(id):
				kit_ok = false
			else:
				got.erase(id)
	var cd: Variant = run.module_inputs.get(CountdownModule.ID, {})
	var receipt := {"paid": funds0 - f.meta.funds - int(t["cash"]), "tickets_spent": tickets0 - _tickets(t), "cash": run.wallet.balance,
		"value": int((cd as Dictionary).get("carry_value", -1)) if cd is Dictionary else -1, "kit_ok": kit_ok}
	out["receipt"] = receipt
	out["run"] = run
	out["ok"] = true
	if req != "":
		receipts[req] = receipt
	return out


## 回执与报价对得上：扣的钱 = 价钱、券 = 0/1、钱包 = 带入现金、带入价值 = 预设 + 仓库、预设的件都在
static func matches(ticket: Dictionary, receipt: Dictionary) -> bool:
	return int(receipt.get("paid", -1)) == int(ticket.get("price", -2)) \
		and int(receipt.get("tickets_spent", -1)) == (1 if String(ticket.get("ticket", "")) != "" else 0) \
		and int(receipt.get("cash", -1)) == int(ticket.get("cash", -2)) \
		and int(receipt.get("value", -1)) == int(ticket.get("value", 0)) + int(ticket.get("extra_value", 0)) \
		and bool(receipt.get("kit_ok", false))


func _tickets(t: Dictionary) -> int:
	return flow.meta.ticket_count(StringName(String(t["ticket"]))) if String(t["ticket"]) != "" else 0
