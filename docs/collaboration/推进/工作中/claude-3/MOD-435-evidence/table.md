# MOD-435 证据表

每行：秒 / 候选键 / 结果（said 说了，dup 已说，gap 间隔内，budget 条数用尽，general_used 无专用句且通用句已用）。

| 用例 | 逐条 |
| --- | --- |
| 跨两档 | 0 open said；5 hp_low said（100→20）；15 hp_half said（60→45）；25 hp_low dup |
| 恰在线上 | 5 hp_half（50%）；10 hp_low（25%）；15 foe_low（30%）；25 foe_low dup（31% 回 30%） |
| 破甲与减益同刻 | 5 armor_break said；5 status gap；9 status said（腐无专用句）；13 status:刺 said；17 status dup；21 status general_used |
| 间隔 | 3.9999 status gap；4.0 status said；7.9999 armor_break gap；8.0001 hp_half said；12.0 foe_low gap |
| 条数上限 2 | 4 status:刺 said；8 status said；12 armor_break budget；16 hp_half budget；17 lose said |
| 玩家倒下 | 1.0 status gap；1.5 win said |
| 开场记忆 | 赢过 → open_won；输过（刺）→ open_lost，句子取通用开场 |
| 实战 | 0 open；4 status:刺；9 lose。2 破甲、6 半血、7 低血、7 对手濒危都 gap |

全部用例重建与 BarkScript.plan 首个差异 = 无。实战：随机状态前后相同；序列化重放与同种子重打，时刻、键、句子相同。
