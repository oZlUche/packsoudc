# 同种子出发、休息点铸牌与读取保护

2026-12-18 · [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-forge-2128) · 协作基线 `0ac2a8aafdbf1ee33e7a17ed0251920e6ac17d02`。宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c986f411a8bd9e5204ff26a802deb6fc55b8dfbd`。各候选分别在独立副本运行，未合流，未放行。

## P1 · MOD-208 休息点自动档缺铸牌

[操作和重读日志](evidence/2026-12-18-qa-preset-forge-207/forge.txt) · [#2128](https://github.com/oZlUche/packsoudc/pull/2128) `c0420ac6f218911d4ca53f4eaaf0a4594c9bc7a5` 只验证候选模块，未替代宿主。

1. 种子 1，出生点 11，走到休息点 10 打开炉。测试构造三件不同实物 knife、antler、cleaver 放入仓库，UID 7、8、9，继承值 10、11、12。先保存。
2. 在 ForgeScreen 逐件 put_in，再 forge。输出槽有 UID 10、继承值 33 的铸牌。未手取即 to_map，内存仍持有成品。
3. 分别把各时间点的档案交给新 GameFlow 续局。铸前能恢复三件，炉未用。铸后和回图后的自动档逐字节一致，均为三件已扣、炉已用、铸牌零枚。预期这时已有唯一成品。回图再主动保存，或另一次 save_and_quit 成功后，均读回一枚 UID 10、继承值 33 的成品。

风险限于下一次成功保存前从该自动档恢复。没有模拟进程强退。core/run/game_flow.gd 的 forge_token 先保存，ui/game/forge_screen.gd 随后接收成品，回图收取后未同步该档。建议在扣料熄炉时一并持久化唯一成品归属，接入后复测手取、直接回图、连续读回与失败重试。错容器和重复 UID 直调未测。

[铸前](evidence/2026-12-18-qa-preset-forge-207/before.json.gz.b64.txt) · [铸后与回图](evidence/2026-12-18-qa-preset-forge-207/returned.json.gz.b64.txt) · [主动保存后](evidence/2026-12-18-qa-preset-forge-207/saved.json.gz.b64.txt)。隔离测试档。以 `base64 -d returned.json.gz.b64.txt | gzip -dc > returned.json` 解包，其余同理。SHA-256 见操作日志末尾。

## 玩家路线对照

[对局脚本与逐场记录](evidence/2026-12-18-qa-preset-forge-207/trips.txt)。测试夹具开放预设、营地 500 金、携款 0。andreus、free_mode、种子 7，经过出发页选择预设、预览、选点和出发，按测试辅助函数寻路与自动选择。短线 3→2→1→12→22，长线 3→2→3→4→5→6→5→4→3→14→13→22。

|路线与预设|实扣|战斗秒数|搜索次数|带回金币|物品数|结算价值|评分|返营余额与读盘|
|---|---:|---|---:|---:|---:|---:|---:|---:|
|短线 防御|0|10|1|10|12|329|441|510|
|短线 游侠|92|9|1|10|12|248|416|418|
|长线 防御|0|10+20+10|2|42|17|398|836|542|
|长线 游侠|92|9+12+6|2|42|20|339|833|450|

四局全胜撤离，各记一次历史，余额均等于初始减实扣加金币。结算价值未当作现金。长线多得 32 金，游侠在长线节约 13 秒，短线仅节约 1 秒。单种子不足以判断定价。建议后续用高压战败路线对照生存收益。

## 注入边界和候选

- [预设与结算日志](evidence/2026-12-18-qa-preset-forge-207/quote.txt) · [#2106](https://github.com/oZlUche/packsoudc/pull/2106) `c7f22eaa4272a69c292a07e2c1cb805abb131a55`。MOD-195 候选定向通过。宿主单独在预览后强制价格翻倍，按钮仍示 92，出发扣 184，余 316。另清空章节列表仍能按缓存出发。直传价格 1 实扣 1，无效生成器拒绝且保留 500。#2099 未证实玩家可自然改变列表。#2104 旧档删 run_id 后读取补齐，直接重复吸收空 ID 结果会重复加钱，有 ID 时同一 ID 只记一次。未证实正式入口能生成空 ID 重结。以上保留原单。
- [切档按钮日志](evidence/2026-12-18-qa-preset-forge-207/slot.txt) · [#2129](https://github.com/oZlUche/packsoudc/pull/2129) `7f79732fd1ea6056ff554c22350e88704256ec46`。A 盘上 111、内存 999，B 为 222。以目录占用临时写入位置，同档继续保留内存，重启仍为 111。跨档返回 source_write_failed，留在 A 和选档页。解除后重试到 B，重读 A 为 999。正常写入对照通过。未验提示可读性、新建或删除。

## 执行与限制

Godot 4.7.1.stable.official.a13da4feb。每次隔离 HOME 和 XDG 数据、配置、缓存。候选导入退出 0。脚本按日志分隔行取出放入对应临时项目根目录。以下省略公共前缀 `timeout 135 godot --path <副本> --headless`。

- #2106、#2128、#2129 分别运行 `-s res://tests/run_tests.gd -- test_mod_195`、同命令换为 `test_mod_208`、`test_mod_207 test_mod_192`。32、60、114 项通过，各失败、跳过、套件报告未覆盖均 0，退出均 0。
- #1838 用 `--fixed-fps 30 -s res://forge2.gd` 和 forgequit.gd，均退出 0。初稿 forgeQA.gd 在界面就绪前调用空对象，超时 124，属探针失败，已等待界面后复核。
- #1838 用 `-s res://trip.gd -- ranger 7` 探路，`-s res://pair.gd -- free 7 2 6 22` 对照 ranger，短线去掉 6。另跑 `-s res://quoteqa.gd`、stale.gd 与 priceonly.gd（后两者加 `-- ranger 7`）。#2129 用 `-s res://button129.gd`。均退出 0，业务结果按日志单列。
- 坏 JSON 和无效生成器为负例。退出时 ObjectDB、资源和 RID 残留见原日志，未据此认定迟到写入或关闭 #2127。未做阶段全量、全道具、多语言多字号图形、真人及实机验证。
