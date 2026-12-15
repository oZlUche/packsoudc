# P06-2、P06-3 与 P06-4B · 保护、遗失行囊与追索期限

2026-12-15 · 主 Codex · [交接决定](../../collaboration/推进/acceptance.md) · [C1～C12](../../collaboration/推进/P06.md)

**正常路线可接 P06-4。** 按各自代码提交独立检查差异和运行已有定向套件。三个版本未合流，不能把断言合计当作一份完整候选的回归结论。

## 独立运行

Godot `4.7.1.stable.official.a13da4feb`。每个 SHA 分别导出 assets、core、data、project.godot、tests、tools、ui，隔离 HOME、XDG 目录与 TMPDIR。三次 `godot --headless --path . --import` 均退出 0。每个套件在对应导出根目录运行 `godot --headless --path . --script res://tests/run_tests.gd -- /<文件名>`。

| 代码与简报 | 文件名 | 命中断言 | 退出码 |
|---|---|---:|---:|
| [5b83712af](https://github.com/oZlUche/packsoudc/commit/5b83712af4f91023961837bc20f09085207f5359) · [#1403](https://github.com/oZlUche/packsoudc/blob/d23e488d0/docs/collaboration/推进/2026-12-15-claude-1-P06-2-protection.md) | test_p06_protection.gd | 59 | 0 |
| [e123155b5](https://github.com/oZlUche/packsoudc/commit/e123155b540fbb88ece88fd3ad11204479d48919) · [#1407](https://github.com/oZlUche/packsoudc/blob/056619bb9/docs/collaboration/推进/2026-12-15-claude-1-P06-3-lost-pack.md) | test_p06_lost_pack.gd | 45 | 0 |
| 同一 e123155b5，筛选模块、专属测试和两个 UID 与 f263125d3 无差异 | test_p06_loss_selector.gd | 236 | 0 |
| [cd516c654](https://github.com/oZlUche/packsoudc/commit/cd516c654c19b11c40fcd4c5f2c99a332513f786) · [#1408](https://github.com/oZlUche/packsoudc/blob/f0d52305c/docs/collaboration/推进/工作中/claude-2/P06-4B.md) | test_p06_recovery_window.gd | 576 | 0 |

- **C3、C4 部分。** 试验开关开启，种子 1。空匣战败仍消耗，双匣仅最低编号生效，保护堆叠数量 3。正常强制撤离保留匣与内容。旧包落地后战败、穿戴战败与落地撤离均核对包架，穿戴战败不保护内物。试验配发不代表正式来源。
- **C5、C10 部分。** 测试辅助放置实物，甲从匣中远程托付，乙留匣，丙为地面合格装备。调用战败与 GameFlow 恢复，四项去向依次为 entrusted、sacrificed、lost_pack、box_used。丙不在普通损失与仓库等处，品质保留、临时层清除。已有记录再败不覆盖，另测多候选、关闭、无候选、独有占用。两次 JSON 往返、缺键旧档与未知定义属于序列化验证，未模拟断电。
- **C6、C7 规则部分。** 单模块重放原趟、异章、未放置均不扣，A 放置余 2、复入不再扣，B 放置余 1，C 放置余 0。仍可取回，或未取离章到期。验证 1 次及 4 次配置。此处满包是 noop 输入，地图与真实拾取仍待 [#1413](https://github.com/oZlUche/packsoudc/pull/1413)。

## 战败画面与日志

在 e123155b5 运行 `PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --fixed-fps 15 --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p06/protection_shot.gd -- "$TMPDIR/slow" zh`，英文换 large 与 en。首轮未固定帧率的两次进程退出 0，但第 200 帧账单仍在展开，弃用。固定后两次均退出 0。中英画面均可读到带出 0、匣送回 2 件并消耗、回架 1 只、穿甲锥（Armor Piercer）可在下次同章找回。工具放置样本并限制候选，未验证自然掉落。

共享截图目录未挂载，按索引约定不提交截图。最终战败帧 SHA-256 如下。

```text
5170041a026d6b55656903f14fc3d6100fc057423d7acc4497f01f8e267414c3  p06_protect_zh_medium_3_ledger.png
928c9ebb465b7bb08adaa360b5cc7595316f1671aaf5b8d22782b73aa1fcd4d5  p06_protect_en_large_3_ledger.png
```

四套件均报告跳过 0、套件内未覆盖 0。保护和遗失退出时有 ObjectDB 及 4200 项资源未释放日志。图形环境有 V-Sync 与退出时 GL 释放提示。未见脚本错误。模拟战败的 FAIL true 表示成功触发战败。

## 交接与未测

- [QA-Loss-Conflict](../../collaboration/qa/未解决区/QA-Loss-Conflict.md) 依据简报与静态差异提交，未证实普通玩家可触发。[QA-Window-State](../../collaboration/qa/未解决区/QA-Window-State.md) 的异常终态引用检验线独立结果，未重跑。两项均局部保留。
- Claude 报告旧 b41311ea1 全量因禁用来源引用失败，调整名单后的 e123155b5 只复跑相关套件。保护全量及窗口快速档自报因既有静态警告退出 1。本轮未跑全量。名单、永久词条与附魔、跨进程及相关覆盖交 [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md)。
- 正式来源、空匣出发提示、逐件战败页、追索到再撤离、重建、完整认证与破产路线、全部字号及编辑器均未在本轮验完。真人与实机待集中验证。未合并开发候选。
