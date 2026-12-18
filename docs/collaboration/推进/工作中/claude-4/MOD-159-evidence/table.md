# MOD-159 局中切换模块与设置保存（free_mode；原入口 GameFlow.set_module_enabled）

## 调用点

- look：ModuleSettingsPanel.refresh / tooltip: Mod159Switch.look(flow, mid, want) (setting, run status, predicted state)
- apply：ModuleSettingsPanel._toggle: Mod159Run.apply(rid, mid, want, ticket) instead of GameFlow.set_module_enabled; show state (live / pending / save_only / write_failed) as returned, never 'active' for pending
- frozen：items.* / progress.* / assist.* etc. are frozen at run start (MOD-10 snapshot); the panel does not offer them mid-run

## 情形

| 情形 | 切换 | 预计 | 原入口回报 | 本层状态 | 设置 | 当局 | 信号 | 核对 |
|---|---|---|---|---|---|---|---|---|
| 已装 | wear → 关 | live | true | live | false | paused | 1 | 通过 |
| 重复 | wear → 关 | noop | true | noop | false | paused | 0 | 通过 |
| 恢复 | wear → 开 | live | true | live | true | 运行中 | 1 | 通过 |
| 本局装不上 | erosion → 开 | pending | true | pending | true | not_installed | 0 | 通过 |
| 未知键 | nope_module → 关 | refuse | — | refuse | — | not_installed | 0 | unknown |
| 冻结子项 | items.wear → 关 | refuse | — | refuse | — | not_installed | 0 | frozen |
| 设置写失败 | belt → 关 | live | false | write_failed | — | 运行中 | 0 | write_failed |
| 祭坛屏上关祭坛 | altar → 关 | live | true | live | false | paused | 1 | 通过 |
| 局已结束 | belt → 关 | save_only | true | save_only | false | 运行中 | 0 | 通过 |
