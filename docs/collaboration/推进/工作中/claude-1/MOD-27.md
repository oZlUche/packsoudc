# MOD-27 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m27) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-27 借包从准备页接到真实出发 · r1（一线，MOD-237 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `8676090b`
- 认领时间：2026-12-18T14:12:59Z
- 基线 SHA：`4bd2d9b4bb38d3455d0e3e1f23775046e2419925`（L1-19 collab/p07-l1-19-expedition-bags-r1）
- 远端分支：`collab/mod-27-loan-host-r1`，草稿 PR 目标 `collab/p07-l1-19-expedition-bags-r1`，候选勿合并
- 目标：取 MOD-16 3ab206576 的 core/run/mod_16/、专属测试工具与 UID；准备页、换包框、出发确认和 begin 读同一有效借包配置
- 允许写入范围：本文件与同级 `MOD-27-evidence/`（含 `.gdignore`）；取件文件；ui/game/setup_screen.gd、ui/game/p07_expedition_bags_box.gd、core/run/game_flow.gd 的借包调用点；core/run/mod_27/；新增 `test_mod_27_*`、`tools/mod_27_*` 及 UID。不改公共设置页、存档结构、实际归还算法或 MOD-14
- 交件点：A1 有效值接线 + 测试；A2 出发凭据、回滚与重登

## 交件 A1 + A2（r1）

- 取件 `99e89cc85`：MOD-16 `3ab206576` 的 core/run/mod_16/（keys / rules / depart / host）、tests/run/test_mod_16_loan.gd、tests/ui/test_mod_16_loan_flow.gd、tools/mod_16_loan.gd 与 UID，原样，不带工作记录。
- 代码 `0d70c5bc7`：
  - `GameFlow.loan_cfg()` / `loan_eff(角色, 章)` / `loan_on(角色, 章)` = `Mod16LoanKeys.resolve(原配置, 开发覆盖)` + `effective(…, 角色, 教程)`。注入点：`loan_dev`（键 → 真假，只能关，只在内存）、`loan_switch`（返回原配置值，可坏；缺 = settings.expedition_bags）。都不写设置文件，不改 `settings.expedition_bags`。
  - `begin` 记趟改读 `loan_on`。准备页 `loans_on` 改读 `flow.loan_on`（首赠、自动摆包架里的包、选人页预览、换章切换借包框都跟着）。首赠和摆包段原样（与 `Mod16LoanRules.prepare` 等价，没替换）。
  - 换包框 `P07ExpeditionBagsBox` 第 5 个参数是有效值回调，五种动作走 `Mod16LoanRules.step`：关着整步拒绝、棋盘不动，框里写「这一趟不借包。」。旧四参构造仍可用，按开着走。
  - `core/run/mod_27/mod27_loan_gate.gd` `Mod27LoanGate`：MOD-16 判定上加存档位、已结算局数、当前局号。`why(旧, 现)` 先比局号（变了 = 这份确认已经出发过），再比档位、局数，再交 MOD-16 `stale` / `page_why`。局号、档位、局数都在档里，重开页面、二次登录同样作废，不靠窗口里的已提交集合（MOD-16 的 `_done`）。
  - 准备页：原出发不加确认。按「出发」那一刻拿判定（`loan_ticket()`），出征简报之后的真出发走 `submit(判定)`；界面和直接提交都走 `submit`。作废时先拒，只在角色、章、借包开关、关着却摆着借包这四种时按有效值重摆（`choose_character`），其余只拒不动棋盘。玩家看到的只有一句：「出发前情况变了，请看一下再出发。」/「借包有变，棋盘已按现在的规则重摆好了，请看一下再出发。」/「已经出发过，不能再用同一次确认。」
  - 写档失败沿用 begin 整份退回，同一判定可重交，只记一趟。
- 测试 `tests/ui/test_mod_27_loan_host.gd`（44 项）：
  - frame_one_value：三名适格角色准备页与 flow 同值；教程、其他角色、坏原配置、坏覆盖、覆盖「开」不绕过原配置关、覆盖关不动内存原配置。
  - frame_dev_off_depart：覆盖关时没有借包框、自有包摆上、首赠只发一次；出发不记趟，设置文件 md5 不变；下一页不再发首赠。
  - frame_box_off：中途关，卸下 / 放回 / 恢复 / 换自有 / 预览都拒绝，快照一格不动；旧回调照常。
  - frame_stale：挪了东西只拒不重摆；关新借拒绝并重摆，自有物一件不少；关着出发不记趟。
  - frame_rollback_resend：写档失败不记趟、同判定仍算数、重交出发记一趟、再交不出发；二次登录读档后旧判定作废；停用后撤离借包不进包架仓库；下一趟停用不借；重新打开时旧判定作废并重摆第 2 趟。
- 实际入口截图 [MOD-27-evidence](MOD-27-evidence/)（`tools/mod_27_loan_shot.gd <dir> zh|en`，中英各 5 张，真实鼠标点「卸下」「确认卸下」「继续」「出发」，挑旗用 pick_spawn）：开着 → 关后卸下被拒 → 旧判定提交被拒并重摆 → 地图页 → 进局不记趟，设置文件 md5 不变。工具退出 0。
- 原三套 expedition_bags 测试与 MOD-16 两套照过（323 项）。

### 留给 Codex

1. 关着的时候借包框整块不显示（原逻辑），所以开着的页面中途关掉时，框还在、按钮还亮，按了才说「这一趟不借包」。出发时会被拒并重摆。要不要在关掉那一刻就重摆这一页？我没做，因为没有设置变化的通知，要轮询。
2. MOD-16 的 `Mod16LoanHost`（临时改内存原配置的替身）还留着，只有它自己的测试用。正式接线不再用它，要不要删由你定。

### 全量

代码 0d70c5bc7 全量：490 个套件 67777 项断言全部通过，退出 0（约 2250 秒）。静态警告 3 条，都是基线已有的 tools/field_kit/bake.gd，本卡 0 条。
