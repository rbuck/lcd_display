.DEFAULT_GOAL := help

EXAMPLES := godox font_showcase layout_showcase performance_showcase
MATERIAL ?= flat
PALETTE ?= green

#:help: help        | Displays the GNU makefile help
.PHONY: help
help:
	@sed -n 's/^#:help://p' Makefile

#:help: deps        | Resolves package and example dependencies
.PHONY: deps
deps:
	@flutter pub get
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter pub get); done

#:help: format      | Formats the library, examples and tests
.PHONY: format
format:
	@dart format lib test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && dart format lib test); done

#:help: check       | Analyzes the library and examples
.PHONY: check
check: deps
	@dart analyze --fatal-infos lib
	@dart analyze --fatal-infos test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter analyze --no-pub); done

#:help: test        | Runs package and example tests
.PHONY: test
test: deps
	@flutter test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter test --no-pub); done

#:help: verify      | Formats, analyzes and tests everything
.PHONY: verify
verify:
	@$(MAKE) format
	@$(MAKE) check
	@$(MAKE) test

#:help: android     | Generates Android host projects for all examples
.PHONY: android
android:
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter create --platforms android --project-name lcd_display_$${d}_example .); done

#:help: run-godox   | Runs the photographic readout demo
.PHONY: run-godox
run-godox:
	@cd example/godox && if [ ! -d android ]; then flutter create --platforms android --project-name lcd_display_godox_example .; fi && flutter run

#:help: run-font_showcase | Runs the six-font showcase
.PHONY: run-font_showcase
run-font_showcase:
	@cd example/font_showcase && if [ ! -d android ]; then flutter create --platforms android --project-name lcd_display_font_showcase_example .; fi && flutter run

#:help: run-layout_showcase | Runs the layout showcase (MATERIAL=flat|reflective PALETTE=green|silver)
.PHONY: run-layout_showcase
run-layout_showcase:
	@case "$(MATERIAL)" in flat|reflective) ;; *) echo "MATERIAL must be flat or reflective" >&2; exit 2;; esac
	@case "$(PALETTE)" in green|silver) ;; *) echo "PALETTE must be green or silver" >&2; exit 2;; esac
	@cd example/layout_showcase && if [ ! -d android ]; then flutter create --platforms android --project-name lcd_display_layout_showcase_example .; fi && flutter run --dart-define=LCD_MATERIAL=$(MATERIAL) --dart-define=LCD_PALETTE=$(PALETTE)

#:help: run-performance_showcase | Runs the LCD performance benchmark in profile mode
.PHONY: run-performance_showcase
run-performance_showcase:
	@cd example/performance_showcase && if [ ! -d android ]; then flutter create --platforms android --project-name lcd_display_performance_showcase_example .; fi && flutter run --profile

#:help: clean       | Cleans generated Flutter build files
.PHONY: clean
clean:
	@flutter clean
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter clean); done

#:help: archive | Archives the committed project source
.PHONY: archive
archive:
	@exec ./scripts/archive.sh HEAD
