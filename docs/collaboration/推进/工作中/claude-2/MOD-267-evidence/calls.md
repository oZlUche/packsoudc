# MOD-267 调用

```
# 预览：这一局的输入（配方、道具库、神表、当前信仰）
var shown := Mod267FusionVerdict.for_run(run, a.def, b.def)
# 或直接给输入
var shown := Mod267FusionVerdict.explain(recipes, a_def, b_def, db, faith_ids, active_faith)

# 确认：按现在的输入重算再比
var c := Mod267FusionVerdict.check(shown, Mod267FusionVerdict.for_run(run, a.def, b.def))
# c = {same, now, changed: ["sig" / "code" / "output_id" / "kept_faith" / "dropped_faith" / "warnings" / "recipe_id"]}
```

判定字段：code（ready / no_item / no_recipe / output_missing / faith_unknown / forbidden_pending / module_paused）, ok,
recipe_id, base_output_id, output_id, kind, a / b（id, base, faith, value, weapon）, sources, kept_faith, dropped_faith,
pick_by（none / single / active_faith / price / faith_id）, warnings（原解析的 faith_dropped / blessing_lost）, fallback_normal,
active_faith, sig（不分左右的输入指纹：两件 id、配方表、神表、当前信仰）。

只判定，判定仍走 `FusionResolve.resolve`（只调一次）。不扣料、不放手、不落位、不现造模板、不记知识。
接线：合成预览窗、小锤、确认按钮都读这一份；确认前 `check`，不 same 就重开预览（取代现在按成品 id 比对的那一步）。
