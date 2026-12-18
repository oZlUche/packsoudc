## MOD-163：在隔离的局外副本上按候选键跑原服务（不改真局外、不存盘）。
##
## settle：照宿主结算的顺序（汇入 → 正式撤离数 → 到来 → 告示栏）；副本先按 absorb 记一局（局数 +1），
## 同一局已结算过 = 全部 duplicate、不动。camp：自动接剧情单（总键）→ 告示栏首次补位（子键）→ 设施同步不在本卡副本里跑。
class_name Mod163Flow
extends RefCounted

const WHY_DUPLICATE := "duplicate"
const WHY_NOT_VISIBLE := "not_visible"
const WHY_NO_MODULE := "no_module"
const WHY_NOT_FORMAL := "not_formal"
const WHY_NOT_EXTRACTED := "not_extracted"


static func copy_meta(flow: GameFlow) -> MetaState:
	return MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta_rules, flow.tech_defs)


## 结算侧预演。返回 {steps: [{id, run, why, key, host}], book: 副本委托簿 to_dict, merged, board, arrived, formal, meta: 副本}
static func settle(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var resolved := Mod163Keys.resolve(cfg)
	var out := {"steps": [], "book": {}, "merged": {}, "board": {}, "arrived": [], "formal": 0, "meta": null}
	if flow == null or flow.meta == null or flow.run == null:
		return out
	var res := flow.result if flow.result != null else RunResult.estimate(flow.run, flow.run.phase == RunState.Phase.EXTRACTED)
	var copy := copy_meta(flow)
	out["meta"] = copy
	var dup := copy.settled_runs.has(res.run_id)
	if not dup:
		copy.runs += 1     # 与 absorb 同：局数先记上，告示栏随机与到来都按它
	var visible := flow.commissions_visible()
	var formal := visible and not flow.tutorial_chapters().has(flow.run.chapter) and res.steps > 0
	var extracted := res.is_extracted()
	var kept_active := Commissions.active
	Commissions.active = copy.commissions
	for id in Mod163Steps.ids("settle"):
		var d := Mod163Steps.decide(resolved, id)
		var h := Mod163Steps.host(resolved, id)
		var row := {"id": id, "run": bool(d["run"]), "why": String(d["why"]), "key": d["key"], "host": bool(h["run"])}
		if dup:
			row["run"] = false
			row["why"] = WHY_DUPLICATE
		elif row["run"]:
			match id:
				Mod163Steps.MERGE:
					var mod := flow.run.modules.get(CommissionModule.ID) as CommissionModule
					if mod == null or not mod.is_active():
						row["run"] = false
						row["why"] = WHY_NO_MODULE
					else:
						var safe := flow.run.modules.get(SafeModule.ID) as SafeModule
						var entrusted := safe != null and not safe.sealed.is_empty()
						out["merged"] = Commissions.merge_run(copy, (mod.rows as Array).duplicate(true), extracted, entrusted, flow.items)
				Mod163Steps.FORMAL:
					if not formal:
						row["run"] = false
						row["why"] = WHY_NOT_FORMAL
					elif not extracted:
						row["run"] = false
						row["why"] = WHY_NOT_EXTRACTED
					else:
						copy.commissions.formal_extractions += 1
				Mod163Steps.ARRIVE:
					if not formal:
						row["run"] = false
						row["why"] = WHY_NOT_FORMAL
					else:
						out["arrived"] = Commissions.arrive(copy.commissions, copy.runs)
				Mod163Steps.BOARD_REFRESH:
					if not visible:
						row["run"] = false
						row["why"] = WHY_NOT_VISIBLE
					else:
						out["board"] = NoticeBoard.refresh(copy)
		if not row["run"] and String(row["why"]) in [WHY_DUPLICATE, WHY_NO_MODULE, WHY_NOT_FORMAL, WHY_NOT_EXTRACTED, WHY_NOT_VISIBLE]:
			row["host"] = false     # 这一局的事实挡下的，原宿主也不跑
		(out["steps"] as Array).append(row)
	Commissions.active = kept_active
	out["formal"] = copy.commissions.formal_extractions
	out["book"] = copy.commissions.to_dict()
	return out


## 营地侧预演（进基地的同步）。返回 {steps, taken, posted, book, meta}
static func camp(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var resolved := Mod163Keys.resolve(cfg)
	var out := {"steps": [], "taken": [], "posted": 0, "book": {}, "meta": null}
	if flow == null or flow.meta == null:
		return out
	var copy := copy_meta(flow)
	out["meta"] = copy
	var visible := flow.commissions_visible()
	var kept_active := Commissions.active
	Commissions.active = copy.commissions
	for id in Mod163Steps.ids("camp"):
		var d := Mod163Steps.decide(resolved, id)
		var row := {"id": id, "run": bool(d["run"]), "why": String(d["why"]), "key": d["key"], "host": bool(Mod163Steps.host(resolved, id)["run"])}
		if not visible:
			row["run"] = false
			row["why"] = WHY_NOT_VISIBLE
			row["host"] = id == Mod163Steps.FACILITIES     # 原宿主委托簿不露时整段不跑（设施同步照跑）
		elif row["run"]:
			match id:
				Mod163Steps.AUTO_TAKE:
					out["taken"] = Commissions.auto_take(copy.commissions)
				Mod163Steps.BOARD_FIRST:
					out["posted"] = NoticeBoard.first_fill(copy)
				Mod163Steps.FACILITIES:
					row["why"] = "host"     # 设施同步照宿主原样跑，本卡副本不重演
		(out["steps"] as Array).append(row)
	Commissions.active = kept_active
	out["book"] = copy.commissions.to_dict()
	return out
