# P07-T01 对照表（--table）

样本 × 主标 × 副标（含不选）× 交手长度，全部由 P07TrialHunt.attempt 真跑。隔离 = 构造命中记账，实战 = BattleSim 真实对战。

| 样本 | 账本 | 长度 | 主标 | 副标 | 第一档 | 第二档 | 护甲减 | 恢复减 | 达标 | 差距 |
|---|---|---|---|---|---|---|---|---|---|---|
| iso_full | 隔离 | short | armor |  | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | no_second,short |
| iso_full | 隔离 | short | armor | regen | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | short |
| iso_full | 隔离 | short | armor | tempo | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | off_goal,short |
| iso_full | 隔离 | short | regen |  | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | no_second,short |
| iso_full | 隔离 | short | regen | armor | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | short |
| iso_full | 隔离 | short | regen | tempo | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | off_goal,short |
| iso_full | 隔离 | short | tempo |  | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_second,short |
| iso_full | 隔离 | short | tempo | armor | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_full | 隔离 | short | tempo | regen | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_full | 隔离 | long | armor |  | 3.0s stage1 armor 100→90 | 6.0s original armor 90→80 | 20 | 0 | 否 | no_second |
| iso_full | 隔离 | long | armor | regen | 3.0s stage1 armor 100→90 | 6.0s replace regen 10→9 | 10 | 1 | 是 |  |
| iso_full | 隔离 | long | armor | tempo | 3.0s stage1 armor 100→90 | 6.0s replace tempo 0→3 | 10 | 0 | 否 | off_goal |
| iso_full | 隔离 | long | regen |  | 3.0s stage1 regen 10→9 | 6.0s original regen 9→8 | 0 | 2 | 否 | no_second |
| iso_full | 隔离 | long | regen | armor | 3.0s stage1 regen 10→9 | 6.0s replace armor 100→90 | 10 | 1 | 是 |  |
| iso_full | 隔离 | long | regen | tempo | 3.0s stage1 regen 10→9 | 6.0s replace tempo 0→3 | 0 | 1 | 否 | off_goal |
| iso_full | 隔离 | long | tempo |  | 3.0s stage1 tempo 0→3 | 6.0s original tempo 3→7 | 0 | 0 | 否 | no_second |
| iso_full | 隔离 | long | tempo | armor | 3.0s stage1 tempo 0→3 | 6.0s replace armor 100→90 | 10 | 0 | 否 | off_goal |
| iso_full | 隔离 | long | tempo | regen | 3.0s stage1 tempo 0→3 | 6.0s replace regen 10→9 | 0 | 1 | 否 | off_goal |
| iso_bare | 隔离 | short | armor |  | 3.0s stage1 armor 0→0 | — | 0 | 0 | 否 | no_second,short,empty_armor |
| iso_bare | 隔离 | short | armor | regen | 3.0s stage1 armor 0→0 | — | 0 | 0 | 否 | short,empty_armor |
| iso_bare | 隔离 | short | armor | tempo | 3.0s stage1 armor 0→0 | — | 0 | 0 | 否 | off_goal,short,empty_armor |
| iso_bare | 隔离 | short | regen |  | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | no_second,short |
| iso_bare | 隔离 | short | regen | armor | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | short |
| iso_bare | 隔离 | short | regen | tempo | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | off_goal,short |
| iso_bare | 隔离 | short | tempo |  | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_second,short |
| iso_bare | 隔离 | short | tempo | armor | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_bare | 隔离 | short | tempo | regen | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_bare | 隔离 | long | armor |  | 3.0s stage1 armor 0→0 | 6.0s original armor 0→0 | 0 | 0 | 否 | no_second,empty_armor |
| iso_bare | 隔离 | long | armor | regen | 3.0s stage1 armor 0→0 | 6.0s replace regen 10→9 | 0 | 1 | 否 | empty_armor |
| iso_bare | 隔离 | long | armor | tempo | 3.0s stage1 armor 0→0 | 6.0s replace tempo 0→3 | 0 | 0 | 否 | off_goal,empty_armor |
| iso_bare | 隔离 | long | regen |  | 3.0s stage1 regen 10→9 | 6.0s original regen 9→8 | 0 | 2 | 否 | no_second |
| iso_bare | 隔离 | long | regen | armor | 3.0s stage1 regen 10→9 | 6.0s replace armor 0→0 | 0 | 1 | 否 | empty_armor |
| iso_bare | 隔离 | long | regen | tempo | 3.0s stage1 regen 10→9 | 6.0s replace tempo 0→3 | 0 | 1 | 否 | off_goal |
| iso_bare | 隔离 | long | tempo |  | 3.0s stage1 tempo 0→3 | 6.0s original tempo 3→7 | 0 | 0 | 否 | no_second |
| iso_bare | 隔离 | long | tempo | armor | 3.0s stage1 tempo 0→3 | 6.0s replace armor 0→0 | 0 | 0 | 否 | off_goal,empty_armor |
| iso_bare | 隔离 | long | tempo | regen | 3.0s stage1 tempo 0→3 | 6.0s replace regen 10→9 | 0 | 1 | 否 | off_goal |
| iso_fade | 隔离 | short | armor |  | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | no_second,short |
| iso_fade | 隔离 | short | armor | regen | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | short |
| iso_fade | 隔离 | short | armor | tempo | 3.0s stage1 armor 100→90 | — | 10 | 0 | 否 | off_goal,short |
| iso_fade | 隔离 | short | regen |  | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | no_second,short |
| iso_fade | 隔离 | short | regen | armor | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | short |
| iso_fade | 隔离 | short | regen | tempo | 3.0s stage1 regen 10→9 | — | 0 | 1 | 否 | off_goal,short |
| iso_fade | 隔离 | short | tempo |  | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_second,short |
| iso_fade | 隔离 | short | tempo | armor | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_fade | 隔离 | short | tempo | regen | 3.0s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| iso_fade | 隔离 | long | armor |  | 3.0s stage1 armor 100→90 | 6.0s original armor 90→80 | 20 | 0 | 否 | no_second |
| iso_fade | 隔离 | long | armor | regen | 3.0s stage1 armor 100→90 | 6.0s original armor 90→80 | 20 | 0 | 否 | second_gone |
| iso_fade | 隔离 | long | armor | tempo | 3.0s stage1 armor 100→90 | 6.0s replace tempo 0→3 | 10 | 0 | 否 | off_goal |
| iso_fade | 隔离 | long | regen |  | 3.0s stage1 regen 10→9 | 6.0s original regen 0→0 | 0 | 1 | 否 | no_second,empty_regen |
| iso_fade | 隔离 | long | regen | armor | 3.0s stage1 regen 10→9 | 6.0s replace armor 100→90 | 10 | 1 | 是 |  |
| iso_fade | 隔离 | long | regen | tempo | 3.0s stage1 regen 10→9 | 6.0s replace tempo 0→3 | 0 | 1 | 否 | off_goal |
| iso_fade | 隔离 | long | tempo |  | 3.0s stage1 tempo 0→3 | 6.0s original tempo 3→7 | 0 | 0 | 否 | no_second |
| iso_fade | 隔离 | long | tempo | armor | 3.0s stage1 tempo 0→3 | 6.0s replace armor 100→90 | 10 | 0 | 否 | off_goal |
| iso_fade | 隔离 | long | tempo | regen | 3.0s stage1 tempo 0→3 | 6.0s original tempo 3→7 | 0 | 0 | 否 | off_goal,second_gone |
| pierce | 实战 | short | armor |  | 2.1s stage1 armor 100→90 | — | 10 | 0 | 否 | no_second,short |
| pierce | 实战 | short | armor | regen | 2.1s stage1 armor 100→90 | — | 10 | 0 | 否 | short |
| pierce | 实战 | short | armor | tempo | 2.1s stage1 armor 100→90 | — | 10 | 0 | 否 | off_goal,short |
| pierce | 实战 | short | regen |  | 2.1s stage1 regen 10→9 | — | 0 | 1 | 否 | no_second,short |
| pierce | 实战 | short | regen | armor | 2.1s stage1 regen 10→9 | — | 0 | 1 | 否 | short |
| pierce | 实战 | short | regen | tempo | 2.1s stage1 regen 10→9 | — | 0 | 1 | 否 | off_goal,short |
| pierce | 实战 | short | tempo |  | 2.1s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_second,short |
| pierce | 实战 | short | tempo | armor | 2.1s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| pierce | 实战 | short | tempo | regen | 2.1s stage1 tempo 0→3 | — | 0 | 0 | 否 | off_goal,short |
| pierce | 实战 | long | armor |  | 2.1s stage1 armor 100→90 | 4.2s original armor 90→80 | 20 | 0 | 否 | no_second |
| pierce | 实战 | long | armor | regen | 2.1s stage1 armor 100→90 | 4.2s replace regen 10→9 | 10 | 1 | 是 |  |
| pierce | 实战 | long | armor | tempo | 2.1s stage1 armor 100→90 | 4.2s replace tempo 0→3 | 10 | 0 | 否 | off_goal |
| pierce | 实战 | long | regen |  | 2.1s stage1 regen 10→9 | 4.2s original regen 9→8 | 0 | 2 | 否 | no_second |
| pierce | 实战 | long | regen | armor | 2.1s stage1 regen 10→9 | 4.2s replace armor 100→90 | 10 | 1 | 是 |  |
| pierce | 实战 | long | regen | tempo | 2.1s stage1 regen 10→9 | 4.2s replace tempo 0→3 | 0 | 1 | 否 | off_goal |
| pierce | 实战 | long | tempo |  | 2.1s stage1 tempo 0→3 | 4.2s original tempo 3→7 | 0 | 0 | 否 | no_second |
| pierce | 实战 | long | tempo | armor | 2.1s stage1 tempo 0→3 | 4.2s replace armor 100→90 | 10 | 0 | 否 | off_goal |
| pierce | 实战 | long | tempo | regen | 2.1s stage1 tempo 0→3 | 4.2s replace regen 10→9 | 0 | 1 | 否 | off_goal |
| armored | 实战 | short | armor |  | — | — | 0 | 0 | 否 | no_second,no_stage |
| armored | 实战 | short | armor | regen | — | — | 0 | 0 | 否 | no_stage |
| armored | 实战 | short | armor | tempo | — | — | 0 | 0 | 否 | off_goal,no_stage |
| armored | 实战 | short | regen |  | — | — | 0 | 0 | 否 | no_second,no_stage |
| armored | 实战 | short | regen | armor | — | — | 0 | 0 | 否 | no_stage |
| armored | 实战 | short | regen | tempo | — | — | 0 | 0 | 否 | off_goal,no_stage |
| armored | 实战 | short | tempo |  | — | — | 0 | 0 | 否 | no_second,no_stage |
| armored | 实战 | short | tempo | armor | — | — | 0 | 0 | 否 | off_goal,no_stage |
| armored | 实战 | short | tempo | regen | — | — | 0 | 0 | 否 | off_goal,no_stage |
| armored | 实战 | long | armor |  | 17.1s stage1 armor 0→0 | 19.8s original armor 0→0 | 0 | 0 | 否 | no_second,empty_armor |
| armored | 实战 | long | armor | regen | 17.1s stage1 armor 0→0 | 19.8s replace regen 10→9 | 0 | 1 | 否 | empty_armor |
| armored | 实战 | long | armor | tempo | 17.1s stage1 armor 0→0 | 19.8s replace tempo 0→3 | 0 | 0 | 否 | off_goal,empty_armor |
| armored | 实战 | long | regen |  | 17.1s stage1 regen 10→9 | 19.8s original regen 9→8 | 0 | 2 | 否 | no_second |
| armored | 实战 | long | regen | armor | 17.1s stage1 regen 10→9 | 19.8s replace armor 0→0 | 0 | 1 | 否 | empty_armor |
| armored | 实战 | long | regen | tempo | 17.1s stage1 regen 10→9 | 19.8s replace tempo 0→3 | 0 | 1 | 否 | off_goal |
| armored | 实战 | long | tempo |  | 17.1s stage1 tempo 0→3 | 19.8s original tempo 3→7 | 0 | 0 | 否 | no_second |
| armored | 实战 | long | tempo | armor | 17.1s stage1 tempo 0→3 | 19.8s replace armor 0→0 | 0 | 0 | 否 | off_goal,empty_armor |
| armored | 实战 | long | tempo | regen | 17.1s stage1 tempo 0→3 | 19.8s replace regen 10→9 | 0 | 1 | 否 | off_goal |
| regen_tempo | 实战 | short | regen |  | 2.7s stage1 regen 10→9 | — | 0 | 1 | 否 | no_armor |
| regen_tempo | 实战 | short | regen | tempo | 2.7s stage1 regen 10→9 | — | 0 | 1 | 否 | no_armor |
| regen_tempo | 实战 | short | tempo |  | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
| regen_tempo | 实战 | short | tempo | regen | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
| regen_tempo | 实战 | long | regen |  | 2.7s stage1 regen 10→9 | 5.4s original regen 9→8 | 0 | 2 | 否 | no_armor |
| regen_tempo | 实战 | long | regen | tempo | 2.7s stage1 regen 10→9 | 5.4s replace tempo 0→3 | 0 | 1 | 否 | no_armor |
| regen_tempo | 实战 | long | tempo |  | 2.7s stage1 tempo 0→3 | 5.4s original tempo 3→7 | 0 | 0 | 否 | no_armor |
| regen_tempo | 实战 | long | tempo | regen | 2.7s stage1 tempo 0→3 | 5.4s replace regen 10→9 | 0 | 1 | 否 | no_armor |
| short | 实战 | short | regen |  | 2.7s stage1 regen 1→0 | — | 0 | 1 | 否 | no_armor |
| short | 实战 | short | regen | tempo | 2.7s stage1 regen 1→0 | — | 0 | 1 | 否 | no_armor |
| short | 实战 | short | tempo |  | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
| short | 实战 | short | tempo | regen | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
| short | 实战 | long | regen |  | 2.7s stage1 regen 1→0 | — | 0 | 1 | 否 | no_armor |
| short | 实战 | long | regen | tempo | 2.7s stage1 regen 1→0 | — | 0 | 1 | 否 | no_armor |
| short | 实战 | long | tempo |  | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
| short | 实战 | long | tempo | regen | 2.7s stage1 tempo 0→3 | — | 0 | 0 | 否 | no_armor |
