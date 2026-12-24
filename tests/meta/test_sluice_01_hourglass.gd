## SLUICE-01：机关沙漏三档各 200 个种子的闸（检查在 test_sluice_01.gd）
extends RefCounted

const S := preload("res://tests/meta/test_sluice_01.gd")


static func run_small(t: TestCase) -> void:
	S.sweep(t, &"clockwork_hourglass", &"small")


static func run_medium(t: TestCase) -> void:
	S.sweep(t, &"clockwork_hourglass", &"medium")


static func run_large(t: TestCase) -> void:
	S.sweep(t, &"clockwork_hourglass", &"large")
