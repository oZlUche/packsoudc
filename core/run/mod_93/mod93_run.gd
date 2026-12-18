## MOD-93：出发前预检的宿主接点。预检只读：同种子解原图源（不碰全局随机数），只在副本上处理节点。
## 与 MOD-06 开局前拒绝并列给出：拒绝（预设图必经点）照 MOD-06；逐入口路线是本卡的补充。
class_name Mod93Run
extends RefCounted

const HOST_POINTS := [
	{"at": "departure confirm (before Mod06Run.start)", "use": "Mod93Run.precheck(chapter, cfg, seed, scale)"},
	{"at": "after the start (the live map with MOD-06 pass-throughs)", "use": "Mod93Routes.check_run(run, preset, cfg)"},
	{"at": "re-checking a shown route", "use": "Mod93Routes.verify(graph, report, path)"},
]


## {report, refuse}：report = 逐入口路线；refuse = MOD-06 的开局前拒绝（预设图必经点）
static func precheck(chapter: ChapterDef, cfg: Mod06Config, p_seed: int, scale: StringName = &"", extra_missing: Array = []) -> Dictionary:
	var derived := Mod06Run.chapter_for(chapter, cfg)
	return {"report": Mod93Routes.check_chapter(chapter, cfg, p_seed, scale, extra_missing), "refuse": Mod06Check.refuse(derived, cfg, p_seed, scale)}
