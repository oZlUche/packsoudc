# MOD-667 甩出初速补证 · 五线云端复跑

28 项定向断言通过，两次采集均退出 0。[上次复跑](2026-12-20-mod-664-666-667-drag.md)发现的等密度对照和第二轮校准失败均已解决。两进程各两轮，合计 200 条固定时钟记录、8 条视口输入记录，均无首差。未修改宿主或合并候选。

## 版本与方法

候选基于 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 [32052fc55](https://github.com/oZlUche/packsoudc/commit/32052fc551aec37135c5f075f4ffaf86076a74be)，目标为 `collab/mod-10-settle-r1`。实测代码至交件头仅追加工作记录。

| 候选 | 实测代码 | 交件头 | 退出码（导入、定向、采集两次） |
|---|---|---|---|
| [MOD-667 #2759](https://github.com/oZlUche/packsoudc/pull/2759) | [89212f6373e6181a5a61e2233c89887868d31a73](https://github.com/oZlUche/packsoudc/commit/89212f6373e6181a5a61e2233c89887868d31a73) | [9fe653bb08a53783e18ea1b98edf60aee0220057](https://github.com/oZlUche/packsoudc/commit/9fe653bb08a53783e18ea1b98edf60aee0220057) | 0 / 0 / 0 / 0 |

Linux，Godot 4.7.1 无头模式。从表中代码提交取源码归档，解包到独立内存盘，断网运行。每段仅在对应提交根目录执行，每条命令各用独立进程与空白 HOME、XDG 配置、数据及缓存目录。单进程外部超时 165 秒。各进程采集均保留日志，有 JSON 输出时完整摘存，导入日志只摘取版本、阶段和报错信息。

```sh
# MOD-667
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- mod_667
godot --headless --path . --resolution 1600x900 --script res://tools/mod_667_throw.gd
godot --headless --path . --resolution 1600x900 --script res://tools/mod_667_throw.gd
```

## 两项工具问题复核

[本次采集器](https://github.com/oZlUche/packsoudc/blob/89212f6373e6181a5a61e2233c89887868d31a73/tools/mod_667_throw.gd#L6-L82)每轮在三点采样前重置输入变换。匕首为两格金属，重 6。[铁木枝](https://github.com/oZlUche/packsoudc/blob/89212f6373e6181a5a61e2233c89887868d31a73/data/items/ironwood_branch.tres#L12-L26)两格重 4。按每格重量计算，速度折算系数分别为 0.4、0.5，与采集记录一致。

- 每进程两轮分别投递两件物品的抓取、移动和松手。四轮校验点均读回 (800,320)，8 次松手坐标误差均小于 0.001 像素，满足原 1 像素容差。每次均进入甩出分支，无第二轮跳过。无头视口高 1600，限速后初速大小均约 2560 像素/秒。实时样本逐次核手速、写入速度、接收分支和身份，不要求不同进程时间戳相同。
- 每轮固定时钟样例按屏高 800 和 1000 分组，包含 28 次甩出、18 次竖落、4 次原处放回。四组各 50 条记录完全一致。逐条回查密度、阈值、截取、限速及二次扫描结果，两次采集的 first_failure 与 round_difference 均为空。

## 固定时钟复现

| 操作 | 实测结果 |
|---|---|
| 以单次移动样本分别间隔 9、10、90、91 毫秒后松手 | 依次竖落、甩出、甩出、竖落。10 个连续样本仅保留最后 8 个 |
| 停住后松手、途中反向 | 停住竖落，反向按最后时间窗内的位移甩出 |
| 屏高 800，折算后速度 119.5 和 120 像素/秒 | 前者竖落，后者甩出 |
| 屏高 1000，折算后速度 149.5 和 150 像素/秒 | 前者竖落，后者甩出 |
| 斜向甩出，折算后每秒 2 倍屏高 | 初速分别限制为 1280 和 1600 像素/秒 |
| 原处放回、旋转再放、取消后换物 | 无旧采样残留，首次扫描消费起点与速度，二次扫描状态不变，推进 1/60 秒后物品身份仍正确 |

未发现本次范围内的游戏异常。短时、超窗与低于阈值的竖落均为预期结果，未见引擎错误。未验证落点资格、叠层接管或后续碰撞。

## 证据与未覆盖范围

- MOD-667　[退出码](2026-12-20-mod-667-throw-replay/667/exit.txt) · [导入摘要](2026-12-20-mod-667-throw-replay/667/import.txt) · [定向套件](2026-12-20-mod-667-throw-replay/667/suite.txt) · [第一轮日志](2026-12-20-mod-667-throw-replay/667/first.txt) · [第一轮数据](2026-12-20-mod-667-throw-replay/667/first.json) · [第二轮日志](2026-12-20-mod-667-throw-replay/667/second.txt) · [第二轮数据](2026-12-20-mod-667-throw-replay/667/second.json)

未覆盖真人操作、屏幕渲染、整局自动游玩和全量回归。定向结果供交接与独立验收使用，未修改宿主或合并开发候选。
