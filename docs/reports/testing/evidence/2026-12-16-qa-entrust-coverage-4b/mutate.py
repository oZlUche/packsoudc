"""QA-Entrust-Coverage 4B 变异：逐个打进去、只跑受影响的套件、记失败数，再 git checkout 还原。
用法（仓库根目录）：python3 -I docs/reports/testing/evidence/2026-12-16-qa-entrust-coverage-4b/mutate.py <输出目录>"""
import subprocess, sys, pathlib
OUT = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
GF = "core/run/game_flow.gd"
RR = "core/run/run_result.gd"
MS = "ui/game/map_screen.gd"
MUTANTS = {
    # 存档槽核对拿掉：真切到第 2 位交第 1 位的原请求应当被抓到
    "no_slot_check": (GF, "if req.is_empty() or settings == null or int(req.get(P06ParcelTrip.SLOT, -1)) != settings.save_slot:",
                      "if req.is_empty() or settings == null:", "/test_p06_parcel_join.gd"),
    # 结算把容器里没拿的也算成损失：部分取件两路应当被抓到（未取物再生）
    "box_left_lost": (RR, "\tvar stored := NodeStorageModule.of(state)\n",
                      "\tif state.parcel_box != null:\n\t\tactual.append_array(state.parcel_box.items())\n\tvar stored := NodeStorageModule.of(state)\n", "/test_p06_parcel_join.gd"),
    # 托付格封存的不认：托付那一路应当被抓到
    "entrust_as_lost": (RR, 'target = "entrusted"', 'target = "lost"', "/test_p06_parcel_join.gd"),
    # 「暂不开启」误扣：按键时局外少 1 金币（只在内存）
    "cancel_charges": (MS, 'var no := _button(UiText.t("parcel.no"), cancel_extract, 14, UiPalette.Tier.MINOR)',
                       'var no := _button(UiText.t("parcel.no"), func() -> void: flow.meta.funds -= 1; cancel_extract(), 14, UiPalette.Tier.MINOR)', "/test_p06_parcel_trip_ui.gd"),
    # 「暂不开启」错误写盘：按键时把局内档重写一次（内存不变，盘上多一段）
    "cancel_writes": (MS, 'var no := _button(UiText.t("parcel.no"), cancel_extract, 14, UiPalette.Tier.MINOR)',
                      'var no := _button(UiText.t("parcel.no"), func() -> void: flow.run.parcel_trip["cancel_mark"] = true; flow.save(); flow.run.parcel_trip.erase("cancel_mark"); cancel_extract(), 14, UiPalette.Tier.MINOR)', "/test_p06_parcel_trip_ui.gd"),
}
for name, (path, old, new, suite) in MUTANTS.items():
    src = pathlib.Path(path).read_text(encoding="utf-8")
    assert src.count(old) == 1, (name, src.count(old))
    pathlib.Path(path).write_text(src.replace(old, new), encoding="utf-8")
    try:
        log = subprocess.run(["timeout", "900", "godot", "--headless", "--path", ".", "--script", "res://tests/run_tests.gd", "--", suite],
                             capture_output=True, text=True).stdout
    finally:
        subprocess.run(["git", "checkout", "--", path], check=True)
    fails = [l for l in log.splitlines() if l.strip().startswith("✗")]
    summary = [l for l in log.splitlines() if "项断言" in l]
    (OUT / f"mutation_{name}.txt").write_text("\n".join(summary + fails) + "\n", encoding="utf-8")
    print(name, len(fails), summary)
