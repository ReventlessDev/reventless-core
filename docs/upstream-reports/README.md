# Reports to upstream projects

Bug reports for the projects this repo builds on, one folder per project. A report stays here after
it is filed or fixed, as the record of what was wrong and what we did about it.

- **A new report** is `<project>/<short-name>.issue.md`. A comment at its top says that it is a draft,
  where it goes, and which workaround of ours can be dropped once it is fixed.
- **It is written for the upstream maintainers:** a small example that needs nothing of ours, the
  versions, what was expected and what happened.
- **Once filed**, note the issue's link in the file and in the table below. Edit upstream, not here.
- **A fix sent as a pull request** needs no report here: the pull request is the record, and the table
  links to it.

States checked 2027-01-01.

## sury

| Report | Filed | State |
|---|---|---|
| A type marked `@schema` shows its schema in the editor's hover | [pull request #494](https://github.com/DZakh/sury/pull/494) | open; once a release has the fix, drop our workaround, `for_schema` in [`GhostLocations.ml`](../../packages/reventless-ppx/src/ppx/GhostLocations.ml) |
| [Union members after a group of two or more are unreachable](sury/sury-union-regression-issue.md) | [#392](https://github.com/DZakh/sury/issues/392) | fixed in 11.0.0-rc.2 |
| [An absent optional union field fails to encode](sury/sury-rc0-optional-union-encode.md) | [#347](https://github.com/DZakh/sury/issues/347) | closed; no workaround left |
| [An optional union that starts with a literal](sury/sury-alpha11-optional-leading-literal-union.md) | no | fixed in 11.0.0-rc.0 before we filed it |
| [A nested `None` is refused on encode](sury/sury-alpha10-undefined-optional-in-json.issue.md), with a [comment never posted](sury/sury-alpha10-undefined-optional-in-json.comment-311.md) | [#311](https://github.com/DZakh/sury/issues/311) | fixed in 11.0.0-alpha.11 |
| [`nullAsOption` in a variant does not read back what it wrote](sury/sury-alpha8-nullasoption-reverse-bug.issue.md), with [our notes](sury/sury-alpha8-nullasoption-reverse-bug.md) | [#284](https://github.com/DZakh/sury/issues/284) | fixed in 11.0.0-alpha.10 |

## rescript

| Report | Filed | State |
|---|---|---|
| [Rename and hover use positions of another file after `include`](rescript/rescript-include-hover-positions.issue.md) | no, draft | wrong in 12.3.1, fixed in 13.0.0-alpha.8 by [#9331](https://github.com/rescript-lang/rescript/pull/9331); no workaround |
| [A build panics on bytes that are not UTF-8](rescript/rescript-rewatch-utf8-stdout-panic.md) | not needed | fixed in 12.3.1 |

## rescript-jest

| Report | Filed | State |
|---|---|---|
| [`testPromise` does not wait for its promise](rescript-jest/rescript-jest-testpromise-issue.md) | [#134](https://github.com/glennsl/rescript-jest/issues/134) | open; this repo no longer uses the package |
