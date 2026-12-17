## MOD-09 辅助展示：行动预览与摆放试算。两者都是纯计算 / 沙盒，关掉只是不给，不改真实代价和真实摆放。
class_name Mod09Assist
extends RefCounted

const Trial := preload("res://core/run/layout_trial.gd")


## 走这条路的预览；关了返回 {"disabled": 原因}
static func preview(run: RunState, path: Array[int], cfg: Mod09Config) -> Dictionary:
	if cfg != null and not cfg.on(Mod09Keys.PREVIEW):
		return {"disabled": cfg.query(Mod09Keys.PREVIEW).reason}
	return ActionPreview.of(run, path)


## 背包的试算台；关了返回 null（界面不给试算台，玩家直接在真背包上摆）
static func trial(run: RunState, cfg: Mod09Config) -> RefCounted:
	if cfg != null and not cfg.on(Mod09Keys.TRIAL):
		return null
	return Trial.new(run)
