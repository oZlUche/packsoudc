## MOD-383 证据表：全部铁匠配方的料值逐行、凑整与同产物最低上限，及每个产物一件在三档折损下的基础尘 / 损耗 / 上限 / 实际与原 dust_of_one。
## godot --headless --path . --script res://tools/mod_383_recipe_dust_cap.gd
extends SceneTree

const X := preload("res://core/run/mod_383/mod383_cap.gd")


func _init() -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var c := X.compare_table(db)
	var caps := X.my_caps(db)
	var out: Array[String] = ["# MOD-383 锻造成品分解尘上限", "",
		"配方 %d 张、产物 %d 个、多配方产物 %s；与原口径不同 %s" % [(c["rows"] as Array).size(), int(c["products"]), str(c["multi"]), str(c["bad"])], "",
		"## 每张配方", "", "| 配方 | 产物 | 料值 | 原料值 | 凑整 | 原凑整 | 料（单价×数量） |", "| --- | --- | --- | --- | --- | --- | --- |"]
	var keys := caps.keys()
	keys.sort()
	for k in keys:
		for m in caps[k]["recipes"]:
			var parts: Array[String] = []
			for r in m["rows"]:
				parts.append("%s %d×%d%s" % [r["what"], int(r["unit"]), int(r["count"]), "（缺）" if not bool(r["has_def"]) else ("（默认价）" if bool(r.get("fallback", false)) else "")])
			var rec := SmithRecipeDef.find(SmithRecipeDef.load_all(), StringName(m["id"]))
			var hv := Alchemy.recipe_value(rec, db)
			out.append("| %s | %s | %d | %d | %d | %d | %s |" % [m["id"], k, int(m["value"]), hv, int(m["cap"]), Alchemy.round_cap(hv), "；".join(parts)])
	out.append_array(["", "## 每个产物一件", "", "| 产物 | 上限 | 折损 | 基础尘 | 折后 | 损耗 | 实际 | 被卡 | 原 dust_of_one |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	for k in keys:
		var d := db.get_def(StringName(k))
		if d == null:
			continue
		for p_loss in [0.0, 0.4]:
			var r := X.one(ItemInstance.create(d), p_loss, db, caps)
			out.append("| %s | %d | %.2f | %d | %d | %d | %d | %s | %d |" % [k, int(r["cap"]), p_loss, int(r["base"]), int(r["after_loss"]), int(r["loss"]), int(r["actual"]), "是" if bool(r["limited"]) else "", int(r["host"])])
	print("\n".join(out))
	quit(0)
