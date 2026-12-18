## MOD-225 局内基础进账和额外收益分账：包住原 Wallet.earn 与 bonus_pct 绑定，不改它们。
##
## [method split] 只读：来源、基础额、加成百分比（问一次提供者）、按原 roundi 算的实增与加成部分、进账前后余额。
## [method earn]：把这一笔的百分比钉住（这一笔里提供者只问一次），调原 earn 一次，收原 changed 三参数核对；
## 每笔正收入记一行（账只在内存，跟着当前局，不进存档）。[method attach] 给直接调原 earn 的入口也套上开关。
class_name Mod225Income
extends RefCounted

const INNER := &"mod225_inner"      # 原提供者（挂在 Wallet 的 meta 上，不进存档）
const CFG := &"mod225_cfg"

## 提供者状态
const P_NONE := "none"       # 没有 / 失效（对象释放了）
const P_OK := "ok"
const P_BAD := "bad"         # 返回的不是数、或不是有限数：当 0（原 float() 也加不上）
const P_OFF := "off"         # 开关停了加成：不问提供者


static func new_ledger(run_id: String = "") -> Dictionary:
	return {"run": run_id, "rows": []}


## 换局就换本（不把上一局的账带进来）
static func ledger_for(ledger: Dictionary, run_id: String) -> Dictionary:
	if String(ledger.get("run", "")) != run_id:
		ledger.clear()
		ledger.merge(new_ledger(run_id))
	return ledger


## 当前钱包的原提供者（本层套过就取里面那个）
static func inner(wallet: Wallet) -> Callable:
	if wallet.has_meta(INNER):
		return wallet.get_meta(INNER) as Callable
	return wallet.bonus_pct


static func _pct(wallet: Wallet, cfg: Mod225Config, reason: StringName) -> Array:
	if cfg.why() != "":
		return [0.0, P_OFF]
	var p := inner(wallet)
	if not p.is_valid():
		return [0.0, P_NONE]
	var v: Variant = p.call(reason)
	if not (v is float or v is int) or not is_finite(float(v)):
		return [0.0, P_BAD]
	return [float(v), P_OK]


## 原规则：负数按 0；百分比 > 0 才乘、roundi
static func _gain(base: int, pct: float) -> int:
	return roundi(base * (1.0 + pct / 100.0)) if pct > 0.0 else base


## 只读分账
static func split(wallet: Wallet, cfg: Mod225Config, amount: int, reason: StringName) -> Dictionary:
	var base := maxi(0, amount)
	var p: Array = _pct(wallet, cfg, reason) if base > 0 else [0.0, "skip"]
	var gain: int = _gain(base, float(p[0])) if base > 0 else 0
	return {"reason": String(reason), "base": base, "pct": float(p[0]), "provider": String(p[1]), "gain": gain,
		"bonus": gain - base, "before": wallet.balance, "after": wallet.balance + gain}


## 进账。返回分账行 + {got（原 earn 返回值）, signals（收到的 changed 三参数）, ok}
static func earn(wallet: Wallet, cfg: Mod225Config, ledger: Dictionary, amount: int, reason: StringName) -> Dictionary:
	var row := split(wallet, cfg, amount, reason)
	var sig: Array = []
	var listen := func(balance: int, delta: int, r: StringName) -> void:
		sig.append([balance, delta, String(r)])
	wallet.changed.connect(listen)
	var keep := wallet.bonus_pct
	var pinned := float(row["pct"])
	wallet.bonus_pct = (func(_r: StringName) -> float: return pinned) if pinned > 0.0 else Callable()
	var got := wallet.earn(amount, reason)     # 原入口，一次
	wallet.bonus_pct = keep
	wallet.changed.disconnect(listen)
	row["got"] = got
	row["signals"] = sig
	var want_sig: Array = [[int(row["after"]), int(row["gain"]), String(reason)]] if int(row["gain"]) > 0 else []
	row["ok"] = got == int(row["gain"]) and wallet.balance == int(row["after"]) and sig == want_sig
	if int(row["gain"]) > 0:
		var rows: Array = ledger["rows"]
		row["n"] = rows.size() + 1
		rows.append(row.duplicate(true))
	return row


## 给直接调原 earn 的入口（商店、事件、修档补钱 ...）套上开关：停加成时这一层返回 0，开着照问原提供者。
## 读档 / 新局后由宿主在 LevelModule.install 之后再调一次：套的是**当前局**的提供者；重复调不叠套
static func attach(wallet: Wallet, cfg: Mod225Config) -> void:
	var p := inner(wallet)
	wallet.set_meta(INNER, p)
	wallet.set_meta(CFG, cfg)
	var ref: WeakRef = weakref(wallet)     # 不让钱包自己抓着自己
	wallet.bonus_pct = func(reason: StringName) -> float:
		var w := ref.get_ref() as Wallet
		if w == null:
			return 0.0
		return float(_pct(w, w.get_meta(CFG) as Mod225Config, reason)[0])


static func detach(wallet: Wallet) -> void:
	if wallet.has_meta(INNER):
		wallet.bonus_pct = wallet.get_meta(INNER) as Callable
		wallet.remove_meta(INNER)
		wallet.remove_meta(CFG)


## 账的合计：按来源分基础与加成
static func totals(ledger: Dictionary) -> Dictionary:
	var out := {}
	for r in ledger.get("rows", []):
		var k := String(r["reason"])
		if not out.has(k):
			out[k] = {"base": 0, "bonus": 0, "n": 0}
		out[k]["base"] = int(out[k]["base"]) + int(r["base"])
		out[k]["bonus"] = int(out[k]["bonus"]) + int(r["bonus"])
		out[k]["n"] = int(out[k]["n"]) + 1
	return out
