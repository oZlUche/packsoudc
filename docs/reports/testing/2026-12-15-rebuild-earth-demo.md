# 2026-12-15 · 重建资格说明和大地双盾演示

主 Codex 独立核验两个开发分支。仅通过重建资格说明的正常路线和双盾练习原型，未放行制造交易、实战发现或阶段交付。[3B 简报](https://github.com/oZlUche/packsoudc/blob/ebb2b79c6/docs/collaboration/推进/2026-12-15-claude-1-P06-3B-loss-ledger.md) 未改变已测实现，沿用[前次结果](2026-12-15-loss-ledger-discovery.md)。

| 候选与基线 | 本次实测 SHA | 套件筛选 | 实测结果 |
|---|---|---|---|
| [P06-5 #1418](https://github.com/oZlUche/packsoudc/pull/1418) 从 `4f603a520` 接入 5A | `e0fc7c49bc4b4e422b63ed7632abe84ac821f175` | `/test_p06_rebuild` | 资格 138、接入 44，共 182 项断言通过，退出 0 |
| [P07-1C #1427](https://github.com/oZlUche/packsoudc/pull/1427) 基于 `fed319a98` | `a7ba4500b3eea36a4aaad7d52b097064cc36b521` | `/test_p07_earth_demo.gd` | 1 套件 512 项断言通过，退出 0 |

使用 Godot `4.7.1.stable.official.a13da4feb`。每个 SHA 独立导出 assets、core、data、project.godot、tests、tools、ui，复制已导入资源缓存，隔离 HOME、XDG 和临时目录。分别执行 `godot --headless --path <项目> --import` 和 `godot --headless --path <项目> --script res://tests/run_tests.gd -- <套件筛选>`。导入均退出 0。各命中套件均报跳过 0、未覆盖 0，范围限本次定向。

## P06-5 · 哪件还可以找回，哪件可以重建

- 对照 `57c011f45`，5A 模块、专属测试和 UID 一致。[接入测试](https://github.com/oZlUche/packsoudc/blob/e0fc7c49b/tests/run/test_p06_rebuild.gd) 从名单取一件独一装备，预置到地面后战败，得到等待追索登记。预设只余一次，重新出发到达落点，余次为零仍处于本局可取状态。拾取、强制撤离后显示已取回，仓库占用。查询前后局外数据不变。
- 待领用手动移入待领数组构造。到期用三条不同扣次记录、零余次、无进行中远征和空占用构造，结果允许重建。缺依据、已用旧键和重复独一物均不能获得资格。中英文可列出待领和仓库两处占用。另预置一条到期记录，实际触发下一次战败，新旧登记均保留，序列化往返一致，查询不改账。
- 尚未验证真实满仓、连续三趟不取、旧键重复扣次与损坏数据合流、制造扣款发货。检验线另用损坏样本复现扣次记录误判，沿 [QA-Rebuild-Trail](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7739319215) 处理。真实路径缺口见 [QA-Rebuild-Integration](../../collaboration/qa/未解决区/QA-Rebuild-Integration.md)。[检验线 #1431](https://github.com/oZlUche/packsoudc/pull/1431) 的追索复测属于另一候选，不能外推到本次分支。

## P07-1C · 两种摆法与模拟领悟

核对 `4004789c6` 引入的 1A、1B 模块、专属测试及 UID 与 `e579724fd`、`16f0c2e7d` 一致。演示增量限独立窗口、控制器、工具、测试和 UID。使用[演示工具](https://github.com/oZlUche/packsoudc/blob/a7ba4500b/tools/p07/earth_demo.gd)默认种子 20261215。

1. 免费试摆。起手 A 在边缘，自得 2。悬停预告受益者但不落子。把 A 移到 (1, 2) 与 B 共边，两面各得 1。试用后 A 得 0、B 得 2，两面格挡合计不变。移开、撤销、重置均符合预期。
2. 模拟远征。只给自己不触发。普通传递后下一次选牌可接受试用，实际给邻盾多 1 点才发现。战败保留练习档发现，开启偏好只影响下一趟，已发现后不再弹首次试用。跳过、无增益和拒绝借用事件另由套件覆盖。
3. 两份练习互不影响。关闭销毁练习数据。套件比较局外物品与钱包、测试存档文件、UID、随机流和同种子下一次正式选牌。回放调用窗口拖放处理与按钮信号，不代表真实硬件输入或正式局内战斗。

### 自动回放与画面

从演示项目目录运行以下命令。图形参数分别取 zh、en 和 small、medium、large，每组单独输出。

```sh
godot --headless --path . --script res://tools/p07/earth_demo.gd -- --replay
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p07/earth_demo.gd -- --replay --shot="$out" --lang="$lang"
```

| 方式 | 退出码 | 核对 |
|---|---|---|
| 无头 | 0 | 19 步，0 差异，UID 与全局随机流一致 |
| 中文小、中、大 | 0 / 0 / 0 | 每组 19 步，0 差异，18 帧 |
| 英文小、中、大 | 0 / 0 / 0 | 每组 19 步，0 差异，18 帧 |

用 Mesa llvmpipe 自动渲染，抽看六组的第 3、4、12、14、18 步。试用前后两盾数值和受益标识可对照，模拟领悟后状态更新。大字号右栏有滚动条，按钮另排，未逐行核对滚动后的全部说明。工具输出共 108 张图，共享截图目录未挂载，图片未入库。以下为大字号关键帧 SHA-256，供对应原图辨识。

- 中文试用第 4 步 `da7306abf88fcf4b76f5b41f1314415c19bb59d82cb611e1a440f764167b8186`
- 英文领悟第 14 步 `7a7426d73a8ed769de7bd98c984fc04afceec6b0bba1e36e314c204c2406521b`

## 工具与未覆盖项

首次图形启动未找到 xvfb-run，退出 127，未启动游戏。将已安装的 Xvfb 目录加入 PATH 后六组均成功。无头套件退出仍有 ObjectDB 和资源清理报错，5 为 4,265 个资源，1C 为 3,455 个。图形日志另有 VSync 不支持和纹理、RID 释放提示，尚未定位来源。未将清理日志当作断言失败或已修复。未跑阶段全量、静态告警扫描、真人或实机验证。未接正式万神院、真实战报、跨局发现及出征配置。
