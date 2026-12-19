## MOD-484 的通用掉落修改：在上下文上按施加次序记下自己的标记，并把次序折进一个不交换的终值（换个次序终值就变）。只在本卡的对照里用。
class_name Mod484Mark
extends LootEffect

@export var tag: String = ""


static func code_of(t: String) -> int:
	return absi(t.hash()) % 997 + 1


static func fold_of(tags: Array) -> int:
	var v := 0
	for t: String in tags:
		v = (v * 131 + code_of(t)) % 1000003
	return v


func modify(ctx: LootContext) -> void:
	var trace: Array = ctx.get_meta(&"m484_trace", [])
	trace.append(tag)
	ctx.set_meta(&"m484_trace", trace)
	ctx.set_meta(&"m484_fold", (int(ctx.get_meta(&"m484_fold", 0)) * 131 + code_of(tag)) % 1000003)
	ctx.add_rolls(1)
