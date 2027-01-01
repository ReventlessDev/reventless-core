# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 1.0.0-alpha.51 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.50 (2026-12-06)

### Features

* **seed:** a play step keeps values its view shows, to pass them on ([6f0ccc0](https://github.com/ReventlessDev/reventless-core/commit/6f0ccc0ccfe4bf3179d4da64c88a95aa631858f0))


# 1.0.0-alpha.49 (2026-12-06)

### Features

* **core:** one inbound translation takes several messages ([c4cfd53](https://github.com/ReventlessDev/reventless-core/commit/c4cfd5324af1317f2ae79ba858f753e794d0de1d))


# 1.0.0-alpha.48 (2026-12-03)

### Features

* **seed:** a play posts a device's step through its door ([62eb59d](https://github.com/ReventlessDev/reventless-core/commit/62eb59d4b1dccae252ede22c941f96a3f795505d))


# 1.0.0-alpha.47 (2026-11-22)

### Features

* **seed:** a play file's step can only read a row, as its person ([e31b32a](https://github.com/ReventlessDev/reventless-core/commit/e31b32a04458fe50b7aaab2abb67ddda68201292))
* **seed:** a play step may meet what an earlier play made ([36ab045](https://github.com/ReventlessDev/reventless-core/commit/36ab0451d597ab1949f7d54225c97fba3e1d0c5b))


# 1.0.0-alpha.46 (2026-11-22)

### Features

* **seed:** a play file's step can only read a row, as its person ([e31b32a](https://github.com/ReventlessDev/reventless-core/commit/e31b32a04458fe50b7aaab2abb67ddda68201292))
* **seed:** a play step may meet what an earlier play made ([36ab045](https://github.com/ReventlessDev/reventless-core/commit/36ab0451d597ab1949f7d54225c97fba3e1d0c5b))


# 1.0.0-alpha.45 (2026-11-22)

### Features

* **seed:** a play file says what each step expects ([d2159f3](https://github.com/ReventlessDev/reventless-core/commit/d2159f3bb6358ee43ce57f673fed9cda32805e14))


# 1.0.0-alpha.44 (2026-11-21)

### Features

* **seed:** a played step may act as a person of the accounts file ([7831280](https://github.com/ReventlessDev/reventless-core/commit/7831280b776daffecea80006c47d4e4de1ab7b4b))


# 1.0.0-alpha.43 (2026-11-20)

### Features

* **local:** the local platform starts an app's stand-ins and serves them ([c438a55](https://github.com/ReventlessDev/reventless-core/commit/c438a553a1f8ce897c0264a0bed6631af8a14e48))
* **seed:** a run plays at a pace, repeats until stopped, and reads its adapter from the API ([0218ee4](https://github.com/ReventlessDev/reventless-core/commit/0218ee470bc20cfafee84ca52ae02196084cca3a))
* **seed:** a webhook body is checked against the API, and a speed shortens simulated time ([a1fc0d9](https://github.com/ReventlessDev/reventless-core/commit/a1fc0d9bb4d4e622e70307a7098b056f1f6eb836))
* **standin:** stand-ins send through an app's own doors, one twin per thing ([35c065b](https://github.com/ReventlessDev/reventless-core/commit/35c065bea60268d83de42c49685c6a9f8897efe4))


# 1.0.0-alpha.42 (2026-11-06)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.41 (2026-11-02)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.40 (2026-11-01)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.39 (2026-10-29)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.38 (2026-10-25)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.37 (2026-10-25)

* refactor!: internal results and tool records whose parts may be absent are optional fields ([7009ddf](https://github.com/ReventlessDev/reventless-core/commit/7009ddf5d522f39ec9946a3b5cd062ceae889bbf))

### BREAKING CHANGES

* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`; a destructure of one of them binds a
field that may be absent with `?name`.



# 1.0.0-alpha.36 (2026-10-21)

* feat!: a rejected command says whether the model, the access check or the platform said no ([6a8a6b0](https://github.com/ReventlessDev/reventless-core/commit/6a8a6b0f2f31e766ae26a944c23b0904e51a5865))

### BREAKING CHANGES

* a type error variant with one of those names fails to
compile; rename it for what the model means, such as AlreadyBooked. On
AWS, rebuild every plugin against this release before a client selects
cause: a plugin built earlier answers it with a non-null error.



# 1.0.0-alpha.35 (2026-10-21)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.34 (2026-10-12)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.33 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.32 (2026-10-06)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.31 (2026-09-29)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.30 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.29 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.28 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.27 (2026-09-27)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.26 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.25 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.24 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))


# 1.0.0-alpha.23 (2026-09-17)

### Features

* **seed:** let a data set refuse to start before anything is sent ([6fc5135](https://github.com/ReventlessDev/reventless-core/commit/6fc5135107f9af3016a48423cfee625216babca1))


# 1.0.0-alpha.22 (2026-09-16)

### Bug Fixes

* **aws:** make the demo accounts work on a pool that signs in by email ([97b036f](https://github.com/ReventlessDev/reventless-core/commit/97b036f86979ba55dbbf93d460fe8076c35abf1a))


# 1.0.0-alpha.21 (2026-09-09)

### Bug Fixes

* **seed:** read the claims behind a JWT's JOSE header, not the header ([7d3b4fd](https://github.com/ReventlessDev/reventless-core/commit/7d3b4fd8ae6dfca90f3c16f29b2be67e4e26c28f))
* **seed:** resolve the demo owners from the platform's own accounts ([7000bb3](https://github.com/ReventlessDev/reventless-core/commit/7000bb367cddbed532197c8b234cb3d0320c1c62))
### Features

* **seed:** choose the role a run acts as, instead of inheriting a stored one ([edf41ca](https://github.com/ReventlessDev/reventless-core/commit/edf41ca80f84bf340679f200ebfeeeb4a590ae03))
* **seed:** let a caller ask whether a door opens, without walking through it ([342a142](https://github.com/ReventlessDev/reventless-core/commit/342a1429b6fba79ac46f395b801ce5a0f1e29567))


# 1.0.0-alpha.20 (2026-09-08)

### Features

* **seed:** a run says which identity its token carries, not which one it asked for ([063da61](https://github.com/ReventlessDev/reventless-core/commit/063da6110a2d89333bd3d99f4c7cb1bc579d78f0))


# 1.0.0-alpha.19 (2026-09-04)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.18 (2026-08-27)

### Bug Fixes

* **seed:** one endpoint-side fault throws away every command that landed ([6126dca](https://github.com/ReventlessDev/reventless-core/commit/6126dca7c62d193cf3a4efe379160af8207faa86))


# 1.0.0-alpha.17 (2026-08-20)

### Features

* **seed:** choose the login from the platform's users.yaml ([74e61de](https://github.com/ReventlessDev/reventless-core/commit/74e61de8fba3ee4cc62b368ff12010f162d49db7))


# 1.0.0-alpha.16 (2026-08-18)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.15 (2026-08-16)

### Bug Fixes

* **seed:** let seed:reset take the yes it asks for ([1f646f6](https://github.com/ReventlessDev/reventless-core/commit/1f646f6ce13a4238e92b7047ee31650ccc4de4f3))
* **seed:** report the retirements the projection has actually applied ([91bc877](https://github.com/ReventlessDev/reventless-core/commit/91bc877d90fc69dab76ff0fb9aae9ea989107aed))


# 1.0.0-alpha.14 (2026-08-15)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.13 (2026-08-14)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.12 (2026-08-13)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.11 (2026-08-11)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.10 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.9 (2026-08-05)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.8 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.7 (2026-08-01)

### Features

* **upload:** add the release half of the upload contract via the domain API ([448f887](https://github.com/ReventlessDev/reventless-core/commit/448f88714a5875be420f794a08d482fcf4ba8404))


# 1.0.0-alpha.6 (2026-07-31)

**Note:** Version bump only for package @reventlessdev/reventless-seed





# 1.0.0-alpha.5 (2026-07-31)

### Bug Fixes

* **seed:** address a deployment's per-store upload endpoints ([45b226e](https://github.com/ReventlessDev/reventless-core/commit/45b226e00604af9fd28b6fb0b75ba7d3414791f2))


# 1.0.0-alpha.4 (2026-07-27)

### Features

* **seed:** guarded AWS store reset (seed:reset) with per-project scope selection ([8446172](https://github.com/ReventlessDev/reventless-core/commit/8446172cbb53776a58f53220d19e96d96ce94508))


# 1.0.0-alpha.3 (2026-07-27)

### Features

* **seed:** refuse to seed onto a non-empty store (fresh-store guard) ([987613f](https://github.com/ReventlessDev/reventless-core/commit/987613f0767fc4391297dfeed3a6b19cd76d8157))


# 1.0.0-alpha.2 (2026-07-26)

### Features

* **seed:** per-provider seed scripts, shared machinery, exportable data sets ([ba43e9e](https://github.com/ReventlessDev/reventless-core/commit/ba43e9efab84dd2955b6dafd1e187fd4aad699ad))


# 1.0.0-alpha.1 (2026-07-26)

### Bug Fixes

* **graphql:** give InboundTranslationSlice mutations a resolvable result type ([381b545](https://github.com/ReventlessDev/reventless-core/commit/381b5458c16797404cb8ed95fa853fb1e1ca4199))
### Features

* **example:** geo-point + file command inputs and a map-bearing view ([1cd89e8](https://github.com/ReventlessDev/reventless-core/commit/1cd89e8dbf256a84a2d689df58887203ea345358))
* **seed:** add a reusable GraphQL seeding harness ([e8c2230](https://github.com/ReventlessDev/reventless-core/commit/e8c2230f25d59e7f93518bff2b2a55997395fb2c))
* **seed:** seed product images through the served-bucket upload contract ([7e63efc](https://github.com/ReventlessDev/reventless-core/commit/7e63efccba52de5458efbaa0788ed4564a45ae50))
