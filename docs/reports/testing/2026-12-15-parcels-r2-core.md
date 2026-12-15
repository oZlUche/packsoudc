# P06 新版包裹 · 按图结算与随机落点预验

2026-12-15，主 Codex。两个开发中提交分开检验，未合流。对照 [P06](../../collaboration/推进/P06.md) 与共同基线 `5b83712af`。正常结算样本和独立选点可用于下一步接入。混合冲突暂不签收，未验证实际开包，未放行阶段。

## 独立运行

Linux，Godot 4.7.1.stable.official.a13da4feb。各取对应提交的独立归档，隔离用户目录及缓存，复用导入资源后执行 `godot --headless --path . --import`，均退出 0。下表参数接在 `godot --headless --path . --script res://tests/run_tests.gd --` 后。数字是断言数。

| 候选 | 参数 | 通过 | 跳过 | 退出码 |
|---|---|---:|---:|---:|
| [#1454](https://github.com/oZlUche/packsoudc/pull/1454) `d0d26b5ef611af45bd151b8297c3a160720f78ca` | `/test_p06_map_parcels /test_p06_parcel_ledger` | 105 + 28 | 0 | 0 |
| [#1456](https://github.com/oZlUche/packsoudc/pull/1456) `acf012d8d2c94a314efcc72812f29aba8fdbb3e1` | `/test_p06_parcel_location` | 63 | 0 | 0 |

- **C5、C8、C10 部分**。[结算样本](https://github.com/oZlUche/packsoudc/blob/d0d26b5ef/tests/run/test_p06_map_parcels.gd) 用自由模式和复制后换 ID 的章节代表 A、B。经出发和出生点选择，构造物品放入存储，甲远程托付、乙由牺牲匣保护，调用 `run.fail` 结算，丙丁入 A。换大尺寸强制撤离未开保留。B 失败独立存包，A 换小尺寸再败仅替换 A，存读后对账。另测合法空损失清包、仅有不明项时保留、重复及迟到事件、跨图独有占用、开关和合成旧档样本。未自然打完两张正式地图。
- **C6 选点部分**。[纯判定](https://github.com/oZlUche/packsoudc/blob/acf012d8d/core/run/p06_parcel_location.gd) 输入构造地点表。可达、可探查且容许独立操作才入选，普通搜索耗尽与资源点仍可选。200 个种子各重复抽取，六个候选点均曾命中。顺序、重复、冲突、无合法点、同趟恢复、换趟重选、失效位置不偷换和全局随机流隔离通过。未证明真实地图接入或概率分布。
- **C11 战败明细部分**。在 #1454 对 zh、en 各跑 small、medium、large。每组退出 0，1600×1000，每组 3 张，共 18 张。六组均记录 36 件、created、45 行及 `LAST_VISIBLE=true`，末行是牺牲匣消耗。抽看中文中号明细和英文大号末屏，分组与按钮可见。共享目录未挂载，截图与日志仅在本轮临时目录 `/dev/shm/parcels-AkQTGPVO/d0d26b5ef/`，未入库，不能保证跨会话留存。

```sh
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p06/parcel_ledger_shot.gd -- "$out" "$lang"
```

## 异常和交接

- **结算风险**。[QA-Loss-Conflict](../../collaboration/qa/未解决区/QA-Loss-Conflict.md) 接续混合冲突。现有负例仅查计划，不能证明提交时旧包安全。静态发现，未在自然局复现。原件与迁移分别交 [Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md)、[Switch](../../collaboration/qa/未解决区/QA-Recovery-Switch.md)，明细与归属交 [Ledger](../../collaboration/qa/未解决区/QA-Loss-Ledger.md)。
- **预期负例**。`run_write_fail` 指向不可写入的缺失路径，出现「局外存档写不了，这一局的档先留着」。旧盘未变，保留远征槽，重载后生成一次。未证明内存整笔回滚或开包写失败。
- **运行环境**。#1454 退出时有 ObjectDB 和 4201 个资源仍在使用的提示，未归因为游戏故障。未见脚本错误，未判定资源清理通过。
- **未覆盖**。C1～C4、C9 未重新签收。其余待真实失败出口、嵌套拆堆、P05 合流、旧局处置凭据、C6 六趟与协会线索、C7 主动开包和部分取物、C11 其余界面。C12 仅上述定向结果，未跑全量、静态及编辑器往返。真人体验和实机验证留待统一进行。下一步按 [4](../../collaboration/推进/发布/P06-4.md) 和 [4B](../../collaboration/推进/发布/P06-4B.md) 对接。
