extends SceneTree
func _init() -> void:
	var ids := "ember_wisp blaze_spirit inferno_giant frost_wisp ice_spirit glacier_giant static_wisp lightning_spirit storm_giant small_ooze ooze giant_ooze".split(" ")
	var ok := 0
	for id in ids:
		var l: Dictionary = Nameplate.enemy_layers(StringName(id), 0)
		var o = l.get("overlay")
		var good: bool = o != null and l.get("face") != null
		ok += int(good)
		print("PT1129 %s overlay=%s face=%s size=%s" % [id, str(o != null), str(l.get("face") != null), str((o as Texture2D).get_size()) if o != null else "-"])
	print("PT1129 能取到浮雕层 %d/%d" % [ok, ids.size()])
	quit(0)
