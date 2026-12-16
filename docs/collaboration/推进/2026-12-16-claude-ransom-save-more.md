# 求饶天平读档丢第二笔与战败原因（修复线）

- 来源：写作线（一线）开发 L1-04 时顺带发现，交修复线核实。未在检验未解决区建档；排查 Codex 如需编号可另建记录，本修复照填。
- 分支：`fix/ransom-save-more`，从 main `7fee1063b` 切出，PR 回 main（不合并）。缺陷在 main 与所有 P07 开发分支都在（1J `9c4e7170c` 同样）。
- 代码 + 测试：`0f8e2ad56`。
- 证据：[evidence/2026-12-16-ransom-save-more/](evidence/2026-12-16-ransom-save-more/)。

## 原因

`RunState.from_dict` 读 `pending_ransom` 时，读回 `defeat`（战败原因）和 `more`（合并的第二笔）的几行缩进在 `if int(d.get("battle_scale", 0)) < BATTLE_SCALE:` 里。这一段本来只给老档换算敌人数值用。新档的 `battle_scale` 已是当前值，这两项就不读了。

后果（安德烈乌斯）：

- 逃跑失败接着又输一场，合并成一次天平。存档读档后不求饶，只扣第一笔体力。可以借存读档少扣一次体力。
- 猎手那一场的战败原因读档后回到默认 `vitality_depleted`。

## 改动

`core/run/run_state.gd`：把这两项读取挪到旧档换算块之前，单独一段，新档老档都读。旧档换算本身不变，规则不变。

## 测试

新测 `tests/run/test_ransom_save_more.gd`（10 条）：

1. 安德烈乌斯逃跑失败（猎手），接着又输一场：天平上两笔，战败原因是猎手。
2. 体力调到正好够两笔，存档、读档：仍停在天平上，第二笔、战败原因、开价原样。
3. 不求饶：两笔都扣；扣到底报猎手。

| 情况 | 结果 |
|---|---|
| 修复前（main `7fee1063b`） | 3 / 10 失败：第二笔与战败原因丢失、只扣一笔、战败原因不对（[before_fix.txt](evidence/2026-12-16-ransom-save-more/before_fix.txt)） |
| 修复后 | 新测 10、256 角色 196、存档 5 套件 441、P00 229 全部通过（[after_fix.txt](evidence/2026-12-16-ransom-save-more/after_fix.txt)） |

`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 `bake.gd` 外 0 条，字表无缺字。

## 未做（待统一验证）

- 没跑全量。
- 老档（`battle_scale` 旧值）带 `more` 的读档没单独造档测；代码路径同一段，老档换算照旧。
- 一线 L1-04（#1534）在同一处多读了一个 `fl_event` 键，合并时可能有文本冲突，按两边都保留处理。
