## MOD-173：把「真实动作」与「教学提示」分开接在一个 GameFlow 上（候选；原 GameFlow 不改）。
##
## - 合成：接管合成模块的 done（先摘下原版 _on_crafted，[method unbind] 时接回），成了才记；事件键 = 局标识 + 本局合成计数，
##   同一通知再到是同一个键；失败的合成不发 done，什么都不记。
## - 入库：[method store_all] 照原版 MetaState.store_all + save_meta，搬动了东西才记；空入库不记，部分入库照记。
## - 记事实时 coach_done 沿原规则（第一次做成就记，局外存档带着）；提示开时再发原 tutorial_action 和本台的 [signal hint]，
##   关时只是不通知订阅者，实物和存档照常。没有订阅者也一样。
class_name Mod173Desk
extends RefCounted

signal hint(kind: StringName, key: String)

var flow: GameFlow = null
var facts := Mod173Facts.new()
var sw := {"on": true, "why": "default"}
var hints := {}                 # 动作 → 发了几次提示
var _crafting: CraftingModule = null
var _took_host := false


static func make(p_flow: GameFlow, cfg: Variant = {}, saved: Variant = null) -> Mod173Desk:
	var d := Mod173Desk.new()
	d.flow = p_flow
	d.sw = Mod173Keys.resolve(cfg)
	if saved != null:
		d.facts = Mod173Facts.from_dict(saved)
	return d


func set_cfg(cfg: Variant) -> void:
	sw = Mod173Keys.resolve(cfg)     # 重开提示不补发关着时做过的动作


## 接到当前这一局的合成模块（开局 / 读档后调一次；重复调幂等）
func bind() -> bool:
	unbind()
	if flow == null or flow.run == null:
		return false
	_crafting = CraftingModule.of(flow.run)
	if _crafting == null:
		return false
	if _crafting.done.is_connected(flow._on_crafted):
		_crafting.done.disconnect(flow._on_crafted)
		_took_host = true
	_crafting.done.connect(_on_crafted)
	return true


func unbind() -> void:
	if _crafting != null:
		if _crafting.done.is_connected(_on_crafted):
			_crafting.done.disconnect(_on_crafted)
		if _took_host and not _crafting.done.is_connected(flow._on_crafted):
			_crafting.done.connect(flow._on_crafted)
	_crafting = null
	_took_host = false


func craft_key(run: RunState) -> String:
	return "craft:%s:%d" % [run.run_id, int(run.tally.get("crafts", 0))] if run != null else ""


func _on_crafted(detail: Dictionary) -> void:
	if not bool(detail.get("ok", false)):
		return
	note(GameFlow.ACTION_FUSE, craft_key(flow.run if flow != null else null))


## 一键入库：照原版搬、照原版存；搬动了才记事实
func store_all() -> Dictionary:
	if flow == null or flow.meta == null:
		return {"moved": 0, "left": 0, "stuck": "", "stuck_names": []}
	var got := flow.meta.store_all()
	if int(got.get("moved", 0)) > 0:
		var key := facts.next_store_key()
		got["fact_key"] = key
		got["fact"] = note(GameFlow.ACTION_STORE, key)
	flow.save_meta()
	return got


## 一条通知到了（[param key] 相同 = 同一次动作的重复通知）。返回 [method Mod173Facts.record] 的结果加上发没发提示
func note(kind: StringName, key: String) -> Dictionary:
	var r := facts.record(kind, key)
	r["hinted"] = false
	if not bool(r["fresh"]):
		return r
	if flow != null and flow.meta != null and not flow.meta.coach_done.has(String(kind)):
		flow.meta.coach_done.append(String(kind))     # 原规则：做成过就记
	if bool(sw["on"]):
		hints[String(kind)] = int(hints.get(String(kind), 0)) + 1
		r["hinted"] = true
		hint.emit(kind, key)
		if flow != null:
			flow.tutorial_action.emit(kind)
	return r
