## MOD-27：借包从准备页到真实出发的正式接线（L1-19）。
##
## 有效值：[method GameFlow.loan_eff] = [method Mod16LoanKeys.effective]（原配置 + 开发覆盖 + 角色 + 教程），准备页、换包框、
## 出发判定和 begin 都读它。开发覆盖（[member GameFlow.loan_dev]）只在内存里，只能关；原配置值可经 [member GameFlow.loan_switch]
## 注入（缺 = settings.expedition_bags），都不写设置文件。
##
## 出发判定：[method ticket] 在 MOD-16 判定上加存档位、已结算局数、当前局号。[method why] 比旧判定和此刻：局号变了（已经出发过）、换了档、
## 结算过一局都算旧确认作废；这些都存在档里（或随档变化），重开页面、二次登录后同样作废，不靠窗口里的已提交集合。
class_name Mod27LoanGate
extends RefCounted

const D := preload("res://core/run/mod_16/mod16_loan_depart.gd")

const VERSION := 1

const W_IN_RUN := "in_run"     # 局号变了：这份确认之后已经出发过
const W_SLOT := "slot"         # 换了存档位
const W_RUNS := "runs"         # 之后又结算过一局

## 作废后要按有效值重摆这一页的原因（其余只要再确认一次，不动棋盘）
const RELAY: Array[String] = [D.W_ROLE, D.W_CHAPTER, D.W_SWITCH, D.W_LOANS_OFF]

const TEXT := {
	"stale": ["出发前情况变了，请看一下再出发。", "Something changed before setting out. Check the page and set out again."],
	"relaid": ["借包有变，棋盘已按现在的规则重摆好了，请看一下再出发。", "Loaned bags changed. The board has been laid out again; check it and set out again."],
	"done": ["已经出发过，不能再用同一次确认。", "Already set out. That confirmation can't be used again."],
	"off": ["这一趟不借包。", "No loaned bags this trip."],
}


static func tx(key: String) -> String:
	var row: Array = TEXT.get(key, ["", ""])
	return String(row[1] if UiText.lang == "en" else row[0])


## 出发判定。[param off]：这一页卸下的借包
static func ticket(flow: GameFlow, ch: CharacterDef, chapter: ChapterDef, board: GridInventory, off: Array) -> Dictionary:
	var t := D.ticket(flow.loan_eff(ch, chapter), ch, String(chapter.id) if chapter != null else "", board, off, flow.meta)
	t["v27"] = VERSION
	t["slot"] = flow.slot
	t["runs"] = flow.meta.runs if flow.meta != null else 0
	t["run_id"] = flow.run.run_id if flow.run != null else ""
	return t


## 旧判定 [param old] 能不能按此刻 [param now] 出发：空串 = 能
static func why(old: Dictionary, now: Dictionary) -> String:
	if old.is_empty():
		return D.W_EMPTY
	if String(old.get("run_id", "")) != String(now.get("run_id", "")):
		return W_IN_RUN
	if int(old.get("slot", -1)) != int(now.get("slot", -1)):
		return W_SLOT
	if int(old.get("runs", -1)) != int(now.get("runs", -1)):
		return W_RUNS
	var w := D.stale(old, now)
	if w == D.W_OK:
		w = D.page_why(now)
	return w


static func needs_relay(w: String) -> bool:
	return RELAY.has(w)


## 给玩家看的一句（不讲内部过程）
static func note(w: String) -> String:
	if w == W_IN_RUN:
		return tx("done")
	if needs_relay(w):
		return tx("relaid")
	return tx("stale")
