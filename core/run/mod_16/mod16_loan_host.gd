## MOD-16 A2：候选宿主 —— 开局页（[param setup]：开局页对象，用它的 character() / chapter() / board / loans_off() /
## character_index / choose_character() / depart()）到真实出发 [method GameFlow.begin] 之间的借包判定与提交。
##
## 宿主读原配置（flow.settings.expedition_bags）和开发覆盖，规则层不读。原版开局页和 begin 直接读原配置；有效值与原配置不同时
## （开发覆盖关），[method back_to_prep] 与 [method submit] 在那一步里临时按有效值放进内存里的原配置、做完立刻放回，不写设置文件。
## 一线正式接线时改为开局页和 begin 直接读有效值（见 MOD-16-evidence 的调用表），这一层的临时放置就不要了。
class_name Mod16LoanHost
extends RefCounted

const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const D := preload("res://core/run/mod_16/mod16_loan_depart.gd")

const WHY_BEGIN := "mod16:begin_failed"
const WHY_DONE := "mod16:done"
const WHY_RECORD := "mod16:record_mismatch"

var flow: GameFlow = null
var dev: Dictionary = {}
## 已经出发过的判定（判定 JSON → run_id）：同一份确认不出发两次
var _done: Dictionary = {}
## 每次真出发调了几次 go（测试计数）
var go_calls := 0


func _init(p_flow: GameFlow, p_dev: Dictionary = {}) -> void:
	flow = p_flow
	dev = p_dev.duplicate(true)


func cfg() -> Dictionary:
	var legacy: Variant = null
	if flow != null and flow.settings != null:
		legacy = flow.settings.expedition_bags
	return K.resolve(legacy, dev)


func eff_for(ch: CharacterDef, chapter: ChapterDef) -> Dictionary:
	var tut := flow != null and chapter != null and flow.tutorial_chapters().has(chapter)
	return K.effective(cfg(), ch, tut)


## 玩家按「确认」的这一刻拿一份出发判定
func confirm(setup: Object) -> Dictionary:
	var ch: CharacterDef = setup.character()
	var chap: ChapterDef = setup.chapter()
	return D.ticket(eff_for(ch, chap), ch, String(chap.id) if chap != null else "", setup.board, setup.loans_off(), flow.meta)


## 交回可调整的准备页：按有效值重摆这一页（原开局页的换人重摆：带上的回仓库、自有包回包架、这一页的借包不要了）。
## 不扣趟次、不发东西以外的写入。返回新判定
func back_to_prep(setup: Object) -> Dictionary:
	var eff := eff_for(setup.character(), setup.chapter())
	_with_legacy(bool(eff["on"]), func() -> void: setup.choose_character(int(setup.character_index)))
	return confirm(setup)


## 提交。[param old]：确认时那份判定；[param go]：真出发（缺 = setup.depart()），返回是否进局。
## 返回 {"ok", "why", "ticket", "run_id", "record"}；判定作废或这一页不合法时一步不走
func submit(setup: Object, old: Dictionary, go: Callable = Callable()) -> Dictionary:
	var now := confirm(setup)
	var out := {"ok": false, "why": "", "ticket": now, "run_id": "", "record": {}}
	var key := JSON.stringify(old)
	if _done.has(key):
		out["why"] = WHY_DONE
		out["run_id"] = _done[key]
		return out
	var w := D.stale(old, now)
	if w == D.W_OK:
		w = D.page_why(now)
	if w != D.W_OK:
		out["why"] = "mod16:" + w
		return out
	var went: Array = [false]     # 闭包里改不了外面的局部变量，放进数组
	go_calls += 1
	_with_legacy(bool(now["on"]), func() -> void:
		went[0] = bool(go.call()) if go.is_valid() else bool(setup.depart()))
	if not bool(went[0]) or flow.run == null:
		out["why"] = WHY_BEGIN
		return out
	var run_id := flow.run.run_id
	var rec := P07ExpeditionBags.record_of(flow.meta, run_id)
	var want := D.expect_record(now)
	var got := {} if rec.is_empty() else {"ch": String(rec["ch"]), "trip": int(rec["trip"]), "slots": rec["slots"]}
	out["run_id"] = run_id
	out["record"] = rec
	_done[key] = run_id
	if got != want:
		out["why"] = WHY_RECORD
		return out
	out["ok"] = true
	return out


## 在 [param fn] 这一步里让原配置等于有效值，做完放回（只动内存，不写设置文件）
func _with_legacy(value: bool, fn: Callable) -> void:
	if flow == null or flow.settings == null:
		fn.call()
		return
	var keep: bool = flow.settings.expedition_bags
	flow.settings.expedition_bags = value
	fn.call()
	flow.settings.expedition_bags = keep
