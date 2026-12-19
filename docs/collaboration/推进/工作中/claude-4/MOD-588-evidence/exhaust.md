## 耗尽：把上限压到「原本成图的前一次」，让每根都在失败里结束

原 generate 用尽时自己 push_error，这一段日志里的 ERROR 来自原流程。

### small · 根 5301～5380 里原本要试 2 次以上的

| 根 | 上限 | 原与副本一致 | 早停成图同（都没有） | 末次拒因（完整 / 早停 / early_diag） | 末次诊断文字同（早停 / early_diag） | failure_tally 差（完整 / 早停） |
|---|---|---|---|---|---|---|
| 5301 | 1 | 是 | 是 | extract_band+zone_missing / extract_band+zone_missing / extract_band+zone_missing | 是 / 是 | 无 |
| 5302 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5307 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5311 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5316 | 2 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5320 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5324 | 2 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5336 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5342 | 2 | 是 | 是 | build / build / build | 是 / 是 | 无 |
| 5345 | 2 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5346 | 3 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5347 | 2 | 是 | 是 | coverage / coverage / coverage+extract_band | 是 / 否 | 无 |
| 5350 | 1 | 是 | 是 | build / build / build | 是 / 是 | 无 |
| 5353 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5356 | 1 | 是 | 是 | build / build / build | 是 / 是 | 无 |
| 5360 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5362 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5363 | 2 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5364 | 2 | 是 | 是 | build / build / build | 是 / 是 | 无 |
| 5367 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5369 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5376 | 1 | 是 | 是 | extract_band+zone_missing / extract_band+zone_missing / extract_band+zone_missing | 是 / 是 | 无 |

- 共 22 根；末次诊断文字与完整流程相同：早停 22 根，early_diag 21 根

### medium · 根 5301～5380 里原本要试 2 次以上的

| 根 | 上限 | 原与副本一致 | 早停成图同（都没有） | 末次拒因（完整 / 早停 / early_diag） | 末次诊断文字同（早停 / early_diag） | failure_tally 差（完整 / 早停） |
|---|---|---|---|---|---|---|
| 5306 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage+extract_band | 是 / 否 | 无 |
| 5307 | 1 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5308 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage+extract_band | 是 / 否 | 无 |
| 5311 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5321 | 2 | 是 | 是 | build / build / build | 是 / 是 | 无 |
| 5322 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5334 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage+extract_band | 是 / 否 | 无 |
| 5344 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage+extract_band | 是 / 否 | 无 |
| 5348 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5349 | 3 | 是 | 是 | coverage / coverage / adjacent+coverage+extract_band | 是 / 否 | extract_band [2, 1] |
| 5351 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5355 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |
| 5358 | 2 | 是 | 是 | coverage / coverage / coverage+extract_band | 是 / 否 | extract_band [1, 0] |
| 5371 | 1 | 是 | 是 | extract_band / extract_band / extract_band | 是 / 是 | 无 |

- 共 14 根；末次诊断文字与完整流程相同：早停 14 根，early_diag 8 根

### large · 根 5301～5380 里原本要试 2 次以上的

| 根 | 上限 | 原与副本一致 | 早停成图同（都没有） | 末次拒因（完整 / 早停 / early_diag） | 末次诊断文字同（早停 / early_diag） | failure_tally 差（完整 / 早停） |
|---|---|---|---|---|---|---|
| 5301 | 3 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5303 | 3 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5304 | 11 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | isolated [1, 0]，reachable [1, 0] |
| 5305 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5306 | 6 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | isolated [1, 0]，reachable [1, 0] |
| 5307 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5308 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5310 | 9 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5311 | 1 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5312 | 2 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5313 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5315 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5318 | 5 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5320 | 3 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5323 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5324 | 2 | 是 | 是 | coverage+isolated+reachable / coverage / coverage+isolated+reachable | 否 / 是 | isolated [1, 0]，reachable [1, 0] |
| 5325 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5326 | 6 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5327 | 6 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5328 | 4 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5329 | 4 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5330 | 3 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5331 | 5 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5332 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5333 | 1 | 是 | 是 | coverage+reachable / coverage / coverage+reachable | 否 / 是 | reachable [1, 0] |
| 5334 | 4 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | zone_missing [1, 0] |
| 5335 | 13 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5336 | 4 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5337 | 3 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | zone_missing [1, 0] |
| 5338 | 6 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | isolated [2, 0]，reachable [2, 0] |
| 5341 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5342 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5344 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5345 | 7 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5349 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5350 | 1 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5351 | 4 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5354 | 4 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5356 | 5 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5359 | 3 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5360 | 3 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5362 | 2 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5364 | 2 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5365 | 2 | 是 | 是 | coverage+isolated+reachable / coverage / adjacent+coverage+isolated+reachable | 否 / 否 | isolated [1, 0]，reachable [1, 0] |
| 5367 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5368 | 3 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5369 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5370 | 1 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5372 | 1 | 是 | 是 | coverage / coverage / coverage | 是 / 是 | 无 |
| 5374 | 3 | 是 | 是 | zone_missing / zone_missing / zone_missing | 是 / 是 | 无 |
| 5375 | 1 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5377 | 17 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | isolated [1, 0]，reachable [1, 0]，zone_missing [1, 0] |
| 5378 | 8 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |
| 5379 | 2 | 是 | 是 | coverage / coverage / adjacent+coverage | 是 / 否 | 无 |

- 共 54 根；末次诊断文字与完整流程相同：早停 51 根，early_diag 21 根

（本段用时 124.0 秒）
