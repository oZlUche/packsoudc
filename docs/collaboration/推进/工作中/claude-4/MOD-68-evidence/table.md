Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

# MOD-68 鉴定后放弃初选与另看一件（T31 样例：L2-12 演练，同名骨刃 A、B、C 与锁子甲；MOD-22 不在，照原演练）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| appraiser.redraw | MOD-68 | true | ["MOD-22 appraiser.appraise (a redraw is a new draw)"] | none; a revealed result settles once on its own piece and slot; nothing is refunded or redrawn | true |
| appraiser.check | MOD-22 | true | [] | MOD-22 | false |
| appraiser.appraise | MOD-22 | true | [] | MOD-22 | false |

## 调用点

- the appraisal page (results shown, an open refusal, the pieces 08S3 may look at) → `Mod68Redraw.page(p, cfg)`
- a confirm on that page (appraise, keep / take, look at another, end the refusal) → `Mod68Redraw.go(p, cfg, rec, q)`
- save / load → `Mod68Run.save / restore (the practice keeps its own to_dict)`
- 宿主需要：the appraisal page asks Mod68Redraw.other_why before listing / sending Look at another; keep, take and end untouched（P07AppraiserCheckPractice.appraise_other has no switch (core/run/faith/p07_appraiser_check_practice.gd)）

## 全开（关：无；待接：无）

| 样例 | 路线 | 动作 | 结果 | 状态 | 已用 | 剩余 | 可另看 | A 词条 | C 词条 |
|---|---|---|---|---|---|---|---|---|---|
| main | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| main | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | keep | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| main | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | redraw | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take 0 | 确认 | done | 1 | 3 | — | flat | edge |
| main | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | refuse_twice | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| full | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| full | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | keep | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| full | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | redraw | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take 0 | 确认 | done | 1 | 3 | — | flat | edge |
| full | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | refuse_twice | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| no_s3 | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | keep | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | keep | end | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take 0 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| alone | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| alone | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| alone | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | other sw_c 0 | 拒绝：processed | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | other sw_c 0 | 拒绝：processed | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |

## 关换件（关：appraiser.redraw；待接：无）

| 样例 | 路线 | 动作 | 结果 | 状态 | 已用 | 剩余 | 可另看 | A 词条 | C 词条 |
|---|---|---|---|---|---|---|---|---|---|
| main | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| main | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| main | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | redraw | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | refuse_twice | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| main | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| full | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| full | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | redraw | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | refuse_twice | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| full | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） | flat | pct |
| no_s3 | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| no_s3 | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | keep | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | keep | end | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take 0 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| alone | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| alone | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| alone | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | other sw_c 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |

## 换件坏值（关：appraiser.redraw；待接：无）

| 样例 | 路线 | 动作 | 结果 | 状态 | 已用 | 剩余 | 可另看 | A 词条 | C 词条 |
|---|---|---|---|---|---|---|---|---|---|
| main | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| main | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| main | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | redraw | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | refuse_twice | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| main | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| full | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| full | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | redraw | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | refuse_twice | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| full | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（invalid）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（invalid） | flat | pct |
| no_s3 | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| no_s3 | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | keep | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | keep | end | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take 0 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| alone | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| alone | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| alone | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | other sw_c 0 | 拒绝：invalid | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |

## 关鉴定总键（MOD-22）（关：无；待接：{ "appraiser.appraise": "mod68:mod22_absent" }）

| 样例 | 路线 | 动作 | 结果 | 状态 | 已用 | 剩余 | 可另看 | A 词条 | C 词条 |
|---|---|---|---|---|---|---|---|---|---|
| main | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| main | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | keep | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| main | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | redraw | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | redraw | take 0 | 确认 | done | 1 | 3 | — | flat | edge |
| main | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| main | refuse_twice | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| main | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| full | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| full | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | keep | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| full | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | redraw | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | redraw | take 0 | 确认 | done | 1 | 3 | — | flat | edge |
| full | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b[0, 1]、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c[0] | flat | pct |
| full | refuse_twice | other sw_c 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| full | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| no_s3 | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | keep | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | keep | end | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | redraw | take 0 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 确认 | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | other sw_c 0 | 拒绝：not_refused | done | 1 | 3 | — | flat | pct |
| no_s3 | refuse_twice | take -1 | 拒绝：not_shown | done | 1 | 3 | — | flat | pct |
| alone | take_first | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | take_first | take 0 | 确认 | done | 1 | 3 | — | edge | pct |
| alone | keep | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | keep | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | keep | end | 确认 | done | 1 | 3 | — | flat | pct |
| alone | redraw | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | redraw | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | other sw_c 0 | 拒绝：processed | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | redraw | take 0 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | appraise sw_a 0 | 确认 | shown | 1 | 3 | — | flat | pct |
| alone | refuse_twice | take -1 | 确认 | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | other sw_c 0 | 拒绝：processed | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |
| alone | refuse_twice | take -1 | 拒绝：not_shown | refused | 1 | 3 | sw_b（processed）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（processed） | flat | pct |

## 中途关换件与读回（main）

| 情形 | 结果 | 状态 | 已用 | 剩余 | 可另看 |
|---|---|---|---|---|---|
| 放弃后关换件（读回）· 另看 C 0 | 拒绝：disabled | refused | 1 | 3 | sw_b（disabled）、kite（trunk）、mail（trunk）、plate（trunk）、buckler（source）、short（no_slot）、sw_c（disabled） |
| 关着 · 结束拒绝 | 确认 | done | 1 | 3 | — |
| 开着 · 另看 C 0 | 确认 | shown | 1 | 3 | — |
| 同一确认再按 | 确认（重放） | shown | 1 | 3 | — |
| 旧页回调（新确认号） | 拒绝：stale | shown | 1 | 3 | — |

