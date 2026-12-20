## MOD-636 隔离副本：开战请求的终局闸门。局已经结束（战败 / 撤离）时，任何开战请求（流程入口 start_battle、战前屏旧按钮、
## 偷袭、秒杀、延迟回调）一律拒绝，不碰待战、不掷骰、不发奖、不结算；没结束时原样放行（正常没耗尽时照常开战）。
## 只判断与记账，不改宿主；请求由驱动转进来（[method ask]），放行时才调宿主那一条入口。
class_name Mod636Gate
extends RefCounted

const WHY_OVER := "run_over"
const WHY_NO_RUN := "no_run"
const WHY_NO_BATTLE := "no_battle"

## 每一次请求：{via, ok, why, phase, pending, frame}
var asks: Array[Dictionary] = []
var on := true


static func phase_name(r: RunState) -> String:
	return String(RunState.Phase.keys()[r.phase]).to_lower() if r != null else ""


## 这一刻放不放行（纯判断）
static func verdict(r: RunState) -> String:
	if r == null:
		return WHY_NO_RUN
	if r.is_over():
		return WHY_OVER
	if r.events.pending_battle.is_empty():
		return WHY_NO_BATTLE
	return ""


## 转一次请求：[param via] 是从哪来的（button / deferred / direct / ambush / smite），[param host] 是放行时调的宿主入口。
## 返回 {ok（放行了）, why（拒绝原因，放行为空）, ret（宿主返回）}
func ask(r: RunState, via: String, host: Callable) -> Dictionary:
	var why := verdict(r) if on else ""
	var row := {"via": via, "ok": why == "", "why": why, "phase": phase_name(r), "pending": r != null and not r.events.pending_battle.is_empty(), "frame": Engine.get_process_frames()}
	var ret: Variant = null
	if why == "" or why == WHY_NO_BATTLE:
		ret = host.call()     # 没有待战时宿主自己返回 false，原样交给它（不是终局拒绝）
		row["ok"] = why == ""
	row["ret"] = ret
	asks.append(row)
	return {"ok": row["ok"], "why": why, "ret": ret}
