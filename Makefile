.DEFAULT_GOAL := help

EXAMPLES := generic grad_based acceleration

#:help: help           | Displays the GNU makefile help
.PHONY: help
help:
	@sed -n 's/^#:help://p' Makefile

#:help: deps           | Resolves package and examples dependencies
.PHONY: deps
deps:
	@flutter pub get
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter pub get); done

#:help: format         | Formats the library, examples and tests
.PHONY: format
format:
	@dart format lib test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && dart format lib test); done

#:help: check          | Analyzes the library and examples
.PHONY: check
check: deps
	@dart analyze --fatal-infos lib
	@dart analyze --fatal-infos test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter analyze --no-pub); done

#:help: test           | Runs package and examples tests
.PHONY: test
test: deps
	@flutter test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter test --no-pub); done

#:help: verify         | Formats, analyzes and tests everything
.PHONY: verify
verify:
	@$(MAKE) format
	@$(MAKE) check
	@$(MAKE) test

#:help: android        | Generates missing Android host projects for all examples
.PHONY: android
android:
	@set -e; for d in $(EXAMPLES); do \
		(cd example/$$d && if [ ! -d android ]; then \
			flutter create --platforms android --project-name $$(sed -n 's/^name: *//p' pubspec.yaml) .; \
		fi); \
	done

#:help: run-generic    | Runs the generic dial laboratory
.PHONY: run-generic
run-generic:
	@cd example/generic && if [ ! -d android ]; then flutter create --platforms android --project-name precision_dial_example .; fi && flutter run

#:help: run-grad_based | Runs the grad-based dial example
.PHONY: run-grad_based
run-grad_based:
	@cd example/grad_based && if [ ! -d android ]; then flutter create --platforms android --project-name precision_dial_grad_example .; fi && flutter run

#:help: run-acceleration | Runs the velocity acceleration laboratory
.PHONY: run-acceleration
run-acceleration:
	@cd example/acceleration && if [ ! -d android ]; then flutter create --platforms android --project-name precision_dial_acceleration_example .; fi && flutter run

#:help: clean          | Cleans generated Flutter build files
.PHONY: clean
clean:
	@flutter clean
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter clean); done

#:help: archive        | Archives the committed project source
.PHONY: archive
archive:
	@set -e; revision=$$(git rev-parse --short=8 HEAD); \
		archive=precision_dial-$$(date -u +%Y%m%dT%H%M%SZ)-$$revision.tgz; \
		git archive --format=tar.gz --prefix=precision_dial/ --output="$$archive" HEAD; \
		echo "$$archive"
