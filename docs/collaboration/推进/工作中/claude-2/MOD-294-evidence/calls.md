# MOD-294 调用说明

- `Mod294BlessExplain.preview(ids, db, active_faith, faith_ids, chance_idle, chance_active, rng)`：只看。用流的副本逐位解释，传入的流原样不动，之后照常调用 `Blessings.substitute` 结果不变。
- `explain(...)`：同样的参数，照原函数吃流（掷值先于挑神，不能换的不取随机），返回 `{out, rows, draws}`；`out` 与原函数同种子逐位一致，可直接代替原调用。
- `for_run(run, ids, chance_idle, chance_active, rng, eat := false)`：照神坛模块 `bless_substitute` 的入口：模块暂停 → 每位 `module_paused`、这局没开信仰 → `faith_off`，都原样返回且不取随机；否则读 `run.items / active_faith_id() / faith_defs.keys()`。
- `check(...)`：两份流副本分别跑解释和原函数，比 `out` 与下一个随机值，返回 `{ok, same_out, same_next, want, got, next, draws}`。
- `ineligible_why(def)`：按 `Blessings.eligible` 的顺序给第一个原因：`not_found / bag / faith_item / sealed / keepsake / blessed / signature / unique / lesser / ticket / commission`；能换为空。
- 每行：`at, id, why（空 = 可换；no_variant / no_rng / 上面那些）, source（active 已奉 / idle 未奉 / none）, cands, chance, roll（-1 = 没掷）, hit, pick（未奉时挑神的下标，-1 = 没挑）, faith, out, changed`。
- 开关键名 `loot.bless_explain`（常量，供一线接线；本卡不读不写配置）。
