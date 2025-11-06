Contributing to Grant Street Group Open Source Projects
=======================================================

Grant Street Group welcomes contributions, whether they be pull requests,
documentation fixes, new issues, or even publicity.

Our Open Source code lives on GitHub at https://github.com/GrantStreetGroup

The Grant Street code on GitHub follows the standard [GitHub Flow](https://help.github.com/en/articles/github-flow).  This means forking the repo, creating a branch, making commits, and creating a Pull Request.  We also welcome new GitHub Issues for any of our projects.

If you have any questions about things that aren't covered here, we can hopefully provide more help if you email <developers@grantstreet.com>.

## Getting Started

Clone this repo, change to the directory, and run `make test`:

```bash
git clone https://github.com/GrantStreetGroup/[module-name].git
cd [module-name]
make test
```

### Prerequisites

You'll need:
- **Go 1.21 or higher** - [Download and install Go](https://go.dev/doc/install)
- **Make** - Usually pre-installed on Linux/macOS, or available via package managers
- **golangci-lint** (optional, for linting) - [Installation instructions](https://golangci-lint.run/usage/install/)

### Installing Go

If you don't have Go installed or need a different version:

**On Linux/macOS:**

We recommend using a Go version manager like [goenv](https://github.com/go-nv/goenv):

```bash
# Install goenv
git clone https://github.com/go-nv/goenv.git ~/.goenv

# Add to your shell profile (.bashrc, .zshrc, etc.)
export GOENV_ROOT="$HOME/.goenv"
export PATH="$GOENV_ROOT/bin:$PATH"
eval "$(goenv init -)"

# Install Go version
goenv install 1.21.0
goenv local 1.21.0
```

Or download directly from [go.dev/dl](https://go.dev/dl/).
