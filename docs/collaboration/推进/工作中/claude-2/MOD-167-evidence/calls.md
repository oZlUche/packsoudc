# MOD-167 调用

- `Mod167ReplayRotate.write(slot_dir, run_id, result, info, player, enemy, items, on = true, cancelled = false) -> {ok, why, path, clean, pruned, left}`：记一场并轮换。
  - 先走原 `RunReplays.append` 写这一场，再用 `RunReplays.read` 读回确认；两步都成了 `ok = true`，然后才删这个存档位上别的局（原保留范围：一个存档位只留这一局）。
  - 无存档位 `mod167:no_slot`、开关关 `mod167:off`、取消 `mod167:cancelled`、写不成 `mod167:write_failed`、读不回 `mod167:unreadable`（这份删掉，不占序号）：都不删旧局，`left` 列出还留着的别局。
  - `clean` = 别局全删干净；没删完的在 `left`，`pruned` 是这次删掉的。
- `recover(slot_dir, run_id) -> {ok, why, pruned, left}`：只重做清理。这一局至少有一份读得回的回放才删别局（否则 `mod167:no_valid_replay`，一个不删）。不写、不改这一局的文件；反复调用，删干净后为空操作。下一场 `write` 写成后也会顺手调一次。
- `status(slot_dir, run_id) -> {run, runs, others, pending}`：各局可读份数；`pending` = 这一局已有有效回放、但别局还在。
- `others` / `valid` / `run_dir_name`：辅助查询。只看 `<slot_dir>/replays` 下面，不碰别的存档位。
- 回放文件格式、序号规则、`_live` 缓存、伤害统计文件都不改；删掉的别局文件同时从 `_live` 去掉（与原 `keep_only` 一致）。
