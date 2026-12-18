# MOD-155 调用

- `Mod155SettleOrder.new(flow: GameFlow)`；日志路径取 `flow.recorder.runs_path`（没有记录器 = 不看日志）。
- `log_rows(runs_path, run_id) -> int`、`run_id_of(save_path) -> String`：只读盘。
- `judge(run_id := "") -> {stage, run_id, run_save, settled, logged}`：只读盘上的局档（`RunSave.exists`）、正式存档（`MetaSave.read` 的 `settled_runs`）、日志行数。
  - `clean`：局档无、正式存档已记。
  - `before_write`：局档在、未记、日志无。
  - `log_only`：局档在、未记、日志已有。
  - `written_kept`：局档在、已记。
  - `none`：局档无、未记。
- `settle()`：这一局已结束、还在内存里，走原 `GameFlow._settle_run`。日志已有这一局时先把 `flow.recorder` 拿开，结算完放回，所以不会再写一行。返回结算前 / 后日志行数与判断。
- `retry_write()`：同一次登录、内存里的局外已记这一局时，只 `MetaSave.write`，写成了再 `RunSave.remove`。不吸收、不写日志。写不成回 `write_failed`。
- `recover()`：重启后，flow 已从盘上读回局外。
  - `written_kept`：只删局档，不结算、不写日志。
  - `before_write` / `log_only`：走原 `continue_run`，从局档（结束前最后一次进点）接着玩。这一局再结束时由 `settle()` 结算：正式存档没记过就照发一次，日志已有就不写。
- 原服务不看 `record_run` 的返回：日志写不成不挡权益（表「日志写失败」）。
