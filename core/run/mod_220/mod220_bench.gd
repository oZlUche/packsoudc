## MOD-220：背包参战标记与本场编译快照，对照 [method ItemActions.bench]（原版右键切换）与 [method ItemInstance.is_benched]
## （编译器第 1 步跳过标了不参战的件）。三件事分开：
## - 编辑资格 [method why_not]：件在棋盘上、会参战（规则同界面那份 can_bench）、在原合法的背包阶段（在地图上）、本场没冻结
## - 明确目标值 [method set_target]：给「要不要参战」而不是切换，重复点同一个值不再翻；绑 uid 与件名，换了同名的另一件不算；
##   拿着冻结前的代号回来的旧回调一律退回。真要改时走原版那一下（同一个 Action），不碰别的状态
## - 战前冻结 [method freeze]：开战那一刻用原版 compile_player 编一次，记下谁不参战、谁参战；冻结期间不收改动，
##   [method thaw] 之后的改动只算下一次编译
## 不改编译、套装和战斗公式；不加战前确认或战中操作。一局一份，不进存档（标记本身照原版存在件上）。
class_name Mod220Bench
extends RefCounted

var run: RunState
var frozen := false
var gen := 0     # 冻结 / 解冻各加一；旧回调拿着旧代号
var snap: Dictionary = {}
var receipts: Array = []


static func of(p_run: RunState) -> Mod220Bench:
	var b := Mod220Bench.new()
	b.run = p_run
	return b


## 会不会参战的件（同界面 InventoryPanel.can_bench：有战斗定义、不是食物、不是随身之物）
static func benchable(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or inst.def.eat_steps > 0:
		return false
	return inst.def.combat != null and not inst.is_pinned()


## 为什么不能改；能改是空串
func why_not(uid: int, def_id: StringName = &"") -> String:
	if run == null or run.board == null:
		return "no_run"
	var inst := run.board.get_item(uid)
	if inst == null:
		return "missing"
	if def_id != &"" and inst.def != null and inst.def.id != def_id:
		return "other_instance"
	if not benchable(inst):
		return "not_benchable"
	if run.phase != RunState.Phase.ON_MAP:
		return "phase"
	if frozen:
		return "frozen"
	return ""


## 所有标了不参战的件（棋盘上，uid 升序）
func benched() -> Array:
	var out: Array = []
	if run != null and run.board != null:
		for it in run.board.items():
			if (it as ItemInstance).is_benched():
				out.append((it as ItemInstance).uid)
	out.sort()
	return out


## 把这一件设成 [param fight]（true = 参战）。[param seen] 是发起时看到的代号（-1 = 不核）。
## 返回 {ok, why, changed, uid, fight, receipt}
func set_target(uid: int, fight: bool, def_id: StringName = &"", seen: int = -1, cfg: Variant = null) -> Dictionary:
	var key := Mod220Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "changed": false, "uid": uid, "fight": fight,
		"assist": bool(key["on"]), "assist_why": String(key["why"]), "receipt": {}}
	if seen >= 0 and seen != gen:
		out["why"] = "stale"
		return out
	var why := why_not(uid, def_id)
	if why != "":
		out["why"] = why
		return out
	var inst := run.board.get_item(uid)
	out["ok"] = true
	if inst.is_benched() == (not fight):
		out["why"] = "same"
		return out
	ItemActions.bench(inst, run.board).run.call()     # 原版那一下（切换；上面已核过当前值，切完正好是目标值）
	out["changed"] = inst.is_benched() == (not fight)
	if bool(key["on"]):
		out["receipt"] = {"uid": uid, "id": String(inst.def.id), "fight": fight}
		receipts.append(out["receipt"])
	return out


## 开战那一刻：用原版编译一次，冻结。返回 {spec, snap}
func freeze(cfg: Variant = null) -> Dictionary:
	var spec := run.compile_player()
	frozen = true
	gen += 1
	var fighters: Array = []
	for ci in spec.active_items():
		fighters.append((ci as CompiledItem).source_uid)
	fighters.sort()
	snap = {"gen": gen, "benched": benched(), "fighters": fighters}
	if bool(Mod220Keys.resolve(cfg)["on"]):
		snap["receipt"] = {"benched": snap["benched"].size(), "fighters": fighters.size()}
	return {"spec": spec, "snap": snap}


## 这场打完：解冻；之后的改动只算下一次编译
func thaw() -> void:
	frozen = false
	gen += 1


## 本场快照与此刻（下一次编译会用的）标记的差：{same, now, snap}
func boundary() -> Dictionary:
	var now := benched()
	var was: Array = snap.get("benched", [])
	return {"same": now == was, "now": now, "snap": was}
