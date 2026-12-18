# MOD-232 一石双杖：候选、实际归属与实战首轮

两把魔法杖竖放在第 0、3 列，火焰晶石横放在 (1, 0)，压着两把的装载槽；右杖后放。实际归属取原编译 spec.loads；界面列 = 不带参战集合的原 load_assignments(board)。实战：同种子 7，各杖第一下伤害类型。

| 情形 | 候选 | 实际给 | 没装原因 | 逐对（左 / 右） | 界面答 | 实战首下（左 / 右） |
|---|---|---|---|---|---|---|
| 一石双杖 | 2 | 右杖 | — | lost:later / loaded | 右杖 | physical / fire |
| 左杖重新落下 | 2 | 左杖 | — | loaded / lost:later | 左杖 | fire / physical |
| 同序（placed_seq 都 5） | 2 | 右杖 | — | lost:same_seq_uid / loaded | 右杖 | physical / fire |
| 晶石竖放（转向） | 1 | 左杖 | — | loaded / 不压 | 左杖 | fire / physical |
| 晶石用坏 | 2 | — | broken | broken / broken | — | physical / physical |
| 右杖不参战 | 2 | 左杖 | — | loaded / holder_out | 右杖 | fire / 不出手 |
| 晶石不参战 | 2 | — | crystal_out | crystal_out / crystal_out | — | physical / physical |
| 大地晶石 · 不奉神 | 2 | — | dormant | dormant / dormant | — | physical / physical |
| 大地晶石 · 奉大地 | 2 | 右杖 | — | lost:later / loaded | 右杖 | physical / fire |
| 右杖奉大地 · 不奉神（休眠） | 2 | 左杖 | — | loaded / holder_dormant | 右杖 | fire / physical |
| 右边是非法杖的棍 | 2 | 左杖 | — | loaded / filter_mismatch | 左杖 | fire / physical |

每行实战只有拿到晶石的那把打火焰，另一把物理或不出手，不双供。界面与实际不一致的有两行：「右杖不参战」与「右杖休眠」—— 界面路径不带参战集合，也不看法杖自己休眠，仍答右杖；实际（编译的 social 集合）归左杖。
