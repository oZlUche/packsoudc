# P07 · 无信者质变演练与万神院暂避

2026-12-16 · 主线独立定向验收。两份候选分别导出，未合流。Godot `4.7.1.stable.official.a13da4feb`，Linux，隔离 HOME、XDG 数据、配置、缓存与临时目录。图形使用 Xvfb、OpenGL 3 和 Dummy 音频。以下链接中的截图和简报来自开发分支，本次另行生成并抽看关键帧，未提交截图。当前环境没有挂载共享证据目录。

## P07-1T · 先选哪张确实有区别

[#1519](https://github.com/oZlUche/packsoudc/pull/1519) · [交接](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T.md) · [重放](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/replay.md) · [报价表](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/table.md)。核对 1J `9c4e7170c` 至 `623894f380bc345ffced5a423563577c048fa19d` 的演练、入口、窗口和两套测试。交件 `004c22148` 未改变受测代码。**选牌与有收益的抵价演练通过，已抵足的分支待修订。**

### 复跑与结果

- `bash tools/test.sh --focus /test_p07_faithless_choice` 退出 0。核心 146、界面 353，共 499 项断言通过。覆盖待选位来源、排除其他身份、预览取消、通用回退、重复支付、次数不足、不求饶和副本读回。01P2、01S2 可结算，01P1、01P3、01P4、01S1、01S3、01S4 只核展示与不可选，不计效果通过。
- `godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --replay --lang=zh` 及 en 各 22 步，均 0 不符、退出 0。原样例、编号计数、全局随机状态及隔离 user:// 文件集合不变。起点没有现存玩家文件。
- 同一入口改传 `-- --table=<临时文件>` 退出 0，与上链表格逐字节相同。图形版去掉 `--headless`，加 `--audio-driver Dummy --rendering-driver opengl3`，在脚本参数加 `--shot=<目录>`。中英 × PACKSDC_TEXT_SIZE=small/medium/large，六次各 22 步、0 不符、21 帧、退出 0。抽看第 13 帧，[中文](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/p07_1t_zh_large_13_haggle_on.jpg)和[英文](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/p07_1t_en_large_13_haggle_on.jpg)均显示多出 7、不找零和余次变化。英文大号首屏底部只露出成交按钮的上沿，不能由截图断言滚动后可操作。
- 种子 7，6、12、18 级依次放碎水晶、陶俑、细毛皮，原报价每次 30。先谈判、后讨价、再通用，补金为 20 / 0 / 0，剩余偷袭 3 / 2 / 1。交换前两张后补 11 / 0 / 0，剩 2 / 1 / 0。全选通用补 23 / 12 / 12，始终剩 3 次。先拿讨价能在第一次少付 9 金，代价是比谈判路线多用一次偷袭。
- 纯规则用例原价 100、估价 40，无牌、谈判、讨价、两者同用应付 60 / 40 / 20 / 0。原价 30、单件 18，谈判额外抵 7，讨价面值 12、实际只省 5。两件各 18 时不开讨价就应付 0。表格与[扣次分支](https://github.com/oZlUche/packsoudc/blob/623894f380bc345ffced5a423563577c048fa19d/core/run/faith/p07_faithless_choice.gd#L614-L682)说明现版仍可白扣一次。未另点双件成交，交 [QA-Faithless-Choice](../../collaboration/qa/未解决区/QA-Faithless-Choice.md) 接手。

### 适用范围

真实新局副本使用 LevelModule、NodeEvents 的开价、估值、支付与拒绝，以及 RunSave。明确无信、300 金和物品、升级推进、普通点败仗、同点再次落败均为演练输入。临时改报价、手扣次数、读回加章号只验证演练。真实身份、正式质变记录、精英与猎手实际合并、真实换章、休息补次和实局支付留给 [L1-04](../../collaboration/推进/发布/P07-L1-04.md)。

开发方另报快速档 443 套、61,137 项断言通过，进程退出 **1**，报告归因为独占窗口 5 条错误与 bake.gd 3 条警告。12 处变异均被检出也仅引用开发记录。主线未复跑快速档或变异。

## P07-L1-01 · 万神院偏好随出征固定

[#1525](https://github.com/oZlUche/packsoudc/pull/1525) · [简报](https://github.com/oZlUche/packsoudc/blob/8996e5d9f18d0a193391817bc186e2f18b27c389/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-01-earth-avoid.md) · [开发图](https://github.com/oZlUche/packsoudc/tree/8996e5d9f18d0a193391817bc186e2f18b27c389/docs/reports/testing/evidence/2026-12-16-p07-l1-01-earth-avoid)。1F `5a9e80cba` 至 `083649ef1a431d66248b0fc16e4cb1320955abd7`，核对偏好写入、出发复制、RunState 读回、LevelModule 初抽与重选、1Q 判定调用及选牌说明。交件 `8996e5d9f` 仅改两份文档。**A1 通过，A2 的保存、恢复及续局主路径通过，余项交检验线。**

- `bash tools/test.sh --focus /test_p07_earth_avoid` 两套共 95 项断言通过，退出 0。两张样例牌以实际 ID `god_earth_thick`（厚实）、`god_earth_refine`（提炼）为准。
- A1 种子 301。走开局质变、两批非空普通发牌、取牌和一次重选。表中省去神牌的 `god_earth_` 前缀。暂避厚实的路线改变了其他牌，说明先过滤会改变原抽取区间。暂避当时不够资格的提炼与不配置逐张相同。

| 等级与资格数 | 不配置及提炼 miss | 厚实 applied | 三路抽取计数 |
|---|---|---|---|
| 2 级，25 | strive、card_hp_flat、jade | sisyphus、card_hp_flat、heavy | 2 / 2 / 2 |
| 3 级，24 | compress、grounded、card_stamina_flat | camp、gem、card_stamina_flat | 3 / 3 / 3 |

重选后三路计数对照、重选用量对照、局内随机流及移除隔离检查通过。短池暂停和离开大地停用为受控状态验证。两批默认结果都未抽中厚实，不能单凭这两行证明本应抽中的厚实已被挡住。

- A2 种子 38。模拟不可写，失败保留原偏好，重试成功。候选开关开启，真实出发后将账号偏好换为冲撞，续局仍保留厚实、原说明与熟练、压缩、冲撞三张。恢复默认后下一趟不写快照。旧档缺字段、失效值和关开关走默认路径。
- 图形复跑 `godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_earth_avoid_shot.gd -- <目录> zh` 及 en，同上三档。六组各 4 帧、退出 0。工具预置已发现分担，用按钮信号选厚实，模拟换成冲撞失败，重试后再选回厚实出发。六份日志一致，二级发 `card_weapon_cost / god_earth_compress / god_earth_ram`。抽看英文大号失败页，Retry 可见，左侧仍有中文。中文大号二级选牌的说明在三张牌上方。

### 日志及尚未验证

- 两次定向脚本均报 SCRIPT ERROR 0、非预期 ERROR 0。暂避的无头收尾有 ObjectDB 及 5,132 项资源仍在使用的日志。暂避六次图形退出均有纹理泄漏、4 个 RID、5,118 项资源仍在使用和 RenderingServer 空值日志。未确认影响游玩，不能写成零错误。写盘失败是人为构造的负向场景。
- [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 续核特殊批次、移除补牌、跨偏好隔离、同起点命中对照、语言与工具收尾。开发方完整测试用的是较早的 `866bd27bf`（450 套、61,431 项、退出 **1**，含当时 6 条新增警告）。开发方称后版只剩原有 3 条 bake 警告，不能据此推定新版本全量通过。
- 两份均只作开发接入判断。未跑合流全量，未验真人操作、实机、手柄、触控或其他分辨率。阶段全量由排查线按最终版本执行。[设计答复与后续分工](../../collaboration/推进/acceptance.md#faithless-choice)。
