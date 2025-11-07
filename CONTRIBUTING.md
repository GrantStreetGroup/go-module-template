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

### Installing dependencies

Installing dependencies is the same as any other standard Go module:

```bash
go mod download
```

More information can be found in the [official documentation](https://go.dev/ref/mod#go-mod-download).
