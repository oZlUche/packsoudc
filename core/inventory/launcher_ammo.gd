## 拾荒者投射背包（scrap_launcher）收什么：只收普通材料（不收零件、食物、可堆叠、唯一、券、委托物和受保护 / 临时物）。
## 背包规则在 core/inventory 里判；局内怎么发射见 core/run/scrap_ammo.gd（101 第 5 刀：低层不认识一局）
class_name LauncherAmmo
extends RefCounted


static func accepts(def: ItemDef) -> bool:
	if def == null:
		return false
	if def.stackable or def.is_unique() or def.is_ticket() or def.is_commission():
		return false
	if not def.has_tag(&"material") or def.has_tag(&"component"):
		return false
	for tag in [&"food", &"ingredient", &"protected", &"temporary", &"non_consumable", &"unconsumable"]:
		if def.has_tag(tag):
			return false
	return true
