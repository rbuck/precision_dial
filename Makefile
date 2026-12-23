# -----------------------------------------------------------------------------
# Project Configuration
#
# Establishes the default target and identifies the example applications
# included in package development and verification workflows.
# -----------------------------------------------------------------------------

.DEFAULT_GOAL := help

EXAMPLES := generic grad_based acceleration

# -----------------------------------------------------------------------------
# Help
#
# Displays the available Makefile targets and their descriptions.
# -----------------------------------------------------------------------------

#:help: help              | Displays Makefile help
.PHONY: help
help: ; @sed -n 's/^#:help://p' Makefile

# -----------------------------------------------------------------------------
# Dependency Management
#
# Resolves project dependencies, reports available updates, and upgrades
# dependencies within the declared version constraints.
# -----------------------------------------------------------------------------

#:help: deps              | Resolves package and example dependencies
.PHONY: deps
deps:
	@flutter pub get
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter pub get); done

#:help: outdated          | Reports outdated dependencies
.PHONY: outdated
outdated:
	@exec flutter pub outdated

#:help: upgrade           | Upgrades dependencies within existing constraints
.PHONY: upgrade
upgrade:
	@flutter pub upgrade
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter pub upgrade); done

# -----------------------------------------------------------------------------
# Example Applications
#
# Runs example applications on connected devices, generating missing
# Android platform integration when necessary.
# -----------------------------------------------------------------------------

#:help: run-generic       | Runs the generic dial laboratory
#:help: run-grad_based    | Runs the grad-based dial example
#:help: run-acceleration  | Runs the velocity acceleration laboratory
.PHONY: $(addprefix run-,$(EXAMPLES))
$(addprefix run-,$(EXAMPLES)): run-%:
	@cd example/$* && \
		if [ ! -d android ]; then \
			flutter create --platforms=android \
				--project-name $$(sed -n 's/^name: *//p' pubspec.yaml) .; \
		fi && \
		exec flutter run

#:help: devices           | Lists connected devices
.PHONY: devices
devices:
	@exec flutter devices

# -----------------------------------------------------------------------------
# Source Quality and Verification
#
# Provides source formatting, static analysis, automated testing, coverage
# measurement, and comprehensive package and example verification. Corrective
# operations are explicitly invoked and are not part of verification.
# -----------------------------------------------------------------------------

#:help: format            | Formats the library, examples and tests
.PHONY: format
format:
	@dart format lib test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && dart format lib test); done

#:help: format-check      | Checks Dart source code formatting
.PHONY: format-check
format-check:
	@dart format --output=none --set-exit-if-changed lib test
	@set -e; for d in $(EXAMPLES); do \
		(cd example/$$d && dart format --output=none --set-exit-if-changed lib test); \
	done

#:help: analyze           | Runs static analysis
.PHONY: analyze
analyze:
	@flutter analyze --fatal-infos --fatal-warnings
	@set -e; for d in $(EXAMPLES); do \
		(cd example/$$d && flutter analyze --fatal-infos --fatal-warnings); \
	done

#:help: check             | Checks formatting, analysis, and whitespace
.PHONY: check
check: format-check analyze
	@exec git diff --check HEAD

#:help: coverage          | Runs package tests with coverage
.PHONY: coverage
coverage:
	@exec flutter test --coverage

#:help: test              | Runs package and example tests
.PHONY: test
test:
	@flutter test
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter test); done

#:help: verify            | Checks and tests without modifying source
.PHONY: verify
verify: check test

#:help: fix               | Applies available automated Dart fixes
.PHONY: fix
fix:
	@exec dart fix --apply

# -----------------------------------------------------------------------------
# Version and Release Management
#
# Reports the current package version and validates the package for
# publication to pub.dev.
# -----------------------------------------------------------------------------

#:help: version           | Reports the current package version
.PHONY: version
version:
	@sed -n 's/^version: *//p' pubspec.yaml

#:help: publish-check     | Validates the package for publication
.PHONY: publish-check
publish-check:
	@exec flutter pub publish --dry-run

# -----------------------------------------------------------------------------
# Documentation and Archival
#
# Generates package API documentation and creates source archives
# from committed Git revisions.
# -----------------------------------------------------------------------------

#:help: archive           | Archives the committed project source
.PHONY: archive
archive:
	@set -e; revision=$$(git rev-parse --short=8 HEAD); \
		archive=precision_dial-$$(date -u +%Y%m%dT%H%M%SZ)-$$revision.tar.gz; \
		git archive --format=tar.gz --prefix=precision_dial/ --output="$$archive" HEAD; \
		echo "$$archive"

#:help: doc               | Generates locally browsable API documentation
.PHONY: doc
doc:
	@exec dart doc

# -----------------------------------------------------------------------------
# Development Environment Maintenance
#
# Diagnoses the Flutter development environment, removes generated build
# artifacts, and generates missing Android example integration.
# -----------------------------------------------------------------------------

#:help: doctor            | Checks the Flutter development environment
.PHONY: doctor
doctor:
	@exec flutter doctor -v

#:help: clean             | Cleans the build environment
.PHONY: clean
clean:
	@flutter clean
	@set -e; for d in $(EXAMPLES); do (cd example/$$d && flutter clean); done

#:help: regenerate        | Generates missing Android host projects for all examples
.PHONY: regenerate
regenerate:
	@set -e; for d in $(EXAMPLES); do \
		(cd example/$$d && if [ ! -d android ]; then \
			flutter create --platforms=android --project-name $$(sed -n 's/^name: *//p' pubspec.yaml) .; \
		fi); \
	done

# -----------------------------------------------------------------------------
# Composite Workflows
#
# Coordinates existing targets into complete development workflows
# without duplicating their individual responsibilities.
# -----------------------------------------------------------------------------

#:help: all               | Resolves dependencies and verifies the package
.PHONY: all
all: deps verify
