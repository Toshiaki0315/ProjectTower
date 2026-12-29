extends SceneTree

# ---------------------------------------------------
# 配布物に入れるライセンス表示のファイルを書き出す（make web・make dmg が使う）。
#   godot --headless --path . -s res://tools/write_licenses.gd -- <書き出す先> [--font]
#   --font: 日本語フォントの分も載せる（フォントを入れている Web 版のとき）
# ---------------------------------------------------

const Licenses := preload("res://scripts/systems/licenses.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var file := FileAccess.open(args[0], FileAccess.WRITE) if args.size() > 0 else null
	if file == null:
		printerr("ライセンスのファイルを書き出せませんでした")
		quit(1)
		return
	file.store_string(Licenses.full_text(args.has("--font")))
	file.close()
	quit()
