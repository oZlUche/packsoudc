# 战斗归档与配装校准独立核查

2026-12-19 · [原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-archive-calibration) · main 16efb830a · [#1838 宿主](https://github.com/oZlUche/packsoudc/commit/0c8123e0a3aef9e40d1582c2c22afd79330cb4ed)。隔离副本从 30ddb13dc 补齐 #2293、#2294 的代码和测试差异。下列 PR 为移交来源，结论取自宿主独立探针。未作阶段放行。

## MOD-364 · #2321 · [归档脚本及日志](evidence/2026-12-19-qa-archive-calibration/archive.txt)

新建隔离 user://synthetic364，构造 seed 7、节点 1、free_mode、raider，场次 i 用时 i 秒，落盘值 i × 10000。逐次 BattleTraceWriter.write 后 flush，核回调、三件套和内容。没有使用默认目录或真实档。

| 输入 | 预期与实测 |
|---|---|
| 连写三场留二 | 正确保留第 2、3 场 |
| 同秒十场先留十再清至一 | 应留第 10 场，实际留第 9 场。模拟文件名也留 stamp-9.txt，字典序下 -9 排在 -10 后 |
| 同秒逐场留一 | 留第 2 场。无后缀主干被复用后又清掉，第 10 次回调一次，返回路径对应的三个文件均不存在 |
| 混放自造文本 | 0000_notes.txt 在上限二时首场字节不变，第二场后消失。仅预置同主干文本时首场覆盖原文。清理计入单独文本，选名仅避让两种 JSON 文件 |
| 文件占据目录位置 | 预期负例，返回非空拟写路径，无法打开 jsonl，零回调、零产物，阻挡文件哈希不变。异步返回路径不能证明写入成功 |

建议先核专用目录的保留规则，按写入次序保留最新完整场次，碰撞时避让已有文本。小上限与混放均为构造条件，未验证默认上限 200 下自然对局频率，未发现玩家进度丢失证据。

## 配装与战斗 · [脚本及逐场资源](evidence/2026-12-19-qa-archive-calibration/board.txt)

- MOD-350 #2315。种子 7，双方 100 HP，对手长剑，限时 30 秒。对照 BattleFactor.without_item 与棋盘移件后重编。长剑加短剑移除短剑，两路均 8 秒胜、余 15 HP。魔法杖加火晶石移除火晶石，直接按 UID 删除仍保留 load_steps，6 秒胜、余 43 HP。棋盘重编 9.6 秒败、余 0 HP。工具已提示不重算邻接，评估实际换装应取重编结果。未核真实套装或正式对局入口。
- MOD-349 #2313。blade 搭 drill 或 phalera 在 DummyBuilder.build 后重编，scoped 条目从 1 降至 0，属性不同，估算 DPS 相同。普通 blade 对照一致，blade 加 sun 未见 axes。人工注入 attack_speed +5 后重建丢失该轴，估算均 25.1667 DPS，种子 7 实战分别 3.1304 秒余 176 HP、3.6 秒余 148 HP，均胜。当前采集快照未写这两类字段，注入结果不能外推到常规采集。
- MOD-361 #2327。standard_ruins、marcus、burst/2/1 选六件，放下五件非包物品，bonesteel_spear 留在未放列表。初始三包含指定额外皮包，未见另加备用包滞留。shield/0/0 保底将 bandage_roll 换成 twin_blades，保留 brass_plating，无漏件。人工无效流派 nope/1/0 将 salted_meat 换为 steel_axe。

## 离线统计 · [脚本及原始读回](evidence/2026-12-19-qa-archive-calibration/summary.txt)

- MOD-356 #2317。种子 1、100 次，三个簇各取 1、NaN、3，均值 2，但 n 和簇数仍为 3，区间含 NaN。无穷值使上界为 NaN。配对各减 0 仍报三对、差 2、区间异常。标签与数值长度 3 对 2 或反向均截到两条、均值 2。缺成员或 null 的配对被排除。建议先统一过滤再计数与抽样。
- MOD-360 #2322。每组九场三胜，CSV 0.333333 与 Markdown 33% 为显示舍入。两者均按字符将 t10 排在 t2 前。p|q/0/t1 在 Markdown 错列，CSV 完整，建议转义竖线。
- MOD-365 #2328。同一 free_mode、种子 7 和运行 ID，显式切换 CalibrationRecorder.record 的 source_override 可在同一文件写入不同来源，未证实自动漂移。ExperimentManifest.stamp 将既有 human、schema 1 改为 synthetic、2。旧行仅带版本时缺失来源与 schema 读回 null，未知来源保留。BalanceExperiment.write 写出六文件，人工三行 synthetic、auto、缺失读回不变，schema 为 2、2、null，清单 schema 读回浮点 1.0。正常 build 标为 synthetic。建议按行保留原始值，来源冲突或缺失单列，不计为真人样本。

## 运行与限制

Godot 4.7.1.stable.official.a13da4feb。每次使用临时 HOME 与 XDG 目录，将证据中对应脚本置于隔离项目根，替换脚本名运行。

```sh
timeout 110 /tmp/Godot_v4.7.1-stable_linux.x86_64 --headless --path /tmp/qa2002/x0c -s res://脚本名.gd
```

arch364、load361、axes349、stat365、set365 退出码均 0。配装探针退出有对象和资源未释放日志，未定位到正式游戏。初稿 board361 常量解析失败退出 1，改用 preload 的 load361 接续。extra365 缺 packs，脚本报错但退出 0，废弃该轮结果，set365 补空数组后重验。归档阻挡警告属预期负例。以上为观察探针，无套件跳过项。未跑全量回归、普通道具全表、中英文多字号图形或完整出发返营路线。真人体验与实机均未测。
