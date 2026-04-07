# Include module-specific config (not overwritten by forceupdate)
include module.mk

CURRENT_YEAR := $(shell date +%Y)

# Template source for updates
TEMPLATE_REPO   := https://raw.githubusercontent.com/GrantStreetGroup/go-module-template/main
TEMPLATE_FILES  := Makefile .golangci.yml
LOCAL_GENERATED := LICENSE.txt README.md
GENERATED_FILES := $(LOCAL_GENERATED) $(TEMPLATE_FILES)

.PHONY: test lint build clean coverage help update forceupdate check-updates
.PHONY: vet fmt tidy realclean release touchfiles fetch-template-files

# Default target
all: test

################################################################################
# Testing targets
################################################################################

# Run tests
test:
	go test -v -race ./...

# Run tests with coverage
coverage:
	go test -v -race -coverprofile=coverage.out ./...
	go tool cover -html=coverage.out -o coverage.html
	@echo "Coverage report: coverage.html"

################################################################################
# Code quality targets
################################################################################

# Run linter (requires golangci-lint)
lint:
	@if ! command -v golangci-lint >/dev/null 2>&1; then \
		echo "golangci-lint not found. Install: https://golangci-lint.run/docs/welcome/install/local/" >&2; \
		exit 1; \
	fi
	golangci-lint run

# Static analysis
vet:
	go vet ./...

# Format code
fmt:
	go fmt ./...

# Run go mod tidy
tidy:
	go mod tidy

# Build (verifies the code compiles)
build:
	go build ./...

################################################################################
# Dynamic file generation targets
################################################################################

# Update all generated files if needed
update: check-updates
	@echo "Everything is up to date, use 'make forceupdate' to override"

# Force update all generated files
forceupdate: touchfiles $(LOCAL_GENERATED) fetch-template-files
	@echo "All generated files updated"

# Check if any generated files need updating
check-updates:
	@NEEDS_UPDATE=0; \
	if [ LICENSE.txt -ot $(MAIN_GO_FILE) ] || ! grep -q "Copyright (c) $(CURRENT_YEAR)" LICENSE.txt 2>/dev/null; then \
		echo "LICENSE.txt needs updating (run 'make forceupdate')"; \
		NEEDS_UPDATE=1; \
	fi; \
	if [ README.md -ot $(MAIN_GO_FILE) ] || [ README.md -ot go.mod ]; then \
		echo "README.md may be out of date (run 'make forceupdate' to regenerate)"; \
		NEEDS_UPDATE=1; \
	fi; \
	if [ $$NEEDS_UPDATE -eq 0 ]; then \
		echo "All local generated files are up to date"; \
	fi
	@echo "Note: Remote template files (Makefile, .golangci.yml) not checked; use 'make forceupdate' to fetch latest"

# Touch source files to force regeneration
touchfiles:
	touch -c $(MAIN_GO_FILE)

# Update LICENSE.txt copyright year
LICENSE.txt: $(MAIN_GO_FILE)
	@if ! grep -q "Copyright (c) $(CURRENT_YEAR)" LICENSE.txt 2>/dev/null; then \
		echo "Updating LICENSE.txt copyright year to $(CURRENT_YEAR)..."; \
		sed -i.bak -E '1s/Copyright \(c\) [0-9]{4}/Copyright (c) $(CURRENT_YEAR)/' LICENSE.txt && rm -f LICENSE.txt.bak; \
		echo "LICENSE.txt updated"; \
	else \
		echo "LICENSE.txt copyright year is already $(CURRENT_YEAR)"; \
	fi

# Generate README.md from godoc (requires go-readme)
# Install with: go install github.com/posener/goreadme/cmd/goreadme@latest
README.md: $(MAIN_GO_FILE) go.mod
	@GOREADME=$$(command -v goreadme 2>/dev/null || echo "$$(go env GOPATH)/bin/goreadme"); \
	if [ -x "$$GOREADME" ]; then \
		echo "Regenerating README.md from godoc..."; \
		$$GOREADME -types -methods -functions -factories > README.md.new; \
		if [ -s README.md.new ]; then \
			mv README.md.new README.md; \
			echo "README.md regenerated from godoc"; \
		else \
			echo "Warning: goreadme produced empty output, keeping existing README.md" >&2; \
			rm -f README.md.new; \
		fi; \
	else \
		echo "Note: goreadme not found, skipping README.md generation"; \
		echo "Install with: go install github.com/posener/goreadme/cmd/goreadme@latest"; \
		touch README.md; \
	fi

# Fetch all template files from remote repo (phony, always runs)
fetch-template-files:
ifeq ($(SKIP_REMOTE_UPDATE),)
	@for f in $(TEMPLATE_FILES); do \
		echo "Fetching $$f..."; \
		curl -fsSL "$(TEMPLATE_REPO)/$$f" -o "$$f.new" || { \
			echo "ERROR: Failed to download $$f" >&2; \
			rm -f "$$f.new"; \
			exit 1; \
		}; \
		if ! cmp -s "$$f.new" "$$f"; then \
			mv "$$f.new" "$$f"; \
			echo "$$f updated"; \
		else \
			echo "$$f is already up to date"; \
			rm -f "$$f.new"; \
		fi; \
	done
else
	@echo "Skipping template file fetch (SKIP_REMOTE_UPDATE is set)"
endif

