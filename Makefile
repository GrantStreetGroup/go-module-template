# Module metadata - adjust these for your module
MODULE_NAME    := my-go-module
MAIN_GO_FILE   := module.go
CURRENT_YEAR   := $(shell date +%Y)

.PHONY: test lint build clean coverage help update forceupdate check-updates
.PHONY: vet fmt tidy realclean release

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
forceupdate: LICENSE.txt.update README.md.update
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
		echo "All generated files are up to date"; \
	fi

# Update LICENSE.txt copyright year
LICENSE.txt.update: LICENSE.txt
	@if ! grep -q "Copyright (c) $(CURRENT_YEAR)" LICENSE.txt 2>/dev/null; then \
		echo "Updating LICENSE.txt copyright year to $(CURRENT_YEAR)..."; \
		sed -i.bak -E '1s/Copyright \(c\) [0-9]{4}/Copyright (c) $(CURRENT_YEAR)/' LICENSE.txt && rm -f LICENSE.txt.bak; \
		echo "LICENSE.txt updated"; \
	else \
		echo "LICENSE.txt copyright year is already $(CURRENT_YEAR)"; \
	fi

# Generate README.md from godoc (requires go-readme)
# Install with: go install github.com/posener/goreadme/cmd/goreadme@latest
README.md.update:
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

################################################################################
# Release target
################################################################################

# Create and push a release (run as: make release V=v1.2.3)
release: test vet lint forceupdate
	@if [ -z "$(V)" ]; then \
		echo "ERROR: V is required. Usage: make release V=v1.2.3" >&2; \
		exit 1; \
	fi
	@echo "Creating release $(V)..."
	@echo ""
	@echo "Step 1: Commit any generated file updates"
	@if [ -n "$$(git status --porcelain LICENSE.txt README.md 2>/dev/null)" ]; then \
		echo "Generated files were updated, committing changes..."; \
		git add LICENSE.txt README.md; \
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
	@echo "Step 6: Push tag to GitHub"
	@if git remote | grep -q '^github$$'; then \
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
	@echo "  forceupdate   - Force regenerate LICENSE.txt and README.md"
	@echo "  check-updates - Check which files are out of date"
	@echo ""
	@echo "Release:"
	@echo "  release       - Create and push release tag (requires V=vX.Y.Z)"
	@echo "                  Example: make release V=v1.2.3"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean         - Remove build artifacts"
	@echo "  realclean     - Remove all generated and cached files"
