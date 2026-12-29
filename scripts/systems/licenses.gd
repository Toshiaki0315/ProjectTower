extends RefCounted

# ---------------------------------------------------
# ライセンス表示：配布するときに付ける決まりの、著作権表示とライセンス文を1つの文章にまとめる。
#   Godot と外部ライブラリの分は、エンジン自身が持っている一覧から作る（Godot の版を上げてもずれない）。
#   日本語フォントの分は、フォントを入れている Web 版にだけ載せる。
# 使うところ: ゲームの「ヘルプ > ライセンス」と、配布物に入れる LICENSES.txt（tools/write_licenses.gd）
# ---------------------------------------------------

const FONT_LICENSE_PATH := "res://assets/fonts/OFL.txt"
const LINE := "------------------------------------------------------------"

static func full_text(with_font: bool) -> String:
	var parts: Array[String] = [
		"ProjectTower は Godot Engine で作っています。\nThis game uses Godot Engine, available under the following license:",
		Engine.get_license_text().strip_edges(),
	]
	if with_font:
		parts.append_array([LINE, "日本語フォント / Japanese font", FileAccess.get_file_as_string(FONT_LICENSE_PATH).strip_edges()])
	parts.append_array([LINE, "Godot Engine に含まれるライブラリなど / Third-party components in Godot Engine"])
	for component in Engine.get_copyright_info():
		parts.append(component_text(component))
	parts.append_array([LINE, "ライセンス文 / License texts"])
	var texts: Dictionary = Engine.get_license_info()
	for name in texts:
		parts.append("[%s]\n\n%s" % [name, texts[name].strip_edges()])
	return "\n\n".join(parts) + "\n"

# ライブラリ1つ分: 名前と、著作権表示・ライセンスの名前（部分ごとに違うことがある）
static func component_text(component: Dictionary) -> String:
	var lines: Array[String] = [component.name]
	for part in component.parts:
		for holder in part.copyright:
			var line: String = "  Copyright (c) " + holder
			if not lines.has(line):
				lines.append(line)
		var license: String = "  License: " + part.license
		if not lines.has(license):
			lines.append(license)
	return "\n".join(lines)