# Update Makefile from template repo
Makefile:
ifeq ($(SKIP_REMOTE_UPDATE),)
	@echo "Fetching Makefile..."
	@curl -fsSL "$(TEMPLATE_REPO)/Makefile" -o Makefile.new || { \
		echo "ERROR: Failed to download Makefile" >&2; \
		rm -f Makefile.new; \
		exit 1; \
	}
	@if ! cmp -s Makefile.new Makefile; then \
		mv Makefile.new Makefile; \
		echo "Makefile updated"; \
	else \
		echo "Makefile is already up to date"; \
		rm -f Makefile.new; \
	fi
else
	@echo "Skipping Makefile fetch (SKIP_REMOTE_UPDATE is set)"
endif

# Update .golangci.yml from template repo
.golangci.yml:
ifeq ($(SKIP_REMOTE_UPDATE),)
	@echo "Fetching .golangci.yml..."
	@curl -fsSL "$(TEMPLATE_REPO)/.golangci.yml" -o .golangci.yml.new || { \
		echo "ERROR: Failed to download .golangci.yml" >&2; \
		rm -f .golangci.yml.new; \
		exit 1; \
	}
	@if ! cmp -s .golangci.yml.new .golangci.yml; then \
		mv .golangci.yml.new .golangci.yml; \
		echo ".golangci.yml updated"; \
	else \
		echo ".golangci.yml is already up to date"; \
		rm -f .golangci.yml.new; \
	fi
else
	@echo "Skipping .golangci.yml fetch (SKIP_REMOTE_UPDATE is set)"
endif

################################################################################
# Release target
################################################################################

# Create and push a release (run as: make release V=v1.2.3)
release: forceupdate test vet lint
	@if [ -z "$(V)" ]; then \
		echo "ERROR: V is required. Usage: make release V=v1.2.3" >&2; \
		exit 1; \
	fi
	@echo "Creating release $(V)..."
	@echo ""
	@echo "Step 1: Commit any generated file updates"
	@if [ -n "$$(git status --porcelain $(GENERATED_FILES) 2>/dev/null)" ]; then \
		echo "Generated files were updated, committing changes..."; \
		git add $(GENERATED_FILES); \
		git commit; \
		echo "✓ Changes committed"; \
	else \
		echo "✓ No generated file changes to commit"; \
	fi
	@echo ""
	@echo "Step 2: Verify git status"
	@if [ -n "$$(git status --porcelain)" ]; then \
		echo "ERROR: Working directory is not clean. Commit or stash changes first." >&2; \
		git status --short; \
		exit 1; \
	fi
	@echo "✓ Working directory is clean"
	@echo ""
	@echo "Step 3: Update default branch"
	@DEFAULT_BRANCH=$$(git symbolic-ref -q --short refs/remotes/origin/HEAD | sed 's|^origin/||'); \
	if [ -z "$$DEFAULT_BRANCH" ]; then \
		echo "ERROR: Could not determine default branch. Try: git remote set-head origin --auto" >&2; \
		exit 1; \
	fi; \
	git checkout "$$DEFAULT_BRANCH" && git pull
	@echo "✓ On latest default branch"
	@echo ""
	@echo "Step 4: Create annotated tag $(V)"
	@git tag -a $(V) -m "Release $(V)"
	@echo "✓ Tag $(V) created"
	@echo ""
	@echo "Step 5: Push tag to origin (Bitbucket)"
	@git push origin $(V)
	@echo "✓ Pushed to origin"
	@echo ""
	@echo "Step 6: Push to GitHub"
	@if git remote | grep -q '^github$$'; then \
		git push github HEAD; \
		git push github $(V); \
		echo "✓ Pushed to GitHub"; \
	else \
		echo "WARNING: 'github' remote not found. Add it with:"; \
		echo "  git remote add github git@github.com:GrantStreetGroup/$(MODULE_NAME).git"; \
		echo "Then push manually with:"; \
		echo "  git push github $(V)"; \
	fi
	@echo ""
	@echo "Release $(V) complete!"
	@echo ""
	@echo "Verify on pkg.go.dev: https://pkg.go.dev/github.com/GrantStreetGroup/$(MODULE_NAME)@$(V)"

################################################################################
# Cleanup targets
################################################################################

# Clean build artifacts
clean:
	go clean
	rm -f coverage.out coverage.html
	rm -f *.test
	rm -f *.bak
	rm -f *.new

# Real clean - removes all generated and cached files
realclean: clean
	go clean -cache -testcache -modcache
	rm -rf vendor/

################################################################################
# Help target
################################################################################

help:
	@echo "Available targets:"
	@echo ""
	@echo "Testing:"
	@echo "  test          - Run tests with race detector"
	@echo "  coverage      - Run tests with coverage report"
	@echo ""
	@echo "Code Quality:"
	@echo "  lint          - Run golangci-lint"
	@echo "  vet           - Run go vet static analysis"
	@echo "  fmt           - Format code with gofmt"
	@echo "  build         - Verify code compiles"
	@echo "  tidy          - Run go mod tidy"
	@echo ""
	@echo "File Generation:"
	@echo "  update        - Check if generated files need updating"
	@echo "  forceupdate   - Force regenerate all files (including from template repo)"
	@echo "  check-updates - Check which files are out of date"
	@echo ""
	@echo "Release:"
	@echo "  release       - Create and push release tag (requires V=vX.Y.Z)"
	@echo "                  Example: make release V=v1.2.3"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean         - Remove build artifacts"
	@echo "  realclean     - Remove all generated and cached files"
