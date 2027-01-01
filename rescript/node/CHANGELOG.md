# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 2.0.0-alpha.27 (2027-01-01)

### Bug Fixes

* **aws:** a function that reads no app event no longer carries every plugin's versions packages, and the versions loader counts a linked package as one the archive carries ([9905bb2](https://github.com/ReventlessDev/reventless-core/commit/9905bb25d2af741c7f1a1f5be3c1ace91c769f9c))


# 2.0.0-alpha.26 (2026-11-02)

### Features

* a view row knows its last change, and the local platform keeps every change ([1a1fd71](https://github.com/ReventlessDev/reventless-core/commit/1a1fd7117d9837696a7c0080dcd6f0983e57780c))


# 2.0.0-alpha.25 (2026-11-01)

### Features

* **local:** the local platform serves its logs and events to whoever watches it ([0c29b0d](https://github.com/ReventlessDev/reventless-core/commit/0c29b0d08c668ad5b948a8017178dad8692647d0))


# 2.0.0-alpha.24 (2026-10-29)

### Features

* **bindings:** AES-256-GCM in rescript-node and a KMS client in rescript-aws-sdk ([4c57d9a](https://github.com/ReventlessDev/reventless-core/commit/4c57d9a4572b8d4986670f923b57e5b81912e857))


# 2.0.0-alpha.23 (2026-10-21)

**Note:** Version bump only for package @reventlessdev/rescript-node





# 2.0.0-alpha.22 (2026-10-08)

### Features

* **node:** bind worker threads, interval timers and the parent pid ([8d25034](https://github.com/ReventlessDev/reventless-core/commit/8d2503404fd33f585c41082bd5622d08e85637e3))


# 2.0.0-alpha.21 (2026-10-06)

### Features

* **node:** the rest of node:fs a code generator reaches for ([e343209](https://github.com/ReventlessDev/reventless-core/commit/e343209dd5c014c4de25da3484da40c8ee8c5193))


# 2.0.0-alpha.20 (2026-09-29)

### Features

* **node, web:** stat, rename, the PATH delimiter, the home directory, a socket timeout, spawn through a shell, Node's timers and a timed abort signal ([1502246](https://github.com/ReventlessDev/reventless-core/commit/15022468bc7c7627fc6c45183ecb15de36d02fab))


# 2.0.0-alpha.19 (2026-09-28)

### Features

* **node:** child processes that run alongside the caller ([8ee08e1](https://github.com/ReventlessDev/reventless-core/commit/8ee08e13b12d74866245698280d64d5feed71268))


# 2.0.0-alpha.18 (2026-09-28)

### Features

* **node:** readline's line and close events, and its own prompt ([ce2d0fa](https://github.com/ReventlessDev/reventless-core/commit/ce2d0faf929d44c88705e20009674254a49f15d7))


# 2.0.0-alpha.17 (2026-09-28)

### Features

* **node:** bind node:test and node:assert, lstatSync, execPath and base64 decoding ([c067e39](https://github.com/ReventlessDev/reventless-core/commit/c067e39ce3a5979f3a18c4761e4673baa6c11ffd))
* **node:** bind readline's promise API, process.platform and spawnSync's shell option ([c166726](https://github.com/ReventlessDev/reventless-core/commit/c166726008a08bb8b4b3e7b9d33dabde02389bad))


# 2.0.0-alpha.16 (2026-09-27)

### Features

* **node:** bind node:test and node:assert, lstatSync, execPath and base64 decoding ([c067e39](https://github.com/ReventlessDev/reventless-core/commit/c067e39ce3a5979f3a18c4761e4673baa6c11ffd))


# 2.0.0-alpha.15 (2026-09-23)

* feat(node)!: every command-line tool reads its arguments through parseArgs ([2e41979](https://github.com/ReventlessDev/reventless-core/commit/2e41979b73646c46356e197e17eb4a3da0154c73))

### BREAKING CHANGES

* NodeProcess.onSignal takes the new NodeProcess.signal
variant (SIGINT | SIGTERM | SIGHUP) instead of a polymorphic variant:
write onSignal(SIGINT, …) for onSignal(#SIGINT, …). Node receives the
same string.



# 2.0.0-alpha.14 (2026-09-23)

### Features

* **node:** bind process.stderr ([a8255b5](https://github.com/ReventlessDev/reventless-core/commit/a8255b5616f4dfa68fef5fa941dfaa092442428b))


# 2.0.0-alpha.13 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))


# 2.0.0-alpha.12 (2026-09-16)

* fix(aws)!: stop a deploy that finds no Lambda layer ([62957f4](https://github.com/ReventlessDev/reventless-core/commit/62957f444ab2120f672b9ac0564f786d64090864))
### Features

* **aws:** bake the component manifest with a command, in CI and by hand ([4b0dccc](https://github.com/ReventlessDev/reventless-core/commit/4b0dccc8fc3b99874108c82db282d73cc93a48e9))
* **aws:** deploy and remove a whole app with deploy-app up and down ([b7d0587](https://github.com/ReventlessDev/reventless-core/commit/b7d0587bd02a4b067a3a9fa21b5f77ea5210d792))

### BREAKING CHANGES

* PulumiAws.Lambda.reventlessLayerArn is now a function that
returns the ARN and throws when there is none. Use Lambda.reventlessLayers()
for a function's layers argument.



# 2.0.0-alpha.11 (2026-09-09)

### Bug Fixes

* **spec:** let the formatter settle the lifecycle model's layout ([09e1742](https://github.com/ReventlessDev/reventless-core/commit/09e17429c24d3b84ee6d324b0641d62db4f0d9f9))


# 2.0.0-alpha.10 (2026-09-08)

### Features

* **seed:** a run says which identity its token carries, not which one it asked for ([063da61](https://github.com/ReventlessDev/reventless-core/commit/063da6110a2d89333bd3d99f4c7cb1bc579d78f0))


# 2.0.0-alpha.9 (2026-09-04)

### Features

* **local:** serve the event tap over a socket, on by default ([1babf96](https://github.com/ReventlessDev/reventless-core/commit/1babf960f032805418e3ac8f25d03ceb3dcd8d20))


# 2.0.0-alpha.8 (2026-08-18)

### Features

* **core:** read a command's lifecycle guard off the GWT corpus, and check [@transition](https://github.com/transition) against it ([057c898](https://github.com/ReventlessDev/reventless-core/commit/057c898761917bd6fc5eb9ac6867c8125709eab4))


# 2.0.0-alpha.7 (2026-08-15)

### Features

* **local:** serve ui-hints.json edits without restarting the platform ([b29b104](https://github.com/ReventlessDev/reventless-core/commit/b29b1044f31f620071423c618486daef9692c614))


# 2.0.0-alpha.6 (2026-08-14)

### Features

* **local:** let the seed tools address a platform, not a guessed file ([98862ad](https://github.com/ReventlessDev/reventless-core/commit/98862adaa4111f605553e4a78bc52a8a488a4ef3))


# 2.0.0-alpha.5 (2026-08-13)

### Features

* **rescript:** bind import.meta so no module reaches for %raw ([c7bd00c](https://github.com/ReventlessDev/reventless-core/commit/c7bd00c0d49ca06cb26a0891a85921219eb87b12))


# 2.0.0-alpha.4 (2026-08-11)

**Note:** Version bump only for package @reventlessdev/rescript-node





# 2.0.0-alpha.3 (2026-08-09)

### Features

* **core,aws:** bundle a runtime extension's companion packages, guard imports at deploy ([e975175](https://github.com/ReventlessDev/reventless-core/commit/e9751758f51582a8e46db362219f725bb5f1bcde))


# 2.0.0-alpha.2 (2026-08-05)

### Features

* **local:** persist the object store beside the SQLite database ([f37e4a1](https://github.com/ReventlessDev/reventless-core/commit/f37e4a1ad3191a97f14f3db7e2ead0e2b27b46c2))


# 2.0.0-alpha.1 (2026-08-02)

### Features

* **rescript-node:** add NodeCrypto.sha256Hex convenience ([047d2a2](https://github.com/ReventlessDev/reventless-core/commit/047d2a297cee4738b9daf50b1c988532db8e13df))


# 2.0.0-alpha.0 (2026-07-31)

* feat(rescript)!: one Node bindings package, not two ([1258d8c](https://github.com/ReventlessDev/reventless-core/commit/1258d8c2b2ff2636b36a849fc5bdf9005c6fb0eb))

### BREAKING CHANGES

* `@reventlessdev/rescript-node-streams` and
`@reventlessdev/rescript-node-zlib` are replaced by
`@reventlessdev/rescript-node`. Module names are unchanged.



This package continues the version line of `@reventlessdev/rescript-node-streams` (1.1.0-alpha.13)
and `@reventlessdev/rescript-node-zlib` (1.1.0-alpha.14), which it replaces. Their changelogs up to
those versions are the history of the modules `NodeStreams` and `NodeZlib`; both module names are
unchanged, so the merge is a dependency swap for consumers.
