# ---------------------------------------------------
# ProjectTower の開発・書き出し用のコマンド
#   make dev  … ゲームを起動する（開発中の確認用）
#   make app  … macOS 用のアプリ（build/ProjectTower.app）を書き出す
#   make dmg  … 配布用のディスクイメージ（build/ProjectTower.dmg）を作る（make app も行う）
#   make web  … ブラウザで遊べる Web 版（build/web/）を書き出す
#   make serve … make web のあと、http://localhost:8060 で開けるようにする（Ctrl+C で終わる）
# Godot の場所は GODOT で変えられる（例: make app GODOT=/Applications/Godot.app/Contents/MacOS/Godot）。
# 書き出しには、Godot と同じ版のエクスポートテンプレートが要る（README の「配布（書き出し）」）。
# ---------------------------------------------------

GODOT ?= godot
NAME := ProjectTower
BUILD := build
APP := $(BUILD)/$(NAME).app
DMG := $(BUILD)/$(NAME).dmg
DMG_STAGE := $(BUILD)/dmg
WEB := $(BUILD)/web
WEB_PORT ?= 8060

.PHONY: dev app dmg web serve

dev:
	$(GODOT) --path .

app:
	rm -rf "$(APP)"
	mkdir -p "$(BUILD)"
	$(GODOT) --headless --path . --export-release "macOS" "$(APP)"
	@test -d "$(APP)" || (echo "書き出しに失敗しました（エクスポートテンプレートが入っているか確かめてください）" && exit 1)
	@echo "書き出しました: $(APP)"

# .app と「アプリケーション」フォルダへの近道を入れて、ドラッグで入れられるディスクイメージにする
dmg: app
	rm -rf "$(DMG_STAGE)" "$(DMG)"
	mkdir -p "$(DMG_STAGE)"
	cp -R "$(APP)" "$(DMG_STAGE)/"
	ln -s /Applications "$(DMG_STAGE)/Applications"
	$(GODOT) --headless --path . --quit-after 10 -s res://tools/write_licenses.gd -- "$(CURDIR)/$(DMG_STAGE)/LICENSES.txt"
	@test -s "$(DMG_STAGE)/LICENSES.txt" || (echo "ライセンスのファイルを書き出せませんでした" && exit 1)
	@# 新しい macOS では hdiutil create が非推奨なので diskutil を使う（diskutil image がない古い macOS では hdiutil）
	if diskutil image create from --help >/dev/null 2>&1; then \
		diskutil image create from --format UDZO --volumeName "$(NAME)" "$(DMG_STAGE)" "$(DMG)"; \
	else \
		hdiutil create -volname "$(NAME)" -srcfolder "$(DMG_STAGE)" -ov -format UDZO "$(DMG)"; \
	fi
	rm -rf "$(DMG_STAGE)"
	@echo "作りました: $(DMG)"

web:
	rm -rf "$(WEB)"
	mkdir -p "$(WEB)"
	@# 書き出した画像を、Godot がゲームの素材として取り込まないようにする
	touch "$(BUILD)/.gdignore"
	$(GODOT) --headless --path . --export-release "Web" "$(WEB)/index.html"
	@test -f "$(WEB)/index.wasm" || (echo "書き出しに失敗しました（エクスポートテンプレートが入っているか確かめてください）" && exit 1)
	@# Godot・外部ライブラリ・日本語フォントのライセンス表示（配布するときに付ける決まり）
	$(GODOT) --headless --path . --quit-after 10 -s res://tools/write_licenses.gd -- "$(CURDIR)/$(WEB)/LICENSES.txt" --font
	@test -s "$(WEB)/LICENSES.txt" || (echo "ライセンスのファイルを書き出せませんでした" && exit 1)
	@echo "書き出しました: $(WEB)/"

# ファイルを直接ダブルクリックしてもブラウザは動かせないので、手元のサーバーから開く
serve: web
	@echo "ブラウザで http://localhost:$(WEB_PORT) を開いてください（終わるときは Ctrl+C）"
	python3 -m http.server $(WEB_PORT) --bind 127.0.0.1 --directory "$(WEB)"
