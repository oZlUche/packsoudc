# QA-Earth-Discovery 修复简报（fix-02 · r1）

- 记录：[未解决区/QA-Earth-Discovery](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Earth-Discovery.md)
- 分支：`fix/QA-Earth-Discovery-r1`（基线 `collab/p07-1f-earth-memory-r1` `5a9e80cba`）→ PR 目标 `collab/p07-1f-earth-memory-r1`
- 认领 `cafb2d208`，代码 + 用例 `951ae3766`

## 可达性结论

| 段 | 输入 | 真实接线可达？ | 处理 |
|---|---|---|---|
| 原 1B-1 | 改信太阳后到达的旧大地普通传递 | 现在战报即时结算，正常对局到不了；纯函数层能进 | 防御修：普通传递在当前信仰不是大地时不认（`not_earth`），不记可试用、不占事件键；改信前已取得的机会保留 |
| 原 1B-2 | 局外 甲开 → 乙关 → 重放甲 | 调用方只有万神院开关，按「当前值取反」发请求，不会重放旧值；旧页面回调已另加护栏（见 1F） | 纯函数层要拒绝重放需要给偏好请求加版本号（改存档字段），**交 Codex 裁定**，本轮不改 |
| 1D | 先交 A、再交 B、再重投 A | 每场结果只接收一次，正常到不了 | 防御修：首次接收把场次钉在战报上（`earth_battle`），重投沿用原场次，不会用更新后的累计胜负生成新键 |
| 1F 读档 | 偏好非布尔、窗口键不是字符串、偏好与本局 1B 快照不一致、1B 状态本身坏 | 只有改档/坏档能到 | `load_pref` 要求真布尔 + 本局 1B 状态「已发现且开偏好」，窗口键非字符串清空；`load_state` 不过形状检查按旧档（无试用） |
| 1F 旧面板 | 页面建好后换档，再按旧开关 | 换档会换页面，低可达 | 开关记住建页时的账号，账号变了只刷新页面、不写 |

基线上已有的断言原样保留（`test_p07_earth_discovery` 「old confirm is void」 仍为 `not_accepted`：试用传递在改信时 trial_run 已清空，本身就不认）。

## 用例与命令

- `tests/run/test_qa_earth_discovery.gd` 36 项：改信旧战报 + 对照、两场不同战斗间重投、坏值单元 + `RunState.to_dict/from_dict` 真读档两组
- `tests/ui/test_qa_earth_discovery_ui.gd` 4 项：旧页面开关换档后按下不改新档，新页面照常
- `godot --headless -s res://tests/run_tests.gd -- /test_qa_earth` → 通过 40 项，2 个套件，exit 0
- 回归：`/test_p07_earth` 1160（6 套件）、`/test_p07_1f` 100、`/test_p07_1e` 82、`/test_earth_roles` 41、`/test_god_earth` 126、`/test_font` 42，全部 exit 0
- 变异（各撤一处修复）：撤 1B 4 项失败；撤 1D 钉场次 2；撤 load_state 检查 6；读档不传本局状态 2；撤面板护栏 3
- `bash tools/warnings.sh`：只剩基线已有的 `tools/field_kit/bake.gd` 3 条 INTEGER_DIVISION（#1364 处理），本次 0 条

## 待统一验证 / 未做

- 1E 自然路线（正常移动、战前准备、结算升级、撤离自然触发）：本轮未补，留下一轮
- 两份真实档同名局互切、偏好开关自身写失败：未覆盖
- 写入范围外多改一行：`core/run/run_state.gd` 读档调用处把本局 1B 状态传给 `load_pref`
