# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 3.0.0-alpha.41 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.40 (2026-11-19)

### Features

* **dcb:** a pair's events are read across partitions, its hits fetched in batches ([636b9e7](https://github.com/ReventlessDev/reventless-core/commit/636b9e7cdc85c31fe2aa9ca8909fc439f446536d))


# 3.0.0-alpha.39 (2026-11-02)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.38 (2026-11-01)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.37 (2026-10-29)

### Features

* **bindings:** AES-256-GCM in rescript-node and a KMS client in rescript-aws-sdk ([4c57d9a](https://github.com/ReventlessDev/reventless-core/commit/4c57d9a4572b8d4986670f923b57e5b81912e857))


# 3.0.0-alpha.36 (2026-10-25)

* refactor(bindings)!: response fields AWS may omit are optional fields ([8babc00](https://github.com/ReventlessDev/reventless-core/commit/8babc008c4cdd6e88721d856ca35648f0552d5b9))

### BREAKING CHANGES

* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`.



# 3.0.0-alpha.35 (2026-10-23)

### Bug Fixes

* **aws:** a supplied pool without an identity store deploys, and its accounts keep their pool id ([49695ef](https://github.com/ReventlessDev/reventless-core/commit/49695ef79de89925c1e718ee9afa9a6ad7abd1f9))


# 3.0.0-alpha.34 (2026-10-23)

### Features

* **aws:** a slice declaring the identity provider is handed one over the platform's Cognito pool ([b3a933b](https://github.com/ReventlessDev/reventless-core/commit/b3a933bbda475d0ce932a8de30616f738d639417))


# 3.0.0-alpha.33 (2026-10-21)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.32 (2026-10-16)

* feat!(automation): schedules set by events ([53bc436](https://github.com/ReventlessDev/reventless-core/commit/53bc4363dffce81ef36475728bf0dae704716021))

### BREAKING CHANGES

* a hand-written AutomationSlice.Mapping.Make the PPX does
not see must define `let reschedule = _ => []`.



# 3.0.0-alpha.31 (2026-10-15)

* feat!: schedules take a Schedule.time, run on EventBridge Scheduler on AWS ([2d74557](https://github.com/ReventlessDev/reventless-core/commit/2d74557a6304917ded8f2b9f4107af9298c91ac0))

### BREAKING CHANGES

* Schedule.rate is replaced by Schedule.time, and a
schedule's `rate` field is now `time`. A once-only time already past
never fires, locally as on AWS.



# 3.0.0-alpha.30 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.29 (2026-10-06)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.28 (2026-10-01)

### Bug Fixes

* check a plugin's roles against the user pool's groups ([ddb3c42](https://github.com/ReventlessDev/reventless-core/commit/ddb3c422b7226a19800e781abd5f03af18867007))


# 3.0.0-alpha.27 (2026-09-29)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.26 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.25 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.24 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.23 (2026-09-27)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.22 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.21 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.20 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))


# 3.0.0-alpha.19 (2026-09-16)

### Features

* **aws:** bake the component manifest with a command, in CI and by hand ([4b0dccc](https://github.com/ReventlessDev/reventless-core/commit/4b0dccc8fc3b99874108c82db282d73cc93a48e9))
* **aws:** deploy and remove a whole app with deploy-app up and down ([b7d0587](https://github.com/ReventlessDev/reventless-core/commit/b7d0587bd02a4b067a3a9fa21b5f77ea5210d792))


# 3.0.0-alpha.18 (2026-09-11)

### Features

* **aws:** the first administrator is one command, not the console ([5f1a846](https://github.com/ReventlessDev/reventless-core/commit/5f1a84603b21a9feb691a08a148751c6c6e8eca8))
* **aws:** the rest of the cast is a file, not a comment ([aa23581](https://github.com/ReventlessDev/reventless-core/commit/aa23581f09948a47fb451ec2ecf2fc2bdd8e6ee6))


# 3.0.0-alpha.17 (2026-09-09)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.16 (2026-09-08)

### Bug Fixes

* **aws:** the boot files a deploy rewrites in place carry no-cache ([01a4d21](https://github.com/ReventlessDev/reventless-core/commit/01a4d21a50a7890fcbd541f8a336b1333100148a))


# 3.0.0-alpha.15 (2026-09-04)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.14 (2026-08-27)

### Bug Fixes

* **seed-aws:** a throttled control plane aborts the reset hold and blames IAM ([95af263](https://github.com/ReventlessDev/reventless-core/commit/95af263afba7dfdfa9a7fc45f494b302dba4baf8))


# 3.0.0-alpha.13 (2026-08-23)

* feat(aws)!: scope the active-role store to the identity provider ([08e287d](https://github.com/ReventlessDev/reventless-core/commit/08e287db9721977b818bad76671ec4c62be6f9af))

### BREAKING CHANGES

* platform:cognitoUserPoolId is now
platform:identityProviderId (REVENTLESS_IDENTITY_PROVIDER_ID). The old
spelling is still read and warns — do not drop it until the new secret
is in place, because an unset provider id is auto mode, and auto mode
creates a new user pool.



# 3.0.0-alpha.12 (2026-08-18)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.11 (2026-08-15)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.10 (2026-08-14)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.9 (2026-08-13)

### Features

* **aws:** narrow the token to the role a caller chose to act as ([194332f](https://github.com/ReventlessDev/reventless-core/commit/194332fa0af8e13417f72d57904e2ed469747dde))


# 3.0.0-alpha.8 (2026-08-13)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.7 (2026-08-11)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.6 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.5 (2026-08-09)

### Bug Fixes

* **seed-aws:** hold and recycle a stack's runtimes so a reset stays empty ([4baaa38](https://github.com/ReventlessDev/reventless-core/commit/4baaa3827ef30a0adccdef5d2bccc688e7b6686f))


# 3.0.0-alpha.4 (2026-08-05)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 3.0.0-alpha.3 (2026-08-03)

### Features

* **outbound:** let an outbound slice read an aggregate, and geocode addresses with it ([867e63e](https://github.com/ReventlessDev/reventless-core/commit/867e63e774ebc8b78b2b19c78645c8a12a8d06f6))


# 3.0.0-alpha.2 (2026-08-02)

### Features

* **aws:** S3 GetObject->string binding + structure offload resolver ([1274bcc](https://github.com/ReventlessDev/reventless-core/commit/1274bcce29f8a1b70db362a10585c508710e7b56))


# 3.0.0-alpha.1 (2026-08-02)

### Features

* **aws,core,spec,seed-aws:** expire uploads nobody committed a reference to ([f63e84c](https://github.com/ReventlessDev/reventless-core/commit/f63e84c1a11cc350b799a6f69a2e7427cf1ea6e9))


# 3.0.0-alpha.0 (2026-07-31)

* feat(rescript)!: one Node bindings package, not two ([1258d8c](https://github.com/ReventlessDev/reventless-core/commit/1258d8c2b2ff2636b36a849fc5bdf9005c6fb0eb))

### BREAKING CHANGES

* `@reventlessdev/rescript-node-streams` and
`@reventlessdev/rescript-node-zlib` are replaced by
`@reventlessdev/rescript-node`. Module names are unchanged.



# 2.2.0-alpha.25 (2026-07-27)

### Features

* **seed:** guarded AWS store reset (seed:reset) with per-project scope selection ([8446172](https://github.com/ReventlessDev/reventless-core/commit/8446172cbb53776a58f53220d19e96d96ce94508))


# 2.2.0-alpha.24 (2026-07-19)

### Features

* **rescript-aws:** S3 ListObjectVersions + BucketNotification bindings ([f0d464a](https://github.com/ReventlessDev/reventless-core/commit/f0d464aedacea930c56aab4849637316fc151dc5))


# 2.2.0-alpha.23 (2026-07-17)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.22 (2026-07-16)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.21 (2026-07-11)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.20 (2026-06-27)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.19 (2026-06-10)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.18 (2026-06-06)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.17 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.16 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.15 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.14 (2026-05-20)

### Bug Fixes

* **admin:** name the platform Plugins read model in the plural ([afa11a8](https://github.com/ReventlessDev/reventless-core/commit/afa11a8b7314bad5681006c93aa44196eb7c122f))


# 2.2.0-alpha.13 (2026-05-19)

### Bug Fixes

* **aws:** wrap TransactWriteCommand input via .make() before .send() ([a6d65b5](https://github.com/ReventlessDev/reventless-core/commit/a6d65b50986809fc06e8888b3374019bb28df281))


# 2.2.0-alpha.12 (2026-05-19)

### Bug Fixes

* **aws:** set removeUndefinedValues=true on DynamoDB DocumentClient ([12c1ded](https://github.com/ReventlessDev/reventless-core/commit/12c1dedb0ae7fbf1fba8f5b33d76040ad392af7c))


# 2.2.0-alpha.11 (2026-05-16)

### Bug Fixes

* **rescript-aws-sdk:** declare @smithy/node-http-handler dependency ([329966a](https://github.com/ReventlessDev/reventless-core/commit/329966a2ae6c709023dcc390990277cc06f61a19))


# 2.2.0-alpha.10 (2026-05-14)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.9 (2026-04-22)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# 2.2.0-alpha.8 (2026-04-13)

### Bug Fixes

* **aws:** store empty strings as DynamoDB String instead of NULL ([4ceb4f6](https://github.com/ReventlessDev/reventless-core/commit/4ceb4f6716debb1759b43600d032b2207269b35f))


# 2.2.0-alpha.7 (2026-04-13)

### Performance Improvements

* **aws:** skip AppSync schema push when SDL is unchanged ([5b5f30a](https://github.com/ReventlessDev/reventless-core/commit/5b5f30a402f99898739f494528ac0ca47ec1c27d))


# 2.2.0-alpha.6 (2026-04-06)

### Bug Fixes

* add package-specs to all rescript.json to prevent CJS .js output ([780f1e0](https://github.com/ReventlessDev/reventless-core/commit/780f1e035173b73b17b78466ad01fb69c7cca350))


# [2.2.0-alpha.5](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.2.0-alpha.2...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.5) (2026-03-27)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# [2.2.0-alpha.4](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.2.0-alpha.2...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.4) (2026-03-26)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# [2.2.0-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.2.0-alpha.2...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.3) (2026-03-26)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk





# [2.2.0-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.2.0-alpha.1...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.2) (2026-03-12)

### Features

* **deps:** upgrade rescript to 12.2 and migrate Belt usages to stdlib ([eaa96ea](https://github.com/ReventlessDev/reventless-core/commit/eaa96ea61ca40d61573fb5fe2002a1f73d43ce3e))
# [2.2.0-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.2.0-alpha.0...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.1) (2026-03-02)

### Bug Fixes

* **rescript:** stable .res.mjs output for all rescript binding packages ([6d8f8cb](https://github.com/ReventlessDev/reventless-core/commit/6d8f8cbd6ca5152a29bfe1a598a193e4c92549b1))
# [2.2.0-alpha.0](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.1.3-alpha.3...@reventlessdev/rescript-aws-sdk@2.2.0-alpha.0) (2026-03-01)

### Features

* **rescript-effect:** Effect library bindings + stream-based framework handlers ([#30](https://github.com/ReventlessDev/reventless-core/issues/30)) ([f2ca5cf](https://github.com/ReventlessDev/reventless-core/commit/f2ca5cf3d56d66a9f4ab56b543d7bf82e48448dd))
## [2.1.3-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.1.3-alpha.2...@reventlessdev/rescript-aws-sdk@2.1.3-alpha.3) (2026-02-14)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk

## [2.1.3-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.1.3-alpha.1...@reventlessdev/rescript-aws-sdk@2.1.3-alpha.2) (2026-02-12)

**Note:** Version bump only for package @reventlessdev/rescript-aws-sdk

## [2.1.3-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/rescript-aws-sdk@2.1.3-alpha.0...@reventlessdev/rescript-aws-sdk@2.1.3-alpha.1) (2026-02-12)
### Bug Fixes

* exclude private packages from versioning and automate doc CHANGELOG updates ([7581d78](https://github.com/ReventlessDev/reventless-core/commit/7581d78e9825fa6d837da8a136b361dee821660f))

## 2.1.3-alpha.0 (2026-02-12)
### Bug Fixes

* **publish:** add publishConfig to packages for GitHub Package Registry ([987a00a](https://github.com/ReventlessDev/reventless-core/commit/987a00af049fed112aa91fd53d8fad719cd80c94))
