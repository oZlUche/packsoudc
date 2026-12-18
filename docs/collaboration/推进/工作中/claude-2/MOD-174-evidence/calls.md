# MOD-174 调用

- `Mod174Salvage.look(f, source = "") -> {kind, digest, receipt, items, funds, source}`：只查不写。
  - kind：`none` 没有局档；`read_only` 当前位只读；`readable` 读得回（含 MOD-148 那种要挪位的布局、用了 `.prev`），交原续玩；`newer` 版本比现在新；`broken` 读不出也没得捞；`void` 作废且有可捞；`void_empty` 作废但没得捞。
  - `digest` = 档位 + 局档文件内容 md5 前 16 位（挪成 `.bak` 后不变）；`receipt` = 局外已有这份的收据。
- `salvage(f, notice = true, source = "") -> {kind, account, added, funds, backup, backup_state, notice, digest}`：
  - 先在局外副本上放进仓库（原 `MetaState.salvage`，折钱照旧）、加折钱、立收据旗标 `mod174.salvage.<digest>`，`MetaSave.write` 成了才对正在用的局外做同样的事（编号一致）。没写成：正在用的局外一件不放，`account = failed`。
  - 收据已在：`account = before`，不再入账，只补备份。
  - 备份照原规则：有存档位一律挪（`SaveSlots.backup`），单文件只在入过账后挪；`backup_state` ok / failed / kept / source。
  - `source` 给备份路径 = 从备份补入账（「仅备份成功」之后用），不再挪。
  - 提示：`notice` 开且这次入账（或无可捞但报告有内容）才写 `last_repair.json`；关了不写，保全照常。
- `backups(f)`：这一位的局档备份列表。
- 不改：补偿 / 折钱规则、局档与局外存档格式（收据用已有的局外旗标表）、原 `continue_run`。
