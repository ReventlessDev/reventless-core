# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 3.0.0-alpha.236 (2027-01-02)

### Features

* **spec:** the DCB scope check is a typed tool any app can run ([168574e](https://github.com/ReventlessDev/reventless-core/commit/168574e08e98a07717f912aac9d9fed3c370342a))


# 3.0.0-alpha.235 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.234 (2027-01-01)

### Bug Fixes

* **spec:** a shape record with a case that has fields matches itself, so a second deploy is not refused, and a first upcast passes where production's branch does not have the plugin ([26647e4](https://github.com/ReventlessDev/reventless-core/commit/26647e469169c693eedfc056633e71a115d7b89c))


# 3.0.0-alpha.233 (2027-01-01)

### Bug Fixes

* **aws:** an AWS deploy refuses a plugin whose events have old versions until its functions read them, and the shape check refuses a first upcast while production's branch holds no record ([2ba1500](https://github.com/ReventlessDev/reventless-core/commit/2ba1500c04274e720494d5b513858e68118edaa0))
* **core:** a plugin's event versions apply to its own slices' log only, an old event without details that gained one is read, and a deployed view throws on an event newer than its code ([8c82e26](https://github.com/ReventlessDev/reventless-core/commit/8c82e26c51eef9e245f63ea891050cc6dc6827b4))
* **core:** the registry's commands and the plugin extension point's messages heal on read again, a command refused only by a value's rule is not retried, and the shape check accepts changes stored events read through ([bb57061](https://github.com/ReventlessDev/reventless-core/commit/bb57061224b6f6b2d972cfe36531d8857d7e7d9a))
### Features

* **aws:** an AWS deploy compares each plugin with the event shapes its logs hold and refuses code that cannot read them ([dc609dd](https://github.com/ReventlessDev/reventless-core/commit/dc609dd7e4c033eee8eb6e61502b2369ffa844ba))
* **aws:** deployed functions read old event versions: the generator writes a plugin's versions module, every code archive lists it, and each function loads it at its start ([5df2c36](https://github.com/ReventlessDev/reventless-core/commit/5df2c36f48662cd4e0e8ef17553bd0db7a7256c6))
* **core:** a corrected upcast sets aside the snapshots built through the wrong one, and the shape check names the events whose views are to be rebuilt ([c327c30](https://github.com/ReventlessDev/reventless-core/commit/c327c30da1f3d4625cfb7793116e80ba13e4dc1a))
* **examples:** two online-shop examples change a stored event through a versions file, and a documentation page tells an app developer how to change an event that is already stored ([a58d40a](https://github.com/ReventlessDev/reventless-core/commit/a58d40ae46b87458efcc1b02ab9bcbe85408f722))
* **local:** a local store keeps the event shapes its logs were last started with, and a start whose code cannot read them is refused and names the reset ([6229a0b](https://github.com/ReventlessDev/reventless-core/commit/6229a0b4ecd679ce6e9b4f990b15ea5cb93e6830))
* **ppx:** a <Spec>_Versions.res file holds an event's old versions, and the generated Plugin.res lists and registers every one of them ([908f2bd](https://github.com/ReventlessDev/reventless-core/commit/908f2bdfd1eaf46b28ff8a2bf4a424d5cf164278))
* **spec:** EventVersions holds an event type's old versions and brings a stored event of an old version to the current shape on read ([51f5d94](https://github.com/ReventlessDev/reventless-core/commit/51f5d94c9f2cda5d33df622e54562e9fe9b1e5c8))
* **spec:** versions production never held can be given up on purpose, recorded in the shape file and accepted only where a deployment other than production stored them ([e15aad3](https://github.com/ReventlessDev/reventless-core/commit/e15aad32e7707043af46fb1f464cf22047ec6d01))


# 3.0.0-alpha.232 (2026-12-26)

### Features

* **gwt:** a flow's automation is handed the rows of the view it works through ([8fb411a](https://github.com/ReventlessDev/reventless-core/commit/8fb411a6ad8ce5f0857c34b4027039b82bf00a6d))


# 3.0.0-alpha.231 (2026-12-09)

### Bug Fixes

* **core:** a command sent past the mutation takes its moment from its meta ([de00379](https://github.com/ReventlessDev/reventless-core/commit/de00379c97512516b3e910bd9064e86950e60640))


# 3.0.0-alpha.230 (2026-12-08)

### Bug Fixes

* **spec:** an id an event holds only in a list is no partition key ([6b98d26](https://github.com/ReventlessDev/reventless-core/commit/6b98d26d728349d7db0cba219c3e0b2cfd613a98))


# 3.0.0-alpha.229 (2026-12-07)

### Features

* **automation:** an automation works through a view's rows while a time lasts ([e95920c](https://github.com/ReventlessDev/reventless-core/commit/e95920c73d5c1e25851780f14b7e3c8958ad80e4))


# 3.0.0-alpha.228 (2026-12-07)

### Bug Fixes

* **spec:** a key a decision reads whole is another entity's, for its partition ([3d72e5c](https://github.com/ReventlessDev/reventless-core/commit/3d72e5c87e77533a97037a5a305d8e09ec3e9cc6))


# 3.0.0-alpha.227 (2026-12-06)

### Features

* **core:** one inbound translation takes several messages ([c4cfd53](https://github.com/ReventlessDev/reventless-core/commit/c4cfd5324af1317f2ae79ba858f753e794d0de1d))


# 3.0.0-alpha.226 (2026-12-06)

### Features

* **spec:** money takes a percent and splits by ratio, each with its rounding said ([d168c56](https://github.com/ReventlessDev/reventless-core/commit/d168c5688934d9024a19e9c0dca0dddfbcc347d3))


# 3.0.0-alpha.225 (2026-12-05)

### Features

* **core:** a logged message is a record with stated fields ([9bad8f8](https://github.com/ReventlessDev/reventless-core/commit/9bad8f825a142bed6f0640edd192717709e5569d))
* **local:** the platform API says what the platform provisions ([1b57da0](https://github.com/ReventlessDev/reventless-core/commit/1b57da0638de626e6f40998e0d87226939146cd1))
* **spec:** a record per provisioned capability ([edaac4f](https://github.com/ReventlessDev/reventless-core/commit/edaac4f54a5a829f2bdd946256acd61e81878245))


# 3.0.0-alpha.224 (2026-12-03)

### Features

* **example:** the hybrid shop invites merchandisers, and a deploy asks an invitation-only plugin for what an invitation needs ([b7fb75c](https://github.com/ReventlessDev/reventless-core/commit/b7fb75c1babb6cc9538e22e39977dce8342eb491))
* **registration:** invitations are gated by who may invite, can be resent and withdrawn, and are listed ([544c46b](https://github.com/ReventlessDev/reventless-core/commit/544c46bf356bbf9a1cfb52f641d8cae86066aa1c))


# 3.0.0-alpha.223 (2026-12-03)

### Features

* **spec:** a plugin names the outside system of a packaged translation ([940992e](https://github.com/ReventlessDev/reventless-core/commit/940992eedc12593c0d16e6eedcc86c2888338622))


# 3.0.0-alpha.222 (2026-12-02)

### Features

* **spec:** a command keeps where its request came from ([0e99e79](https://github.com/ReventlessDev/reventless-core/commit/0e99e7913a4f26d42c91e2ac8508ed7f6ec03cf4))
* **spec:** a command knows when, and in which language, it was sent ([b35abdb](https://github.com/ReventlessDev/reventless-core/commit/b35abdb885d479a1cfcda0cd6213d2643164b8e6))


# 3.0.0-alpha.221 (2026-11-30)

### Bug Fixes

* **lifecycle:** a scenario a package's suite says opaquely is read from the app's recording of it ([3d333c3](https://github.com/ReventlessDev/reventless-core/commit/3d333c326b89e81cf7868a8546fd245cadd425e7))
### Features

* **values:** a value type's words in code are English, other languages are catalogues ([30ce800](https://github.com/ReventlessDev/reventless-core/commit/30ce800ae9d0f2fb9292f01ebd75812a6e4795c4))


# 3.0.0-alpha.220 (2026-11-29)

### Features

* **platform:** publish each value type a plugin's fields are of ([12fe41a](https://github.com/ReventlessDev/reventless-core/commit/12fe41ad8b7eff6bc7427a0ba36c5ce6f1a4968b))
* **ppx:** a field's type says it is a declared text value ([8e5f9a1](https://github.com/ReventlessDev/reventless-core/commit/8e5f9a19a3b0b2dd1cc2e4e2ecbdab297fec816f))
* **registration:** a package's conformance suite counts in the lifecycle harvest of every plugin that lists it ([9b9d2c7](https://github.com/ReventlessDev/reventless-core/commit/9b9d2c7ca0ea9bf4356a977df0856d4d1866f0df))
* **registration:** the package ships its scenarios as a suite an app runs against its own table ([90d505a](https://github.com/ReventlessDev/reventless-core/commit/90d505a20502d15ae0b21d5030025a29e7e161c3))
* **semantic:** a name, a person's name, text, a count, a probability, a month, a language ([93f3e9c](https://github.com/ReventlessDev/reventless-core/commit/93f3e9cb0a729f9f794db818e89fe110682c4850))
* **semantic:** a recorded event is read by its shape, not its value rules ([f48e668](https://github.com/ReventlessDev/reventless-core/commit/f48e6683a5f39393fdd72a25bee1728658e89567))
* **semantic:** a refused value says why, with its rule ([4d9cd1c](https://github.com/ReventlessDev/reventless-core/commit/4d9cd1c6d133568077ebcc2c718a6d74d5d26545))
* **semantic:** a value type anyone may declare, its rules written as data ([7c3898a](https://github.com/ReventlessDev/reventless-core/commit/7c3898a7dd177230bea87cb56e372bf940bb3f9a))
* **semantic:** an email, a phone number and a person's name are personal by their type ([8e25c80](https://github.com/ReventlessDev/reventless-core/commit/8e25c803cf9e516768def1dafcf8ec8a8eca7173))
* **semantic:** only core makes a value type with core's names ([e902ac1](https://github.com/ReventlessDev/reventless-core/commit/e902ac17b7f76e54816f9415f41454c51baaf948))


# 3.0.0-alpha.219 (2026-11-27)

### Features

* **dcb:** a decision reads a small kind of event whole ([ec618b4](https://github.com/ReventlessDev/reventless-core/commit/ec618b47f185f72a202391bb7a0c2e4d48a5c932))


# 3.0.0-alpha.218 (2026-11-26)

### Features

* **core:** a store says how it orders, and a read model sorts by every plain field where it can ([f1fd83b](https://github.com/ReventlessDev/reventless-core/commit/f1fd83b13665419a51d7142f9220d39877faee40))


# 3.0.0-alpha.217 (2026-11-25)

### Bug Fixes

* **dcb:** a code presented to a decision finds the event its tag records ([45f0d87](https://github.com/ReventlessDev/reventless-core/commit/45f0d87d9ef4df760409468819d81052e28cf0d5))


# 3.0.0-alpha.216 (2026-11-24)

### Features

* **spec:** a reference code is made by the platform and found by its value ([41c8e83](https://github.com/ReventlessDev/reventless-core/commit/41c8e83b507e9cd5222394472cfee360d836a49b))


# 3.0.0-alpha.215 (2026-11-23)

### Features

* **spec:** energy is power held over time ([a3a0f54](https://github.com/ReventlessDev/reventless-core/commit/a3a0f54a729db884bbdeecd4371ed7b4be1b821c))


# 3.0.0-alpha.214 (2026-11-23)

### Bug Fixes

* **spec:** the visitor request count test names its module, so a fresh build compiles it first ([7fef285](https://github.com/ReventlessDev/reventless-core/commit/7fef285efb5896c52e644e38bb07d6ca9e858352))
### Features

* **aws:** a view for visitors has a limit of its own, and a door allows 20 an hour ([3eeef52](https://github.com/ReventlessDev/reventless-core/commit/3eeef52292be1c8f19598e84654cf59ca5389136))
* **core:** a plugin with doors for visitors counts their requests in a view its operators read ([a8e7612](https://github.com/ReventlessDev/reventless-core/commit/a8e76126ed5d3476c09fdd3f2b4a51cc2288f6e0))


# 3.0.0-alpha.213 (2026-11-23)

### Bug Fixes

* **live:** a live update carries a trail's dates as a read returns them ([83e857f](https://github.com/ReventlessDev/reventless-core/commit/83e857fb5fae64c869f7b4e973e47439b6b739a3))


# 3.0.0-alpha.212 (2026-11-22)

### Features

* **spec:** money is written down as people say it, and counted in minor units inside ([0588a5a](https://github.com/ReventlessDev/reventless-core/commit/0588a5ac4542930d518985764aaaeecf2356e4c9))


# 3.0.0-alpha.211 (2026-11-22)

### Bug Fixes

* **aws:** a deployed function loads a slice body a plugin applies to its declaration ([b83e7d2](https://github.com/ReventlessDev/reventless-core/commit/b83e7d27ba9b04eb6ffb9dc67300811d8e0cab28))


# 3.0.0-alpha.210 (2026-11-22)

### Bug Fixes

* **spec:** a limit with a fraction or a trailing word is refused ([94a019e](https://github.com/ReventlessDev/reventless-core/commit/94a019e0255c2c845c8bcec3e6445dac725487ff))
### Features

* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **registration:** a self-service role starts open or closed, per platform ([3cf8de0](https://github.com/ReventlessDev/reventless-core/commit/3cf8de045bb893a8b0579cd1351a892fb7c4dbf4))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))
* **registration:** the shell is told how a role starts, and how to open and close it ([4ce8b28](https://github.com/ReventlessDev/reventless-core/commit/4ce8b28967d90f918e97ea79800f8863b48cccbc))
* **seed:** backfill a trail's derived dates on stored view rows ([7663b39](https://github.com/ReventlessDev/reventless-core/commit/7663b3977f25f3d03426853d7afb51892ed5ce17))


# 3.0.0-alpha.209 (2026-11-22)

### Bug Fixes

* **spec:** a limit with a fraction or a trailing word is refused ([94a019e](https://github.com/ReventlessDev/reventless-core/commit/94a019e0255c2c845c8bcec3e6445dac725487ff))
### Features

* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **registration:** a self-service role starts open or closed, per platform ([3cf8de0](https://github.com/ReventlessDev/reventless-core/commit/3cf8de045bb893a8b0579cd1351a892fb7c4dbf4))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))
* **registration:** the shell is told how a role starts, and how to open and close it ([4ce8b28](https://github.com/ReventlessDev/reventless-core/commit/4ce8b28967d90f918e97ea79800f8863b48cccbc))
* **seed:** backfill a trail's derived dates on stored view rows ([7663b39](https://github.com/ReventlessDev/reventless-core/commit/7663b3977f25f3d03426853d7afb51892ed5ce17))


# 3.0.0-alpha.208 (2026-11-22)

### Features

* **aws:** a trail's opted-in states are DynamoDB indexes the list door queries ([5cb84bc](https://github.com/ReventlessDev/reventless-core/commit/5cb84bcf23da2afbbb4d81965e2b6780ef6f1541))
* **core:** a view reads its trail's dates over GraphQL ([76bb419](https://github.com/ReventlessDev/reventless-core/commit/76bb4190974e56de217e34e077a5a680c4649f26))
* **core:** derive each state's entry dates from a lifecycle trail ([c21ec0a](https://github.com/ReventlessDev/reventless-core/commit/c21ec0aed905bafcc5cbaa2b41a7ff93c55b38b0))
* **core:** filter and sort a view by its trail's opted-in dates ([5cf4392](https://github.com/ReventlessDev/reventless-core/commit/5cf43928492dd7255e3576c3fcc0250971e3cc70))
* **ppx:** [@trail](https://github.com/trail) names the states a view filters and sorts by on the server ([9270790](https://github.com/ReventlessDev/reventless-core/commit/9270790592173899c86dc90aa0dcfe0d585b6dc2))


# 3.0.0-alpha.207 (2026-11-21)

### Features

* **local:** a refused start says why as data ([2771ca2](https://github.com/ReventlessDev/reventless-core/commit/2771ca2e4932f6d3c0836e6f3a9265c4e764b0e4))


# 3.0.0-alpha.206 (2026-11-21)

### Features

* **gwt:** a flow runs what was sent, states rows and acceptance, and keeps time ([0d418c9](https://github.com/ReventlessDev/reventless-core/commit/0d418c9f890a4255d5b906f1246ccb705d3a9a6a))
* **gwt:** a flow says who acts, reacts once, and starts after another ([1cae4fc](https://github.com/ReventlessDev/reventless-core/commit/1cae4fcc3d0a3c2743efaba0ea876ff3e02664ec))
* **gwt:** a plugin's flow steps come ready-made, and a failure names its step ([861bb08](https://github.com/ReventlessDev/reventless-core/commit/861bb08cea20b006fd44f08b6c10c51774487faf))
* **gwt:** a system's boundary is tested without a test written, and a flow reaches every part ([9475f85](https://github.com/ReventlessDev/reventless-core/commit/9475f858027b55a819b5132b25b9d2e186ade934))


# 3.0.0-alpha.205 (2026-11-20)

### Features

* **spec:** a translation tells one thing something through a devices capability ([548f28b](https://github.com/ReventlessDev/reventless-core/commit/548f28bcff1caa6f40273619826a387f0bcf9b70))


# 3.0.0-alpha.204 (2026-11-19)

### Bug Fixes

* **spec:** the catalogue keeps a unit whole and spells it as written ([f3da9ed](https://github.com/ReventlessDev/reventless-core/commit/f3da9ed2fd3b419a50b985daceb02ba4b46ebcf9))
### Features

* **aws:** a fence first written after the backfill is trusted from its first event ([555dd09](https://github.com/ReventlessDev/reventless-core/commit/555dd09acd41a69347d95284062a9e39793862cb))
* **dcb:** a cross-partition read checks it saw every event its fence counted ([3c9f343](https://github.com/ReventlessDev/reventless-core/commit/3c9f34374c49834923a17432aab9c41672232108))
* **dcb:** a pair's events are read across partitions, its hits fetched in batches ([636b9e7](https://github.com/ReventlessDev/reventless-core/commit/636b9e7cdc85c31fe2aa9ca8909fc439f446536d))
* **dcb:** a pair's writers keep a fence of the reader's, and the reader checks it ([a347a14](https://github.com/ReventlessDev/reventless-core/commit/a347a1412da4db3ecbf2c68cfb8dc1377f9a5bc2))
* **dcb:** a slice can mark its own key on a consumed event to read it across partitions ([bf380ee](https://github.com/ReventlessDev/reventless-core/commit/bf380eeffeed7a1d29ef114c8f8e500a6af306d4))
* **dcb:** an append checks a cross-partition fence's count, not its position ([86f60cd](https://github.com/ReventlessDev/reventless-core/commit/86f60cd889a2a70346223a8669224d4d756f6455))
* **spec:** a field holds a quantity in its unit, and a price per unit is money ([b35c911](https://github.com/ReventlessDev/reventless-core/commit/b35c911b5c18e5c973e18494887e19a1dcd622d3))


# 3.0.0-alpha.203 (2026-11-16)

### Features

* **spec:** a state change slice has a name in the app's catalogue ([eee73b3](https://github.com/ReventlessDev/reventless-core/commit/eee73b37f710dc2a29249339aa1c39fae149da5c))
* **spec:** the catalogue names enum values and fields inside records ([aa793e4](https://github.com/ReventlessDev/reventless-core/commit/aa793e4163a8bea281c392396e31de18e6fce5d0))


# 3.0.0-alpha.202 (2026-11-16)

### Bug Fixes

* **dcb:** a partition is a key every event the slice writes carries ([5dae458](https://github.com/ReventlessDev/reventless-core/commit/5dae458443e9dafc119a941962194e315b3c051e))
* **dcb:** no composite-read warning for a query that fans out ([67b38e5](https://github.com/ReventlessDev/reventless-core/commit/67b38e51c8d6156f52ab5f969987bf2393c573d6))


# 3.0.0-alpha.201 (2026-11-15)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.200 (2026-11-12)

### Bug Fixes

* **dcb:** a decision reads its own history by its own key, whoever wrote it ([30ee872](https://github.com/ReventlessDev/reventless-core/commit/30ee872e038049445cb2395ab204bc0c73cddf2f))


# 3.0.0-alpha.199 (2026-11-11)

### Features

* **local:** a mail is written in the language of the account it goes to ([71cfabc](https://github.com/ReventlessDev/reventless-core/commit/71cfabc26bcb2ad94e53d9d99c949e7755e0753a))
* **local:** a person can set the language their account reads in ([b6a37f4](https://github.com/ReventlessDev/reventless-core/commit/b6a37f47f0d602911b56a3265e7b0c2ff94974bb))
* **local:** how far each language is translated, and the release gate ([889cf94](https://github.com/ReventlessDev/reventless-core/commit/889cf9470fcef1a9470557a959a368887b6c6165))
* **ppx:** [@plural](https://github.com/plural) names a view's plural and an uploadable field's store ([a6a0fb0](https://github.com/ReventlessDev/reventless-core/commit/a6a0fb085ca528afafafd78b23fbb84c6823fcd1))
* **ppx:** [@singular](https://github.com/singular) names a view's singular where the English rule is wrong ([1f114a4](https://github.com/ReventlessDev/reventless-core/commit/1f114a4a5d8857596f61e009e24718fb59c9c23d))
* **registration:** a visitor's mails are written in the language they asked in ([b677e08](https://github.com/ReventlessDev/reventless-core/commit/b677e08cafe11af28cf917270f9ae8fafb2425da))
* **spec:** a plugin's catalogue names the plugin itself ([c634918](https://github.com/ReventlessDev/reventless-core/commit/c634918850afa85013c61f265427dc324e99e95c))
* **spec:** a server's messages are written in the recipient's language ([31bbf5f](https://github.com/ReventlessDev/reventless-core/commit/31bbf5f0a613131113d6f3e8a569578d29c439af))


# 3.0.0-alpha.198 (2026-11-09)

### Features

* **local:** generate a plugin's catalogue of its own words ([1043fec](https://github.com/ReventlessDev/reventless-core/commit/1043fec025868be4ee04e6ab5420dfc1ed2edb58))


# 3.0.0-alpha.197 (2026-11-08)

* feat(core)!: an automation or outbound translation hears that its command was refused ([8c9b4b6](https://github.com/ReventlessDev/reventless-core/commit/8c9b4b6c643a5a9e95c85f823fbc333638224346))

### BREAKING CHANGES

* an AutomationSlice Automation module written outside an
@@reventless.automation file must declare onExhausted with ~lastError. External
consumers need the republished reventless-ppx for the injection.



# 3.0.0-alpha.196 (2026-11-08)

### Bug Fixes

* **dcb:** a query clause with no event type matches nothing in every store, and a slice that consumes nothing records without a read ([962fd6a](https://github.com/ReventlessDev/reventless-core/commit/962fd6afd68e22142ae8f47d2603b25d4191fe02))


# 3.0.0-alpha.195 (2026-11-06)

### Bug Fixes

* **deps:** update sury to 11.1.0 ([512bc78](https://github.com/ReventlessDev/reventless-core/commit/512bc78da92c03664fa52fb3ab32df65f5e49b19))


# 3.0.0-alpha.194 (2026-11-05)

### Features

* **local:** the command outcomes can be read by the flows they started ([e43819d](https://github.com/ReventlessDev/reventless-core/commit/e43819da448ab09ea39a39636a0ef065e3f0c34b))


# 3.0.0-alpha.193 (2026-11-02)

### Features

* a view row knows its last change, and the local platform keeps every change ([1a1fd71](https://github.com/ReventlessDev/reventless-core/commit/1a1fd7117d9837696a7c0080dcd6f0983e57780c))
* **local:** the local platform counts its metrics instead of logging them ([76c6094](https://github.com/ReventlessDev/reventless-core/commit/76c60946fa74520519dccb4ae39fae5880817832))
* **local:** the local platform keeps every command outcome ([252ed2e](https://github.com/ReventlessDev/reventless-core/commit/252ed2ea46f2634b86851aea402e94af7c371f10))


# 3.0.0-alpha.192 (2026-11-01)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.191 (2026-10-30)

### Features

* **spec:** an aggregate keyed by its owner's id refuses other callers ([e05f287](https://github.com/ReventlessDev/reventless-core/commit/e05f287eee959d26190af494691c4fa472797cad))


# 3.0.0-alpha.190 (2026-10-30)

### Features

* **automation:** a work item with personal data is stored like an event ([f9e173f](https://github.com/ReventlessDev/reventless-core/commit/f9e173fb6f1dc671900052f2c4b6590ee99b5bdf))


# 3.0.0-alpha.189 (2026-10-30)

### Features

* **outbound:** a work item with personal data is stored like an event ([5588bbe](https://github.com/ReventlessDev/reventless-core/commit/5588bbeaccc5032800d02871243c70147c669ebd))


# 3.0.0-alpha.188 (2026-10-30)

### Features

* **pii:** in an aggregate's spec, a field that names no subject is about the aggregate ([dc77529](https://github.com/ReventlessDev/reventless-core/commit/dc7752955fb97c34fd9512ac79fbd0242f05ce32))


# 3.0.0-alpha.187 (2026-10-30)

### Features

* **pii:** a provider can be installed while it is built, and a deployment can require one ([3ce346f](https://github.com/ReventlessDev/reventless-core/commit/3ce346f66063af9221800278595abcfb7bf95884))


# 3.0.0-alpha.186 (2026-10-29)

* feat(core)!: every reader opens a sealed field, with the keys its batch prepared ([d4ac204](https://github.com/ReventlessDev/reventless-core/commit/d4ac204c307d34617d4e32c556030b44bb55b178))

### BREAKING CHANGES

* `Pii.provider` has `prefetch` and `openNow` in place of `open_`.

Not yet: `prepare` in the AWS entry points, the conformance scenario, the runs on
DynamoDB and Postgres.

Begins step PD10 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.185 (2026-10-29)

* feat(core)!: every reader opens a sealed field, with the keys its batch prepared ([d4ac204](https://github.com/ReventlessDev/reventless-core/commit/d4ac204c307d34617d4e32c556030b44bb55b178))

### BREAKING CHANGES

* `Pii.provider` has `prefetch` and `openNow` in place of `open_`.

Not yet: `prepare` in the AWS entry points, the conformance scenario, the runs on
DynamoDB and Postgres.

Begins step PD10 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.184 (2026-10-29)

### Features

* **core:** an event's personal fields are sealed once at append and opened on read ([ef3daae](https://github.com/ReventlessDev/reventless-core/commit/ef3daae9ad02090b9ec6de4decbe41c44b5dd554))


# 3.0.0-alpha.183 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))
### Features

* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.182 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))
### Features

* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.181 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.180 (2026-10-29)

* feat(registration)!: the ledger tags an address by its keyed fingerprint ([ccafddf](https://github.com/ReventlessDev/reventless-core/commit/ccafddfc7eb8039687afc62a483ce34b8e7081dd))
* feat(core)!: the caller's IP address leaves the messages a request causes ([aa9e8c7](https://github.com/ReventlessDev/reventless-core/commit/aa9e8c79c0360528a5cfeda2bb88d1da52f28674))
### Features

* **spec:** personal data has a type, three stored forms and a provider seam ([134c0d1](https://github.com/ReventlessDev/reventless-core/commit/134c0d1e0a3c97304a5cd418db76c7d6b3447dcb))
* **upload:** an upload's path carries nothing a person typed ([456c88c](https://github.com/ReventlessDev/reventless-core/commit/456c88c4ccee6a50943e3a71011a2e78aef0d770))

### BREAKING CHANGES

* `Secrets.t` has a third field, `fingerprint`; a hand-built provider
adds it. `Register` and `Invite` take `address`, and their `email` is the
fingerprint from `ContactAddressId.fingerprint`, not `makeFromString(address)`.

Step PD5 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1
* `Message.generateMeta` no longer takes `~ip`. Drop the argument; a
message that must carry the address declares it as a field of its own payload.

Step PD3 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.179 (2026-10-29)

* refactor!: drop `dcbSources`, the cross-plugin DCB subscription nobody declared ([cf3b66d](https://github.com/ReventlessDev/reventless-core/commit/cf3b66d8c1b5d87673197b64eaee174598bb8253))

### BREAKING CHANGES

* `Reventless.Plugin.extensionDefinition` has no `dcbSources`
field, and `Platform_PluginExtensions.dcbSources` is gone from the GraphQL
schema. A query that selects it fails as a whole; drop the selection.



# 3.0.0-alpha.178 (2026-10-25)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.177 (2026-10-25)

### Features

* **admission:** the open-roles view marks itself, and the shell's key names its query ([4b91015](https://github.com/ReventlessDev/reventless-core/commit/4b910153c3c477b6830ce4636b93ed5b4dfde482))


# 3.0.0-alpha.176 (2026-10-25)

### Bug Fixes

* **core:** the plugin-structures query carries a plugin's admission and its doors ([c881564](https://github.com/ReventlessDev/reventless-core/commit/c881564eefe9d9d67fd14a792ca4788a89cf40df))
* **spec:** the generator reads a value off its line without the trailing comment ([46e2e60](https://github.com/ReventlessDev/reventless-core/commit/46e2e60a892eed2fa84cedb806f3132695e77330))
* refactor!: internal results and tool records whose parts may be absent are optional fields ([7009ddf](https://github.com/ReventlessDev/reventless-core/commit/7009ddf5d522f39ec9946a3b5cd062ceae889bbf))
* refactor(aws)!: deploy and runtime configuration a function may lack are optional fields ([de80a54](https://github.com/ReventlessDev/reventless-core/commit/de80a546501a97b39cbe71200120f062bb260da4))
* refactor(aws)!: command-line arguments a tool may not be given are optional fields ([82d5880](https://github.com/ReventlessDev/reventless-core/commit/82d5880e9aeda73fe9625dee73a1ca633b20a59a))
* refactor(spec)!: the plugin structure's optional parts are optional fields ([130bad5](https://github.com/ReventlessDev/reventless-core/commit/130bad581caf725a9d61b5a3df3d012e4f8ba402))
* feat!: an inbound translation is async and handed the platform's capabilities, and its audit row withholds sensitive fields ([dae6049](https://github.com/ReventlessDev/reventless-core/commit/dae6049e084f81408a494a2cd2011ec564dda65c))
### Features

* a door open to anonymous callers is limited per source address, and answers Throttled past the limit ([259a671](https://github.com/ReventlessDev/reventless-core/commit/259a671969dd25579d26227a8fe80cba3194f0aa))
* a plugin declares per role how a person is admitted, and the local platform honors the self-service and provisioned halves ([9c37bf5](https://github.com/ReventlessDev/reventless-core/commit/9c37bf50f15cac1703bf2c351713518121a56211))
* a stash capability holds a value for minutes outside the log and hands it over once ([627f285](https://github.com/ReventlessDev/reventless-core/commit/627f28529ead2d2d31bdd091c9f42e7faca40f6f))
* **local:** the platform reads its accounts file again when it changes ([eeb2b5f](https://github.com/ReventlessDev/reventless-core/commit/eeb2b5f8ec9d5baca2d2d8bfb81260f07713a3a6))
* self-registration ships as a library of slices an app's plugin lists ([43883ca](https://github.com/ReventlessDev/reventless-core/commit/43883ca382339033f934c3ef92585dc8fde8bd37))
* **spec:** a plugin composes slices an installed package provides ([521d77a](https://github.com/ReventlessDev/reventless-core/commit/521d77aa01def679aab41f09c079850d6fe43e64))

### BREAKING CHANGES

* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`; a destructure of one of them binds a
field that may be absent with `?name`.
* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`.
* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`.
* code that builds these records drops `name: None`, writes
`name: x` for `name: Some(x)`, and `name: ?x` for a value already of type
option.
* an inbound translation's translate takes ~capabilities and
returns a promise, and its spec must declare capabilityNeeds ([] for one that
only maps input). FromSlice steps return promises.



# 3.0.0-alpha.175 (2026-10-22)

### Features

* **local:** the local platform provisions an identity provider over the accounts file ([1a46867](https://github.com/ReventlessDev/reventless-core/commit/1a46867ac391b3b4a2d6973606d782547190dcb8))


# 3.0.0-alpha.174 (2026-10-22)

### Features

* **local:** the local platform provisions an identity provider over the accounts file ([1a46867](https://github.com/ReventlessDev/reventless-core/commit/1a46867ac391b3b4a2d6973606d782547190dcb8))


# 3.0.0-alpha.173 (2026-10-21)

### Bug Fixes

* **ppx:** [@partition](https://github.com/partition)Tag and [@cross](https://github.com/cross)Partition keep a [@ref](https://github.com/ref) on the same field ([bf1aefd](https://github.com/ReventlessDev/reventless-core/commit/bf1aefdb91eafb3e30c298e927433e511a27f130))


# 3.0.0-alpha.172 (2026-10-21)

* feat!: a rejected command says whether the model, the access check or the platform said no ([6a8a6b0](https://github.com/ReventlessDev/reventless-core/commit/6a8a6b0f2f31e766ae26a944c23b0904e51a5865))

### BREAKING CHANGES

* a type error variant with one of those names fails to
compile; rename it for what the model means, such as AlreadyBooked. On
AWS, rebuild every plugin against this release before a client selects
cause: a plugin built earlier answers it with a non-null error.



# 3.0.0-alpha.171 (2026-10-21)

* feat!: a state view's row key is module Id ([08c9726](https://github.com/ReventlessDev/reventless-core/commit/08c972659a3d689a39fd5e2f2026597155e92210))
* feat!: a plugin structure's component definitions are read-side and write-side defs ([ea2ab69](https://github.com/ReventlessDev/reventless-core/commit/ea2ab69e928ba16d7e640e4c66ab0e9ba034fe5c))

### BREAKING CHANGES

* a state view spec declares its row key as module Id. A
hand-written module Key in a spec under StateView/ or StateViewStream/
fails the build with "A state view's row key is `module Id`, not
`module Key`".
* Plugin.queryableDef, Plugin.writableDef, their schemas,
isPublicQueryable and encodeQueryableDef no longer exist; a reader names
readSideDef, writeSideDef, isPublicReadSide and encodeReadSideDef. There
are no aliases, so the compiler lists every reader.



# 3.0.0-alpha.170 (2026-10-21)

* feat!: the write-side logic module is called the decision, and a codemod moves an app over ([cb573ff](https://github.com/ReventlessDev/reventless-core/commit/cb573ff5b928c7d7f3e75988dfaa65066f8c95eb))

### BREAKING CHANGES

* <Spec>_Behavior.res, @@reventless.behavior,
Reventless.Behavior.T, StateChangeSlice.Behavior, Behavior_GWT and
thenRefused no longer exist. Run `npx reventless-rename-to-decision` at an
app's root, then rebuild; comments are not rewritten. The PPX must be the
matching release.



# 3.0.0-alpha.169 (2026-10-19)

### Features

* **gwt:** record behaviour scenarios as they run, for suites whose source names none ([256b253](https://github.com/ReventlessDev/reventless-core/commit/256b253153ec043105c38ac742a1a3efbde48c87))
* **spec,aws,local:** tell the host shell which environment it runs in, and write local host UI files into a chosen assetsDir ([4f896d1](https://github.com/ReventlessDev/reventless-core/commit/4f896d13ae9ec0d211c33dbd9271e7197cfebc41))


# 3.0.0-alpha.168 (2026-10-17)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.167 (2026-10-16)

* feat!(inbound): a translation slice can declare a signed webhook URL ([0ad6994](https://github.com/ReventlessDev/reventless-core/commit/0ad69949fcc91c2756c60ca8cb120dd468841d8b))

### BREAKING CHANGES

* InboundTranslationSlice.Spec requires `endpoint`. Specs under
@@reventless.spec get it from the PPX (republish reventless-ppx with this
release); hand-written specs add `let endpoint = None`.



# 3.0.0-alpha.166 (2026-10-16)

* fix(auth)!: only operators read the framework's own stores ([a2fd202](https://github.com/ReventlessDev/reventless-core/commit/a2fd2022b6876dae855b185df7f8263353fc971d))

### BREAKING CHANGES

* a caller outside the elevated groups is refused the
framework's to-do, schedule and audit stores. On AWS, a roles-gated
view's …ByIds, …Refs, …Items and …By<Index> fields refuse callers
outside its roles.



# 3.0.0-alpha.165 (2026-10-16)

* feat!(automation): schedules set by events ([53bc436](https://github.com/ReventlessDev/reventless-core/commit/53bc4363dffce81ef36475728bf0dae704716021))
* feat!(automation): declared schedules tick an automation ([420acd2](https://github.com/ReventlessDev/reventless-core/commit/420acd2233aadf700141a31d9d3e0fdc8074bef7))

### BREAKING CHANGES

* a hand-written AutomationSlice.Mapping.Make the PPX does
not see must define `let reschedule = _ => []`.
* a hand-written AutomationSlice spec the PPX does not see must
declare `let schedule = None`.



# 3.0.0-alpha.164 (2026-10-15)

### Bug Fixes

* **spec:** generate-plugin writes Plugin.res as the formatter prints it ([3fcfd2b](https://github.com/ReventlessDev/reventless-core/commit/3fcfd2b38632bb9550413f88f410766934b6f609))
* feat!: an automation's process takes ~now, and collect the event's recorded time ([8c8f3f5](https://github.com/ReventlessDev/reventless-core/commit/8c8f3f570474b1658b605b726077debc7d6a1dc7))
* feat!: schedules take a Schedule.time, run on EventBridge Scheduler on AWS ([2d74557](https://github.com/ReventlessDev/reventless-core/commit/2d74557a6304917ded8f2b9f4107af9298c91ac0))

### BREAKING CHANGES

* a process the PPX does not see — in an Automation module
written by hand, or a SliceSpec given to the deprecated Automation_GWT.Make
or Flow_GWT.AutomationStep — must take ~now.
* Schedule.rate is replaced by Schedule.time, and a
schedule's `rate` field is now `time`. A once-only time already past
never fires, locally as on AWS.



# 3.0.0-alpha.163 (2026-10-12)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.162 (2026-10-10)

* feat!: a command's rule is looked up by its name, without a cast ([5f02c40](https://github.com/ReventlessDev/reventless-core/commit/5f02c4081d077bf4a6951d8c9b2b16553a8ca87b))

### BREAKING CHANGES

* a spec that writes `commandAuthorization` by hand writes
`authorizationOf = (name: string) => …` instead; the PPX refuses the old name.



# 3.0.0-alpha.161 (2026-10-10)

### Bug Fixes

* an inbound translation is gated alike on every door, and encodes its commands by schema ([6ec3ce6](https://github.com/ReventlessDev/reventless-core/commit/6ec3ce672e53e2c162c64a90d103be691391be5e))
### Features

* **gwt:** automation and translation tests take the slice as written, and the sidecars read them ([93a0919](https://github.com/ReventlessDev/reventless-core/commit/93a0919a0d66730cf9bf89144ad8fba3cb025332))


# 3.0.0-alpha.160 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.159 (2026-10-08)

### Bug Fixes

* **spec:** check-lifecycle leaves an app's lifecycle-model.json alone when a plugin could not be read ([70202bc](https://github.com/ReventlessDev/reventless-core/commit/70202bc78491e797638919e649238690e8466e27))


# 3.0.0-alpha.158 (2026-10-06)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.157 (2026-10-01)

### Bug Fixes

* check a plugin's roles against the user pool's groups ([ddb3c42](https://github.com/ReventlessDev/reventless-core/commit/ddb3c422b7226a19800e781abd5f03af18867007))


# 3.0.0-alpha.156 (2026-10-01)

* feat!: roles a plugin declares, groups a platform provides ([43daace](https://github.com/ReventlessDev/reventless-core/commit/43daace6ca588afe22562d079af1e6f1da81942e))

### BREAKING CHANGES

* AllowGroups and AdminGroup are removed — write AllowRoles over
the plugin's Roles.t, and use Role.admin / Platform.adminGroup(). Spec module
types declare `type role`, and their rules are Authorization.rule<role>; a spec
that writes its own rule declares `type role` (Reventless.Role.name for a rule
over Authorization.permission). Role.name is a private string: make one from a
string with Role.make.



# 3.0.0-alpha.155 (2026-10-01)

### Features

* **spec, aws, core, local:** an app declares its environments, and every deployment records its commit ([c7cc925](https://github.com/ReventlessDev/reventless-core/commit/c7cc92573e97742b681a9000cea0bdfd6e9a33fc))
* **spec, core, gwt, ppx:** a command acts only on what its caller owns ([2636f0e](https://github.com/ReventlessDev/reventless-core/commit/2636f0ee44797ee2c0b0c40a7107cf306113173f))


# 3.0.0-alpha.154 (2026-09-29)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.153 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.152 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.151 (2026-09-28)

### Features

* **core,spec:** an identity the plugin declares is information, not a dangling reference ([30d7917](https://github.com/ReventlessDev/reventless-core/commit/30d7917669ff062439f9c65e5274ab63a2e20de0))
* **ppx,spec:** a view with no lifecycle field places a creating command by its scenarios ([acfc7fe](https://github.com/ReventlessDev/reventless-core/commit/acfc7feeb4d23d40cddaade7ae177fcd627b3d48))
* **spec:** check-lifecycle says why it cannot build, and what works instead ([73bd527](https://github.com/ReventlessDev/reventless-core/commit/73bd527230b3cadc97c73e3325747e5c5ada4567))


# 3.0.0-alpha.150 (2026-09-27)

### Features

* **core,spec:** an identity the plugin declares is information, not a dangling reference ([30d7917](https://github.com/ReventlessDev/reventless-core/commit/30d7917669ff062439f9c65e5274ab63a2e20de0))
* **ppx,spec:** a view with no lifecycle field places a creating command by its scenarios ([acfc7fe](https://github.com/ReventlessDev/reventless-core/commit/acfc7feeb4d23d40cddaade7ae177fcd627b3d48))
* **spec:** check-lifecycle says why it cannot build, and what works instead ([73bd527](https://github.com/ReventlessDev/reventless-core/commit/73bd527230b3cadc97c73e3325747e5c5ada4567))


# 3.0.0-alpha.149 (2026-09-25)

### Bug Fixes

* **spec:** the lifecycle harvest reads an app that installs at its root ([977b368](https://github.com/ReventlessDev/reventless-core/commit/977b3681c6acde78ae05b18ca72935c10e6a5154))


# 3.0.0-alpha.148 (2026-09-25)

### Bug Fixes

* **spec:** a chapter that carries both keys backs neither ([cbd823e](https://github.com/ReventlessDev/reventless-core/commit/cbd823e4f87ddd5810debd929bb536b2003d0e4c))


# 3.0.0-alpha.147 (2026-09-25)

### Bug Fixes

* **spec,core:** a partition tag its chapter backs overrides inference ([4244a4a](https://github.com/ReventlessDev/reventless-core/commit/4244a4af9e7aad4378d9b6276ddeb44878e125b2))


# 3.0.0-alpha.146 (2026-09-24)

### Features

* **dcb:** a command reference no decision reads by stays out of the query ([3ae149a](https://github.com/ReventlessDev/reventless-core/commit/3ae149ae91ebab63413be57df5827c5fd4390160))


# 3.0.0-alpha.145 (2026-09-24)

### Features

* **dcb:** a command reference no decision reads by stays out of the query ([3ae149a](https://github.com/ReventlessDev/reventless-core/commit/3ae149ae91ebab63413be57df5827c5fd4390160))


# 3.0.0-alpha.144 (2026-09-23)

* feat(node)!: every command-line tool reads its arguments through parseArgs ([2e41979](https://github.com/ReventlessDev/reventless-core/commit/2e41979b73646c46356e197e17eb4a3da0154c73))

### BREAKING CHANGES

* NodeProcess.onSignal takes the new NodeProcess.signal
variant (SIGINT | SIGTERM | SIGHUP) instead of a polymorphic variant:
write onSignal(SIGINT, …) for onSignal(#SIGINT, …). Node receives the
same string.



# 3.0.0-alpha.143 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.142 (2026-09-22)

### Features

* **spec:** every semantic type says how to write a value ([b661296](https://github.com/ReventlessDev/reventless-core/commit/b661296c1b7c94109e2187efdf48f5643c507f28))


# 3.0.0-alpha.141 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))
* **deps:** update sury to 11.0.0 ([8715b22](https://github.com/ReventlessDev/reventless-core/commit/8715b22b33856c46ba57518aad151065c123a995))


# 3.0.0-alpha.140 (2026-09-21)

* feat(spec)!: typed projection keys ([fc6a018](https://github.com/ReventlessDev/reventless-core/commit/fc6a01811ba788f3289e84a435a09f77fa627e1a))
### Features

* **core:** references derived from identities, and identity checks ([7cb1376](https://github.com/ReventlessDev/reventless-core/commit/7cb1376e56cdb4e4d5ab5954cd97fd37fd3ba258))

### BREAKING CHANGES

* a projection that keys a row by a payload `string`, or uses
the envelope id as a `string`, converts explicitly with
`Target.Id.makeFromString` / `Source.Id.toString`. `StateChangeSlice.Spec` no
longer requires `module Id`.



# 3.0.0-alpha.139 (2026-09-21)

### Features

* **spec:** one Id type per identity ([203be38](https://github.com/ReventlessDev/reventless-core/commit/203be389b9047db0a7a0294fe3c1c04ba5119965))
* **spec:** the runtime reads identities ([417c5f6](https://github.com/ReventlessDev/reventless-core/commit/417c5f613b031a08c7849a81c75de6a8bbeb841b))


# 3.0.0-alpha.138 (2026-09-20)

* fix(spec)!: let an explicit partition tag declare an identity the name cannot ([01d82c0](https://github.com/ReventlessDev/reventless-core/commit/01d82c0714a31f31d55c466eae9100cf4dcc85f0))

### BREAKING CHANGES

* a @partitionTag on a field whose name is not *Id / *Ids was
inert and now takes effect, so such a slice's partition key — and with it its
storage key, fence and read scope — changes to the annotated field. Nothing else
moves: the annotation was doing nothing before, so no slice that resolved a key
resolves a different one.



# 3.0.0-alpha.137 (2026-09-20)

### Bug Fixes

* **spec:** resolve the drift guard's paths from the module, not the cwd ([7f4d8de](https://github.com/ReventlessDev/reventless-core/commit/7f4d8de896f37ce4a855ecc6a980788f01d0e1c7))
### Features

* **spec:** enumerate the transparent-string semantics, and check the list against the sources ([995c31c](https://github.com/ReventlessDev/reventless-core/commit/995c31c5eb1a9bdb2ad88d39b2b9a8a5348be0da))


# 3.0.0-alpha.136 (2026-09-16)

### Bug Fixes

* **aws:** make the demo accounts work on a pool that signs in by email ([97b036f](https://github.com/ReventlessDev/reventless-core/commit/97b036f86979ba55dbbf93d460fe8076c35abf1a))
* feat(spec)!: infer the DCB partition key per slice, and drop @partitionTag where inference agrees ([6c10161](https://github.com/ReventlessDev/reventless-core/commit/6c101611d438beea4bc9175ae8ea0ea1f6f7493b))
### Features

* **spec:** let a slice's chapter break a partition-key tie ([2b9ae77](https://github.com/ReventlessDev/reventless-core/commit/2b9ae77e98eb42177d2bdd4977bc62bb7c7911aa))
* **spec:** report which command yields which event or error ([ac0bdc2](https://github.com/ReventlessDev/reventless-core/commit/ac0bdc23f76a5b71b5bf5c99415ff0937690a279))

### BREAKING CHANGES

* DcbTag.derivePartitionTag is removed; a boundary whose
partition cannot be inferred no longer deploys.



# 3.0.0-alpha.135 (2026-09-11)

### Bug Fixes

* **spec:** a command that declines to act is not a command that was refused ([0b3d8a4](https://github.com/ReventlessDev/reventless-core/commit/0b3d8a40092ce7ed7801a2aae5d4d7bbed03c179))
* feat(spec)!: a secret is a capability, so a test can know it in advance ([71507c6](https://github.com/ReventlessDev/reventless-core/commit/71507c6459b49178746f00c5040cb479d7fdade8))
* feat(spec)!: making a principal is a capability, so the provider is replaceable ([3e59b9b](https://github.com/ReventlessDev/reventless-core/commit/3e59b9b665cc7e4b6b6f156b63b1b6bd0c6181ca))
### Features

* **aws:** the first administrator is one command, not the console ([5f1a846](https://github.com/ReventlessDev/reventless-core/commit/5f1a84603b21a9feb691a08a148751c6c6e8eca8))
* **aws:** the rest of the cast is a file, not a comment ([aa23581](https://github.com/ReventlessDev/reventless-core/commit/aa23581f09948a47fb451ec2ecf2fc2bdd8e6ee6))
* **spec:** preparing a manifest is not an AWS errand ([bd7f8e2](https://github.com/ReventlessDev/reventless-core/commit/bd7f8e2f6132c0cacac2ab839165f21fe91eaf6c))

### BREAKING CHANGES

* Capabilities.t gains a secrets member. A platform that builds
the record literally no longer compiles until it supplies one;
Capabilities.none.secrets is the refusing value. Code that spreads
Capabilities.none is unaffected.
* Capabilities.t gains an identityProvider member. A platform
that builds the record literally no longer compiles until it supplies one;
Capabilities.none.identityProvider is the refusing value to pass while no
backend exists. Code that spreads Capabilities.none is unaffected.



# 3.0.0-alpha.134 (2026-09-09)

### Bug Fixes

* **spec:** let the formatter settle the lifecycle model's layout ([09e1742](https://github.com/ReventlessDev/reventless-core/commit/09e17429c24d3b84ee6d324b0641d62db4f0d9f9))


# 3.0.0-alpha.133 (2026-09-08)

### Features

* **spec:** a field declares the value a form opens it on ([1d541fe](https://github.com/ReventlessDev/reventless-core/commit/1d541fe497e1df2ff48b72e26a06a1b8fd3c9e06))


# 3.0.0-alpha.132 (2026-09-08)

### Features

* a slice folder is named for its kind, without the Slice ([a400555](https://github.com/ReventlessDev/reventless-core/commit/a400555121b023823983ebe846e99cda27063c1f))
* **core:** a reference names a row and shows its picture ([2b40d04](https://github.com/ReventlessDev/reventless-core/commit/2b40d0418bba2bf83463f446e94e372ea0c9898c))
* **core:** a state view records when it reached each state ([5216f71](https://github.com/ReventlessDev/reventless-core/commit/5216f71b8dcafcb2f0c991923ebcf2438b27e347))
* **spec:** an instant is a type, and a calendar day is a different one ([a60bebc](https://github.com/ReventlessDev/reventless-core/commit/a60bebc20fe5f3413f9252be36f94ba2a9fb620d))


# 3.0.0-alpha.131 (2026-09-07)

### Features

* **spec:** the lifecycle check reports as fields, and runs against any app ([c4cf78b](https://github.com/ReventlessDev/reventless-core/commit/c4cf78bff24384d876755c8e6677c1d2865014b0))


# 3.0.0-alpha.130 (2026-09-07)

* feat(dcb)!: a record inside an array is still a reference and a key ([bcb9b13](https://github.com/ReventlessDev/reventless-core/commit/bcb9b13958323d8319d7fcf25c055800e84150f3))
### Features

* **core:** a command's lifecycle edge comes from its scenarios, not its claim ([1879d05](https://github.com/ReventlessDev/reventless-core/commit/1879d0570a981e7fae5bcd3808f8a36e898bd0fd))

### BREAKING CHANGES

* an `int` field is now `Int` in the generated SDL and
`"integer"` in JSON Schema, where it was `Float`/`"number"`. A client
declaring `$retryCount: Float!` against one of these fields must move to
`Int!`.



# 3.0.0-alpha.129 (2026-09-04)

### Bug Fixes

* **logging:** let a runtime declare whether a person reads its logs ([df7a6cb](https://github.com/ReventlessDev/reventless-core/commit/df7a6cbdff62b856ea6b9d1f169b913563ba13a1))
* feat(spec)!: one optional encoding on the wire, with no annotation ([320f91d](https://github.com/ReventlessDev/reventless-core/commit/320f91daa8bd90812a6e82069e7a1cb473041930))

### BREAKING CHANGES

* the two encodings cannot read each other. Stored
pluginDefinition / pluginStructure payloads and already-deployed plugins must
go — wipe the platform scope (SEED_RESET_SCOPE=platform), quiesce, and
redeploy the fleet from one commit. Domain plugin data is untouched.

Two guards had to learn the new shape, both of which defined "optional" as
has.null and so mistook an omitted key for something to invent:

- Message.fillMissingDefaults reached `return undefined` only below two arms
  that fire first — an enum's first const, and an object member filled with
  zeros. Absent option<record> therefore healed to a zero-filled record, not
  None: on the real schema, dcbEventLog became Some({name: "", eventTopicArn:
  ""}), which manageSubscriptions would have read as a peer to subscribe to.
  One line, mirroring the has.null guard, above both arms.
- PluginDefinitionScalars' walker reported 16 optional fields as newly-added
  bare required scalars. With both encodings understood, the golden list is
  unchanged.

The frozen lifecycle corpus holds five real payloads in the old encoding.
Null-valued keys were stripped mechanically — the rewrite round-trips each
file unchanged before editing, and a key-by-key diff shows null removals and
nothing else. The README records it beside the account-id redaction and says
why it is not a regeneration: no fixture was rebuilt from ReScript types, so
every generation in its table is still pinned.

check:graphql is unchanged, as expected: SchemaType.fromSury collapses Null
and Undefined to the same Nullable, so the emitted schema never distinguished
them.



# 3.0.0-alpha.128 (2026-09-04)

### Features

* **notifications:** the wording is a table of values, not a switch ([bfcc939](https://github.com/ReventlessDev/reventless-core/commit/bfcc93940b81060d201fd231447fb14dcf48d80e))
* **plugin:** a slice publishes which topics it subscribes to ([c689695](https://github.com/ReventlessDev/reventless-core/commit/c6896957ecb636204678222ac5a26b30870439cb))
* **spec,traits:** an image carries the text that goes with it, and a set's first member is its primary ([e4e5845](https://github.com/ReventlessDev/reventless-core/commit/e4e58458aee7b3db5564727d358a3a9767362ca4))
* **spec:** a field can say it selects one of the values its row already holds ([2ae50c3](https://github.com/ReventlessDev/reventless-core/commit/2ae50c34deee48508a9f1f39e3eef6a5d2f5df00))
* **spec:** a field can say its value must not be rendered into a message ([3183f53](https://github.com/ReventlessDev/reventless-core/commit/3183f53a0ae667f794bbd1a3d77acf362dfa8e57))
* **spec:** a message template renders a payload through its own schema ([39e3f61](https://github.com/ReventlessDev/reventless-core/commit/39e3f6126bd831a316323b4663bc37c50cdfc704))


# 3.0.0-alpha.127 (2026-09-02)

* feat(aws)!: the messaging sender is configuration, and a stack can choose to only log ([23b8b4b](https://github.com/ReventlessDev/reventless-core/commit/23b8b4bfe9c70555de4d74266ca686cb427485ca))
### Features

* **dcb:** a boundary that cannot derive its scope says so ([db79969](https://github.com/ReventlessDev/reventless-core/commit/db79969df36bd90607425f6a22b4624227cfc4a0))

### BREAKING CHANGES

* `Capability_Messaging_Ses.make` is replaced by
`Capability_Messaging.make(~name)`, which reads the transport and the address
from config; the SES module keeps only `emailSender`. A deployment that named its
sender in code must move it to `platform:messagingEmailSender` or the deploy is
refused.



# 3.0.0-alpha.126 (2026-09-01)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.125 (2026-09-01)

### Bug Fixes

* **automation:** a mapping is handed the envelope's id ([9ee482c](https://github.com/ReventlessDev/reventless-core/commit/9ee482c5ad0aae09efd1259eeb7f39b781867b91))
* **capabilities:** a plugin's geocoding need was declared nowhere and failed silently ([67917dd](https://github.com/ReventlessDev/reventless-core/commit/67917dd504b43fa78b7c6a51644c9eae656b7f6b))
* feat(example)!: model product and category images as attachment sets ([6ae18d8](https://github.com/ReventlessDev/reventless-core/commit/6ae18d896215b448177ba0516e74bfda5f88d2db))
### Features

* **capabilities:** a plugin can send a message without naming a provider ([b001a1e](https://github.com/ReventlessDev/reventless-core/commit/b001a1e9361a0f4d0affe228cb4c08c38a5a995e))
* **plugin:** the admin lifecycle commands name their argument ([ea552ec](https://github.com/ReventlessDev/reventless-core/commit/ea552ec64e5db0b3dc465c0d9a80cac89627f727))
* **spec:** a command declares its lifecycle edge as a value ([40eee9f](https://github.com/ReventlessDev/reventless-core/commit/40eee9f7723dc05e418be680528f01967d074da4))
* **spec:** a graft leaves a trace the deployed plugin can read ([c08ff6c](https://github.com/ReventlessDev/reventless-core/commit/c08ff6c0f6177d58603e7ae1e5cec392d9bac16a))
* **spec:** graft-trait, a CLI that runs a trait's emitter ([1b87399](https://github.com/ReventlessDev/reventless-core/commit/1b87399987033765d6a1ee8ea22ab7f02056e9c0))
* **traits:** a conformance run leaves something a machine can read ([cd9cb81](https://github.com/ReventlessDev/reventless-core/commit/cd9cb81aa643f8e30ccf072df458fdc136897746))
* **traits:** a listing reads a trait instead of being told about it ([8a23219](https://github.com/ReventlessDev/reventless-core/commit/8a23219c5a69011ef9310ebf8bfcbf9315a577ba))

### BREAKING CHANGES

* ProductAdded/CategoryAdded lose their image field and
ChangeProductImage/ChangeCategoryImage are replaced; the alpha event log is
wiped on the next deploy.



# 3.0.0-alpha.124 (2026-08-27)

* feat(spec)!: reflect the command direction across a port, both halves ([f2fe258](https://github.com/ReventlessDev/reventless-core/commit/f2fe258d195b74f4a61488edee305665341020ea))
* feat(spec)!: read the port's translation table off the mapping's arms ([956348a](https://github.com/ReventlessDev/reventless-core/commit/956348a9fcb256cfff9db51809bdc27d73360e6c))
* feat(spec)!: keep the amount in minor units, and add times and allocate ([6ff6308](https://github.com/ReventlessDev/reventless-core/commit/6ff630875f9b126b2f87b980a4dbb56582f8aebe))
* feat(spec)!: hold a money amount in the currency's own units ([94d3bba](https://github.com/ReventlessDev/reventless-core/commit/94d3bbaf0c47a639c20de6847c4615070ad51b38))

### BREAKING CHANGES

* `ExtensionPointMapping.Mapping` gains `acceptedCommands` and
`ExtensionMapping.Mapping` gains `issuedCommands`; both are derived, so a
mapping the ppx can read needs no source change, and one it cannot names itself
at compile time. Definitions persisted before the two new def fields must be
re-emitted before a consumer can read them as present — and until then they
decode as None, which means unknown, not "issues nothing".
* `ExtensionPointMapping.Mapping` requires `publishedEvents` and
`ExtensionMapping.Mapping` requires `handledEvents`; the ppx injects both for
mappings it can read, so app code must build against the matching ppx. Plugin
definitions persisted before the new fields must be re-emitted before a consumer
reads them as present.
* reverts the wire shape to whole minor units, so a log written
against the intervening commit reads a hundredfold low. Nothing released carried
the decimal form.
* stored amounts do not migrate. A log written before this holds
minor units and now decodes a hundredfold high, cleanly and without complaint —
a log that has to survive needs an upcaster written before this is deployed, and
a demo log needs discarding and reseeding. A stored currency outside the ten no
longer decodes; admit it in the generator or migrate the data.



# 3.0.0-alpha.123 (2026-08-23)

### Features

* **querydb:** serve owner-scoped lists from an index instead of a filtered Scan ([ad26c28](https://github.com/ReventlessDev/reventless-core/commit/ad26c284b4b0650fa3f3b6109ed33bbfe8608f6d))


# 3.0.0-alpha.122 (2026-08-22)

* feat(core)!: a slice that has given up says so ([f5559ab](https://github.com/ReventlessDev/reventless-core/commit/f5559abede3a9cf2c9a48aadc69a666c46cc75bf))

### BREAKING CHANGES

* `onExhausted` is required on the Translation and Automation
module types. ReScript has no optional module-type fields, so the alternative
was a PPX-injected default — and defaulting this one to silence is the bug.
A slice now states what abandonment means for its domain, `None` included.
GeocodeCustomerAddress answers with MarkAddressUnresolvable; the others say
nothing, on purpose.



# 3.0.0-alpha.121 (2026-08-21)

### Bug Fixes

* **deps:** update sury to 11.0.0-rc.2 to fix unreachable union constructors ([fa5744f](https://github.com/ReventlessDev/reventless-core/commit/fa5744fed8de975e2f14725c856c6e5ce7d04a74))


# 3.0.0-alpha.120 (2026-08-20)

### Features

* **spec:** type a geocoder's answer as one Geolocation value ([157be7a](https://github.com/ReventlessDev/reventless-core/commit/157be7aca4806ae19dba1f58979af13b88dc1821))


# 3.0.0-alpha.119 (2026-08-20)

### Features

* **api:** emit a tagged-union state field as a GraphQL union ([3a380c0](https://github.com/ReventlessDev/reventless-core/commit/3a380c0ab055b87048d90a852ec1664f6aab6b00))


# 3.0.0-alpha.118 (2026-08-18)

### Bug Fixes

* **core:** report the real reason a decode failed ([233c835](https://github.com/ReventlessDev/reventless-core/commit/233c835be47cb83fbd247ab0d8a7073cad622fee)), closes [DZakh/sury#392](https://github.com/DZakh/sury/issues/392)
* feat(sury)!: migrate to sury 11.0.0-rc.1 ([2cf8969](https://github.com/ReventlessDev/reventless-core/commit/2cf8969a222ce1b775563668a4126cb20611966c))
### Features

* **spec,ppx:** uploadable types that derive their store from the field name ([722b404](https://github.com/ReventlessDev/reventless-core/commit/722b4044a2e8dfb6a34231d6bfb529526de38b20))
* **spec:** ImageRef and FileRef, for media the platform does not own ([a63425c](https://github.com/ReventlessDev/reventless-core/commit/a63425cba5fd381da6deaabccc94501739e3ad59))

### BREAKING CHANGES

* sury is a direct dependency of the published packages and
its schema and serialization surface changed; consumers must migrate to
sury 11.



# 3.0.0-alpha.117 (2026-08-18)

### Bug Fixes

* **api:** declare the reference door in the SDL every backend is built from ([5c1857e](https://github.com/ReventlessDev/reventless-core/commit/5c1857ea90ff40305a1c44a9e57043528e6a93aa))
### Features

* **core:** let a reference name a retired row, and let an elevated caller open one ([9e2623a](https://github.com/ReventlessDev/reventless-core/commit/9e2623a4b22487561607fcc0ca19d51726069ee4))


# 3.0.0-alpha.116 (2026-08-16)

### Features

* **ppx:** declare a command's lifecycle edge once, as [@transition](https://github.com/transition) ([dd35130](https://github.com/ReventlessDev/reventless-core/commit/dd3513014f14b71879ee21263c6755d3c3d95096))


# 3.0.0-alpha.115 (2026-08-16)

### Features

* **core:** let [@retired](https://github.com/retired) name a lifecycle state, not only a boolean ([6bb346b](https://github.com/ReventlessDev/reventless-core/commit/6bb346b4f6a5f33826fc24537953482a76067177))
* **core:** mark the state that retires a row, and allow more than one ([cb1461f](https://github.com/ReventlessDev/reventless-core/commit/cb1461f024d3ca3b53fd9c8b010a054e3fcc4555))
* **core:** publish queryableDef.retiredField from the [@retired](https://github.com/retired) annotation ([b44436a](https://github.com/ReventlessDev/reventless-core/commit/b44436a997b6c4ff0531f0b07d793cc858eef94a))
* **spec:** [@retired](https://github.com/retired) state-field annotation and its schema emission ([2d8234b](https://github.com/ReventlessDev/reventless-core/commit/2d8234b6b3dd8f479031a67eb5b4b47b5c0c2ff9))
* **spec:** classify a caller against a view's retirement flag ([5031ce5](https://github.com/ReventlessDev/reventless-core/commit/5031ce573ce56d2407888c7777274e5580c4fb51))


# 3.0.0-alpha.114 (2026-08-15)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.113 (2026-08-14)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.112 (2026-08-13)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.111 (2026-08-12)

### Features

* **scripts:** publish the platform SDL instead of copying it by hand ([3f28ceb](https://github.com/ReventlessDev/reventless-core/commit/3f28cebe7f9f947894105592d7ff7e5c07043d8f))


# 3.0.0-alpha.110 (2026-08-12)

### Features

* **ppx:** let a field say [@owner](https://github.com/owner) instead of spelling out its schema ([3bb0a4b](https://github.com/ReventlessDev/reventless-core/commit/3bb0a4bf3e5823fa929815fbe6f47203ba7958d7))


# 3.0.0-alpha.109 (2026-08-12)

### Features

* **plugin:** publish the access a component's authorization rule implies ([e0d0f09](https://github.com/ReventlessDev/reventless-core/commit/e0d0f096b72fe44b185ed28dc1c133364fa841b8))
* **plugin:** publish which field ties a component to its owner ([ca71289](https://github.com/ReventlessDev/reventless-core/commit/ca7128931ce525af0d7d3a4487b2b5c54b19bec0))
* **spec:** let a record name the field that identifies its owner ([b69ee91](https://github.com/ReventlessDev/reventless-core/commit/b69ee9123e6beb38fcdd716519103ab9328213c6))
* **spec:** let the environment name the groups exempt from owner scoping ([2de5c51](https://github.com/ReventlessDev/reventless-core/commit/2de5c5118347a46998f9ab603308fca09addf00b))


# 3.0.0-alpha.108 (2026-08-11)

### Features

* **api:** infer a queryable's key field and publish its provenance ([c835a42](https://github.com/ReventlessDev/reventless-core/commit/c835a42a0da07cdc4a3f010212e1f340a4a0ca27))
* **plugin:** publish singleQueryField on queryableDef ([a724ab5](https://github.com/ReventlessDev/reventless-core/commit/a724ab573614792c0615d68b6486b94da14f9f82))


# 3.0.0-alpha.107 (2026-08-10)

### Bug Fixes

* **core:** collect [@ref](https://github.com/ref) declared on an array field ([6f9e2fe](https://github.com/ReventlessDev/reventless-core/commit/6f9e2fef2568ad57a8bf2efbaa9cd4830a947f26))


# 3.0.0-alpha.106 (2026-08-09)

### Features

* **ppx,spec,core:** [@live](https://github.com/live) on state declarations → top-level x-reventless-live schema key ([0f38f38](https://github.com/ReventlessDev/reventless-core/commit/0f38f38dc83c38da2fde6615b89a98cd7fda6fed))


# 3.0.0-alpha.105 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.104 (2026-08-09)

### Bug Fixes

* **spec:** see payload-less variants inside a mixed union, and say what differs ([e82e742](https://github.com/ReventlessDev/reventless-core/commit/e82e742201941f978bfde809eeb2581fdda453c5))


# 3.0.0-alpha.103 (2026-08-09)

### Bug Fixes

* **aws:** heal a persisted structure that predates a required list field ([dc4c42c](https://github.com/ReventlessDev/reventless-core/commit/dc4c42cab5a7db538d90edbce6d13b949830aad6))


# 3.0.0-alpha.102 (2026-08-08)

### Features

* **core,spec:** surface a write-side component's declared error types ([c9c2505](https://github.com/ReventlessDev/reventless-core/commit/c9c25057c70595fe27d73447c9aef9b451f86168))


# 3.0.0-alpha.101 (2026-08-05)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.100 (2026-08-04)

### Features

* **outbound:** hand translate its geocoder instead of making it fetch one ([fb18312](https://github.com/ReventlessDev/reventless-core/commit/fb1831216b37c9562868c46e1a09054e69418c67))


# 3.0.0-alpha.99 (2026-08-03)

### Bug Fixes

* **geocoding:** calibrate the confidence rule against a real index ([cd72b27](https://github.com/ReventlessDev/reventless-core/commit/cd72b2741460c871db2915a8603f7837b8191187))


# 3.0.0-alpha.98 (2026-08-03)

### Features

* **aws:** let a deployment hand its plugins a geocoder ([143bf41](https://github.com/ReventlessDev/reventless-core/commit/143bf4137765362ce07dd42db0f4a57057da9f13))
* **outbound:** let an outbound slice read an aggregate, and geocode addresses with it ([867e63e](https://github.com/ReventlessDev/reventless-core/commit/867e63e774ebc8b78b2b19c78645c8a12a8d06f6))


# 3.0.0-alpha.97 (2026-08-02)

### Features

* **ppx:** add [@offload](https://github.com/offload) field shorthand with per-field threshold ([3d5e3b5](https://github.com/ReventlessDev/reventless-core/commit/3d5e3b5da5010547ce0eaf7d94d660daec67feed))


# 3.0.0-alpha.96 (2026-08-02)

### Bug Fixes

* **spec:** add Offload.toJson to serialize a payload as untagged wire JSON ([6a4c60f](https://github.com/ReventlessDev/reventless-core/commit/6a4c60f606dd6657082981acf75a90070099bf29))


# 3.0.0-alpha.95 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.94 (2026-08-02)

### Features

* **spec:** add [@offload](https://github.com/offload) inline-or-reference field primitive ([a54c39c](https://github.com/ReventlessDev/reventless-core/commit/a54c39ceb45b2c0b63caffd8ad039e732a5eb95d))
* **spec:** add Offload prepare/resolve/cachedFetch client helpers ([2855990](https://github.com/ReventlessDev/reventless-core/commit/2855990ba5cc56bd691460d3614ac666382c7fac))
* **spec:** make plugin structure/apiSchemaFragment offloadable payloads ([a0391bf](https://github.com/ReventlessDev/reventless-core/commit/a0391bf26f91035460cbf90f52d105a1003414c3))


# 3.0.0-alpha.93 (2026-08-02)

### Features

* **aws,core,spec,seed-aws:** expire uploads nobody committed a reference to ([f63e84c](https://github.com/ReventlessDev/reventless-core/commit/f63e84c1a11cc350b799a6f69a2e7427cf1ea6e9))


# 3.0.0-alpha.92 (2026-08-01)

* feat(aws,core,spec)!: qualify store prefixes by plugin and refuse name collisions ([da39405](https://github.com/ReventlessDev/reventless-core/commit/da394059d9f8f981bf7adc79e2c1ce2b429e0267))
### Features

* **spec:** a coordinate is one declared point, not two fields and a name guess ([bfe2f90](https://github.com/ReventlessDev/reventless-core/commit/bfe2f90241492422d6c242e3f50e31b81ed2a010))

### BREAKING CHANGES

* objects minted under the old bare prefix are orphaned and their
refs unresolvable. The migration is `seed:reset` for the owning plugin, then
re-seed. Legacy-prefix grandfathering was considered and deliberately dropped —
it would have added a permanent prefix SET across the deploy argument, both store
configs, the presign IAM fan-out, the release scope check and the stack output,
to spare a disposable stack one wipe.



# 3.0.0-alpha.91 (2026-08-01)

### Bug Fixes

* **spec,core:** heal a missing scalar on read ([de9a98e](https://github.com/ReventlessDev/reventless-core/commit/de9a98ec5fe11ec19bef80626e99244d9c30a6b1))
* **spec,core:** make the storageRef annotation optional, as its readers already are ([c8477c5](https://github.com/ReventlessDev/reventless-core/commit/c8477c5c34384b864c06716dc5896310629dc349))


# 3.0.0-alpha.90 (2026-08-01)

### Features

* **spec:** add DateRange semantic type ([d85b6cc](https://github.com/ReventlessDev/reventless-core/commit/d85b6cc18241644905241df2abd99949dd758059))


# 3.0.0-alpha.89 (2026-07-31)

### Features

* **spec:** add Money and a closed ISO 4217 Currency ([d4852ab](https://github.com/ReventlessDev/reventless-core/commit/d4852ab63e823e39fac793c4fa5ac31470db9655))


# 3.0.0-alpha.88 (2026-07-30)

### Bug Fixes

* **core:** a command's field markers reach the wire, and its optional fields stay optional ([f1c1112](https://github.com/ReventlessDev/reventless-core/commit/f1c1112e9baa6b06e50097a5a618f49c9301cd0a))


# 3.0.0-alpha.87 (2026-07-30)

### Bug Fixes

* **spec,core:** record the storageRef annotation instead of inferring it ([06fb5d6](https://github.com/ReventlessDev/reventless-core/commit/06fb5d671db91fb536acefd0c2db69d98671da39))
* **spec:** read a semantic marker through an optional field's wrapper ([abebaa9](https://github.com/ReventlessDev/reventless-core/commit/abebaa9e6c73986765bb3de589ba0414eb0d85da))


# 3.0.0-alpha.86 (2026-07-30)

### Features

* **spec,local:** resolve capability manifests beyond the example topology ([8bfadd5](https://github.com/ReventlessDev/reventless-core/commit/8bfadd5beef90c0c9f6f6f3fbb753c8b789469ed))
* **spec:** semantic branded scalars — Email, Url, Phone, Percent, Color, Bytes, Duration ([2e64ff9](https://github.com/ReventlessDev/reventless-core/commit/2e64ff992e913c038a71659c731c25a104e3c5a9))


# 3.0.0-alpha.85 (2026-07-30)

### Features

* **spec,core,local:** emit capabilities.json from the plugin build ([57a3276](https://github.com/ReventlessDev/reventless-core/commit/57a3276a6b02af93490a8b460e3aa158b7e0e0f8))
* **spec,core:** derive the platform capability list — inference and generation (stage 3) ([8ab4d25](https://github.com/ReventlessDev/reventless-core/commit/8ab4d2504bd717487fbc87a0f5a053024c8258f9))


# 3.0.0-alpha.84 (2026-07-29)

### Features

* **plugin:** why a read model is named by that field ([699ef8e](https://github.com/ReventlessDev/reventless-core/commit/699ef8e72f1b1d82fb04672739e5e4a8db61ae9a))


# 3.0.0-alpha.83 (2026-07-28)

### Features

* **platform:** provision object stores from the fields that declare them ([b5e2a1e](https://github.com/ReventlessDev/reventless-core/commit/b5e2a1ec88099941c113e4963f9c4b346b96b0d6))


# 3.0.0-alpha.82 (2026-07-28)

### Features

* **spec:** one semantic marker every typed semantic marks itself with ([aa18afc](https://github.com/ReventlessDev/reventless-core/commit/aa18afcf04c8edad9afe27e6fa4261d01e184da7))
* **spec:** StorageRef — the first semantic type, declared on the field's type ([44f15c3](https://github.com/ReventlessDev/reventless-core/commit/44f15c37de71261d701d18a9f1ada6f481c4a8dc))


# 3.0.0-alpha.81 (2026-07-26)

### Features

* **auto-ui:** declare command target state via [@target](https://github.com/target)State ([5fc0374](https://github.com/ReventlessDev/reventless-core/commit/5fc03741a8816c57085b86a4ad7d595e3b690193)), closes [#5](https://github.com/ReventlessDev/reventless-core/issues/5)
* **auto-ui:** declare field semantics + dashboard metrics ([@semantic](https://github.com/semantic), [@metric](https://github.com/metric)) ([d74ff77](https://github.com/ReventlessDev/reventless-core/commit/d74ff7721e18e8638a82931a370a549b304dac94)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)


# 3.0.0-alpha.80 (2026-07-22)

### Features

* **core:** annotate event-collector logs with the element's comp ([eda413a](https://github.com/ReventlessDev/reventless-core/commit/eda413ab00eb8bb02b30e029af2d6221e3e9ba75)), closes [#1](https://github.com/ReventlessDev/reventless-core/issues/1)


# 3.0.0-alpha.79 (2026-07-17)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.78 (2026-07-16)

### Features

* **aws:** consume per-component runtime hints; fold into shared command Lambdas ([7ba2485](https://github.com/ReventlessDev/reventless-core/commit/7ba248579f2472f2fc847b26033927199353f3e6))
* **core:** thread per-component runtime hints from plugin.json (spec/infra/core/local) ([a94f419](https://github.com/ReventlessDev/reventless-core/commit/a94f4199c4ac7eeeb24dd0a71d58fb73c1e514e6))


# 3.0.0-alpha.77 (2026-07-15)

### Performance Improvements

* **spec:** reverse-convert DcbTag extraction instead of stringify round-trip ([4311c7b](https://github.com/ReventlessDev/reventless-core/commit/4311c7b863f99e582911ced529d77dca7cc36381))


# 3.0.0-alpha.76 (2026-07-12)

### Features

* **admin:** make the API fragment registry per-target (Domain | Platform) ([30491a9](https://github.com/ReventlessDev/reventless-core/commit/30491a9e14b4236c98cc756efb6de68ede1e77d7))
* **admin:** retire the Plugin-aggregate UI-fragment path in favour of the registry slices ([1dbc708](https://github.com/ReventlessDev/reventless-core/commit/1dbc708e7439b34ff970cc3d963d7835a8c6fd48))


# 3.0.0-alpha.75 (2026-07-11)

### Features

* **infra:** add DeployBootstrap seam for generated deploy programs ([f0dc868](https://github.com/ReventlessDev/reventless-core/commit/f0dc8686396d21e7b39667eb0825b2e57fe4dabf))


# 3.0.0-alpha.74 (2026-07-11)

### Bug Fixes

* **build:** mark tests as dev-only sources so dependents don't compile them ([28b3b1c](https://github.com/ReventlessDev/reventless-core/commit/28b3b1ccfeaafc1d7050a86ce2362f32e4299187))


# 3.0.0-alpha.73 (2026-07-11)

### Bug Fixes

* **plugin-lifecycle:** heal message decode of definitions persisted before a schema field existed ([6bb3e72](https://github.com/ReventlessDev/reventless-core/commit/6bb3e7259ad606a0f77fb670bcfc680256592003))


# 3.0.0-alpha.72 (2026-07-10)

### Features

* **plugin-structure:** capture per-component chapter grouping for the deployed graph ([f9c88a9](https://github.com/ReventlessDev/reventless-core/commit/f9c88a9a48d8c032ffe23f9e5277caf12c29e85c))


# 3.0.0-alpha.71 (2026-07-10)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.70 (2026-07-10)

### Features

* **reventless-ppx:** add [@group](https://github.com/group)By state-field annotation → x-reventless-group-by ([9e7a7b2](https://github.com/ReventlessDev/reventless-core/commit/9e7a7b29e54fb4eda1c6a145c0e7b6dcf26940ee))


# 3.0.0-alpha.69 (2026-07-08)

### Features

* **reventless-core:** classify plugins by kind in the lifecycle read model ([64e3f22](https://github.com/ReventlessDev/reventless-core/commit/64e3f22b8114a771886b7c8ec023e95971413c0b))


# 3.0.0-alpha.68 (2026-07-07)

### Bug Fixes

* **reventless-aws:** thread inferred DCB scope into the deployed command handler ([4d8327f](https://github.com/ReventlessDev/reventless-core/commit/4d8327fad8659a1cde8c36098c72392737437af1))


# 3.0.0-alpha.67 (2026-07-06)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.66 (2026-07-05)

### Bug Fixes

* **spec:** republish DcbTag to ship [@schema-generated](https://github.com/schema-generated) derivedPartitionTagSchema ([c110c26](https://github.com/ReventlessDev/reventless-core/commit/c110c26ba54617a8455e205ed77aeba5212f6170))


# 3.0.0-alpha.65 (2026-07-05)

### Features

* @[@reventless](https://github.com/reventless).systemCallable slice opt-in for deploy-time system callers ([c5ed537](https://github.com/ReventlessDev/reventless-core/commit/c5ed537309f8e4b7d4a4d4af1ed1ec83d060aea3))
* **reventless-aws:** Postgres change-feed relay auto-wiring (B2.3d) ([62b430f](https://github.com/ReventlessDev/reventless-core/commit/62b430f1e6d8ec1f172de0cca324f7f26aaf5fcb))


# 3.0.0-alpha.64 (2026-07-03)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.63 (2026-07-02)

### Bug Fixes

* **spec,interop,layer-builder:** generator/protocol/build failure modes (plan A8,A9) ([66d7a54](https://github.com/ReventlessDev/reventless-core/commit/66d7a54e3a0afdbfe3ea2975f517d1d64d52c180))


# 3.0.0-alpha.62 (2026-06-29)

### Features

* external-system boxes for translation slices (Event Graph data) ([3f8ad39](https://github.com/ReventlessDev/reventless-core/commit/3f8ad39b78a3cb1182d59a0e1fb203b7dcb7379b))


# 3.0.0-alpha.61 (2026-06-27)

### Bug Fixes

* **dcb:** harden scope inference against real catalog (partitionHint + rule 3) ([acea3f8](https://github.com/ReventlessDev/reventless-core/commit/acea3f8bb0e96a0993d81fd1aa521e9456982a13))
* **dcb:** only infer cross-partition for SCALAR foreign references ([57416bf](https://github.com/ReventlessDev/reventless-core/commit/57416bf150df4c801577a60bf72f69abe9c701a8))
### Features

* **dcb:** add tag-scope inference core + runtime diff logging (Phase 1) ([5e17560](https://github.com/ReventlessDev/reventless-core/commit/5e17560fefc4272deb8b501dcb8ecef11c3a7c23))
* **dcb:** thread inferred tag scope into the decision-query wiring (Phase 2) ([63445b2](https://github.com/ReventlessDev/reventless-core/commit/63445b239bc368932b043872ca16b6c35f723566))
* **dcb:** validate [@cross](https://github.com/cross)Partition annotations against inferred scope ([acbb387](https://github.com/ReventlessDev/reventless-core/commit/acbb3870d32bbd4ef7e61ed52795800b87660e93))


# 3.0.0-alpha.60 (2026-06-22)

### Bug Fixes

* **domain-graph:** route EP commands only with a real inbound protocol ([647d1fa](https://github.com/ReventlessDev/reventless-core/commit/647d1fa0194189f4d53cf5fca0f2ef4045b983f9))
* **ppx:** compose [@ref](https://github.com/ref) with the DCB tag key for plural *Ids fields ([cba2193](https://github.com/ReventlessDev/reventless-core/commit/cba2193d1c377c1bf91dee1f01da2a91a82ab488))
### Features

* **structure:** mark API-exposed commands for the event-graph badge ([8cd6faa](https://github.com/ReventlessDev/reventless-core/commit/8cd6faa0a66c6cf1b4b5eea26df6f70c540b67a4))


# 3.0.0-alpha.59 (2026-06-21)

### Features

* **dcb:** cross-partition secondary-tag reads (Phase 7) ([9e1f8b3](https://github.com/ReventlessDev/reventless-core/commit/9e1f8b3595004b92148dd053aae380078baa42a3))
* **dcb:** per-slice readConsistency override for StateChangeSlice decision reads ([65516f7](https://github.com/ReventlessDev/reventless-core/commit/65516f7fc62daaad51edef2c668cc7b362506364))


# 3.0.0-alpha.58 (2026-06-21)

### Features

* **dcb:** warn on composite reads that silently miss extra-tagged events (Issue 5) ([9e14f68](https://github.com/ReventlessDev/reventless-core/commit/9e14f68c76b0e5acf95878d89693eec26e0e1760))


# 3.0.0-alpha.57 (2026-06-20)

### Features

* **dcb:** narrow query clauses to types that can carry each tag (Issue 14) ([6bceae6](https://github.com/ReventlessDev/reventless-core/commit/6bceae675b91154b5a1abf73a6aaca56533cbbe8))


# 3.0.0-alpha.56 (2026-06-17)

* feat!: harmonize plugin make() across aggregate/DCB/hybrid; AutoUI default-on ([6f3b95e](https://github.com/ReventlessDev/reventless-core/commit/6f3b95e6aa8a136c6e837346c41a3a4dff0f9405))
### Features

* **core:** carry emitted-event field schemas in pluginStructure (Phase 6.3) ([693d452](https://github.com/ReventlessDev/reventless-core/commit/693d4529ee4c66a2a4a4b0d4d7efb104cf94bcab))

### BREAKING CHANGES

* makeAutoUIManifest signature dropped ~aggregates and
~readModels; replaced with ~pluginStructure. Hand-written Plugin.res files
that pass ~uiBundleUrl to plugin.make must drop the arg and rely on the
generator-emitted env var read.



# 3.0.0-alpha.55 (2026-06-12)

### Features

* **vscode:** jump from event-graph nodes to source + show Internal components in the dev graph ([6a6e5e4](https://github.com/ReventlessDev/reventless-core/commit/6a6e5e466c6ea5c0c7315ccc37a538e0b496c99a))


# 3.0.0-alpha.54 (2026-06-10)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([f36e17c](https://github.com/ReventlessDev/reventless-core/commit/f36e17c407714ab9740393fac96865d6a5c143c9))
### Features

* **logging:** sink-aware ANSI formatting — clean JSON in non-TTY sinks (Tier 1) ([32ae533](https://github.com/ReventlessDev/reventless-core/commit/32ae5337a45ff9cbd26754b5b1c71c5c7070507b))
* **reventless-core:** extension-point source events in pluginStructure ([9c47a0e](https://github.com/ReventlessDev/reventless-core/commit/9c47a0ea9a1643ac12fbe8dc1c43244e580de024))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.53 (2026-06-08)

### Features

* **logging:** sink-aware ANSI formatting — clean JSON in non-TTY sinks (Tier 1) ([7da6256](https://github.com/ReventlessDev/reventless-core/commit/7da62568eaa06c2bedf5d7ad6d10b1ec006a6b75))


# 3.0.0-alpha.52 (2026-06-08)

### Features

* **reventless-core:** extension-point source events in pluginStructure ([1e1d925](https://github.com/ReventlessDev/reventless-core/commit/1e1d9258b5a228b9fdfa003348a5367281573b3c))


# 3.0.0-alpha.51 (2026-06-06)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([966855f](https://github.com/ReventlessDev/reventless-core/commit/966855fd31e518d56a381bf40204735809cead15))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.50 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.49 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.48 (2026-05-25)

### Features

* **readmodel:** add ReadModelStream variant for live-updating read models ([3d816fb](https://github.com/ReventlessDev/reventless-core/commit/3d816fb50e0e66693ae4a0a626f4d5b4e496c3b1))


# 3.0.0-alpha.47 (2026-05-21)

* feat(admin)!: replace direct DynamoDB retire write with Retire/Retired event flow ([7f5f018](https://github.com/ReventlessDev/reventless-core/commit/7f5f018e714e247331d143c304c0d671c2ac7c84))

### BREAKING CHANGES

* Platform.deployPlugin no longer accepts ~version. Generated
Main.res files are regenerated; any direct caller must drop the arg.



# 3.0.0-alpha.46 (2026-05-20)

### Features

* **plugin:** wire dcbEventLog into pluginDefinition for cross-plugin DCB routing (Phase 4) ([07b78f3](https://github.com/ReventlessDev/reventless-core/commit/07b78f359f8f039992ec0ce7922085b165695537))


# 3.0.0-alpha.45 (2026-05-19)

### Features

* @[@reventless](https://github.com/reventless).async opt-in; sync command dispatch as default ([85885c8](https://github.com/ReventlessDev/reventless-core/commit/85885c80a70cfcbf4e1ac068c7115e6b6cfa8400))


# 3.0.0-alpha.44 (2026-05-18)

### Bug Fixes

* **admin:** unblock admin → plugin SNS publish chain (3 bugs) ([e3418bb](https://github.com/ReventlessDev/reventless-core/commit/e3418bbf2e08575f28e0a9cc193f373a30dbb036))
* **spec:** restore payload-less filter in extractVariantNames; route acceptedTags through extractAllVariantNames ([208f644](https://github.com/ReventlessDev/reventless-core/commit/208f644cc0e21cb7c2ad3cf7bf43b5e7a99732f7))


# 3.0.0-alpha.43 (2026-05-17)

### Bug Fixes

* **deps:** pin sury-ppx to 11.0.0-alpha.2 to prevent prerelease drift ([c9d05fe](https://github.com/ReventlessDev/reventless-core/commit/c9d05fe5118a9c0442ca3e071f2606b3a139fc81))


# 3.0.0-alpha.42 (2026-05-17)

### Bug Fixes

* **aws:** wire schedulerRoleArn through admin registers; default heartbeat to 5 min ([f9580a2](https://github.com/ReventlessDev/reventless-core/commit/f9580a2fc7f85a67747ccaab87358f303bd90ab9))


# 3.0.0-alpha.41 (2026-05-17)

### Bug Fixes

* **deps:** pin sury to 11.0.0-alpha.4 to unblock Lambda Layer deploys ([643d925](https://github.com/ReventlessDev/reventless-core/commit/643d92527fa9d092da9bef8547591e39a4c609dd))


# 3.0.0-alpha.40 (2026-05-16)

### Features

* **ppx:** add @[@reventless](https://github.com/reventless).visibility to hide components from AutoUI ([bd302cf](https://github.com/ReventlessDev/reventless-core/commit/bd302cfc5bd5d4dfe50c8e1bf8596ab67e36c74e))


# 3.0.0-alpha.39 (2026-05-16)

### Bug Fixes

* **ppx:** drop [@allowed](https://github.com/allowed)States witness; spec.status as option<string> ([cc0eed0](https://github.com/ReventlessDev/reventless-core/commit/cc0eed0e499c70009603619dd9f23a6bb2dd35df))
### Features

* **ppx:** [@status](https://github.com/status) field annotation + [@allowed](https://github.com/allowed)States command annotation ([15f0478](https://github.com/ReventlessDev/reventless-core/commit/15f0478209dbb4e5d385332cf8cf320c694ac1c1))
* **spec:** allowedStates + statusField metadata for AutoUI command filtering ([b5d138b](https://github.com/ReventlessDev/reventless-core/commit/b5d138bb706515f7c6ba5daf7f4ef481cc35d024))


# 3.0.0-alpha.38 (2026-05-14)

### Features

* **auth:** expose payload-less commands to GraphQL + per-constructor authz test ([7a55b27](https://github.com/ReventlessDev/reventless-core/commit/7a55b27ea04e84368909b24fc5ca29f415d108da))
* **auth:** scaffold provider-agnostic auth abstraction ([a273c10](https://github.com/ReventlessDev/reventless-core/commit/a273c10d4598d9d2fdcc7428dde3278818aba9b8))
* **ppx:** inline-spec walk + Spec module types require authorization ([7db9ec0](https://github.com/ReventlessDev/reventless-core/commit/7db9ec0f186578ce0088973dba22da9257be6a61))


# 3.0.0-alpha.37 (2026-05-13)

* feat(spec)!: standardise event/command envelope (StoredEvent, optional meta, position, persisted DCB meta, causation) ([7ef3176](https://github.com/ReventlessDev/reventless-core/commit/7ef3176c6330810c817f43a52b881b5a0efee30e))

### BREAKING CHANGES

* meta.ip / meta.user go from required `string` to optional
record fields (`?: string`). Code that did `meta.user == "unknown"` to
detect system messages must check for field absence. Storage tables built
before this change are not migrated (greenfield — recreate the EventLog /
DcbEventLog tables; DynamoDB range key renamed from `seq` to `position`,
SQLite dcb_event gains meta and recorded_at columns).



# 3.0.0-alpha.36 (2026-05-05)

### Features

* **dcb:** allow plural *Ids field names with shared singular tag key ([19a5167](https://github.com/ReventlessDev/reventless-core/commit/19a5167ed904c6152c137af738f869ee4d26287e))


# 3.0.0-alpha.35 (2026-05-03)

* feat(codegen)!: drop View suffix from StateView slice file names ([476dd8c](https://github.com/ReventlessDev/reventless-core/commit/476dd8c8c91f67b198faaef51aa1b29d26099844))
* feat(ppx,codegen)!: retire @reventless.projections; add spec-stem-uniqueness lint ([a6fa11f](https://github.com/ReventlessDev/reventless-core/commit/a6fa11fa26086fd356e16b01b6f15b819630534e))
* refactor(examples)!: migrate online-shop-aggregates to new naming + adopt new PPX ([9dac635](https://github.com/ReventlessDev/reventless-core/commit/9dac6353b88e6c6bba88d1ce9d4a0594be976f62))
* feat(ppx)!: add @@reventless.mappings/extension/task; collapse AutomationSlice.Make to 2 args ([c0268ac](https://github.com/ReventlessDev/reventless-core/commit/c0268ac42c1c887fe25467af61b412ab2e27a5a7))
### Features

* **logger:** prefix plugin-component logs with stable-color [PluginName] bracket ([ed61eaf](https://github.com/ReventlessDev/reventless-core/commit/ed61eaf5cf84d8b8925c148050a2c51ddb65226a))

### BREAKING CHANGES

* any downstream consumers regenerating from EventModeling
JSON via reventless-codegen will see StateView slices' spec file rename
from <Title>View.res to <Title>.res (with the matching _Projection.res
sibling). Move existing files with `git mv` if the canonical model still
titles them "*View".
* any user code applying @reventless.projections to
an inline wrapper module inside Plugin.res fails to compile with a
clear migration message. Move the per-source Mapping.Make modules
and the let mappings array into the slice-local
<Plural>_Projections.res file (in ReadModel/) and add
@@reventless.mappings at the top. Auto-generated Plugin.res then
references the projections module directly.
* external code consuming the
`@reventlessdev/online-shop-aggregates-*` packages must update module name
references (e.g., `CategoriesReadModel` → `Categories`,
`ProductsExtensionPoint` → `Products_ExtensionPoint`, `CategoryBehavior` →
`Category_Behavior`).

Verified: zero warnings, 1174/1175 tests pass — same single pre-existing
testPromise race in OrderingE2ETest as PR1/PR2.
* Platform.AutomationSlice.Make is now 2-arg (Spec, Automation).
External callers must either rerun generate-plugin or merge their _Mappings
contents into _Automation (or add the same two-line bridge).

Verified: zero warnings, 1174/1175 tests pass — the single failing test
(OrderingE2ETest "after syncing missing product, PlaceOrder succeeds") was
confirmed pre-existing on alpha (the known testPromise concurrency race).



# 3.0.0-alpha.34 (2026-04-28)

### Features

* **ppx:** add [@drill](https://github.com/drill)Target and [@collapsed](https://github.com/collapsed) rendering hints ([9de6499](https://github.com/ReventlessDev/reventless-core/commit/9de6499a458a1a29f51f67df03b607bdb46c707c))
* **ppx:** add [@hidden](https://github.com/hidden) and [@summary](https://github.com/summary) visibility annotations ([f26b05c](https://github.com/ReventlessDev/reventless-core/commit/f26b05cd561f1a879ed74135a3446f1faf29ad21))
* **ppx:** add [@scan](https://github.com/scan) and [@scan](https://github.com/scan)Sort opt-in for server-side filter/sort ([534a4bf](https://github.com/ReventlessDev/reventless-core/commit/534a4bf2116ec6f597f87dadc785767c3dc54ace))
* **ppx:** propagate state annotations to JSON Schema as x-reventless-* properties ([5ce39e4](https://github.com/ReventlessDev/reventless-core/commit/5ce39e4d22dca7d5ae3577b6210e40dd81cef4f5))


# 3.0.0-alpha.33 (2026-04-27)

### Bug Fixes

* **spec:** regenerate plugins; simplify codegen, drop Maker suffix ([8d81302](https://github.com/ReventlessDev/reventless-core/commit/8d81302a9dc3403f98298ff69b19901d625dff7e))
### Features

* **codegen:** AWS Plugin.res delegates to composition variant; forward uiBundleUrl from env ([8832ab7](https://github.com/ReventlessDev/reventless-core/commit/8832ab7a3a19cd697afe14b230f122fc18f73403))


# 3.0.0-alpha.32 (2026-04-26)

* refactor(automation)!: drop tagSet and toTags from Mapping API ([c9cd7f2](https://github.com/ReventlessDev/reventless-core/commit/c9cd7f2a1c1758990cb3d83a6876348477fe89d6))
* feat!: mixed-source AutomationSlice — Plan 04 ([fae3fbf](https://github.com/ReventlessDev/reventless-core/commit/fae3fbf93b12ecf62d0883fe7335ed73c6f52d67))
### Features

* enable mixed-source ReadModel — Aggregate + DCB projections (Plan 03) ([2a5f9de](https://github.com/ReventlessDev/reventless-core/commit/2a5f9de1df23cac39fc292dbad23cf16ad0aece4))
* **ppx:** add @[@reventless](https://github.com/reventless).projection / .automation / .translation — Phase 3a of Spec-First series ([d193ae6](https://github.com/ReventlessDev/reventless-core/commit/d193ae64cff93aae2867182641489f17ce4e88d6))
* **spec:** split slice spec module types — Phase 1 of Spec-First series ([d3b1493](https://github.com/ReventlessDev/reventless-core/commit/d3b149300d09dbac45a5e316343cd79fe2a769e6))

### BREAKING CHANGES

* Mapping/MappingImpl no longer have `type tagSet`
or `let toTags`. Mappings declared in user code with `type tagSet`
or `let toTags` need those lines removed. Migrate any toTags
validation logic to `collect` (filter) or to `@s.matches` /
`@compositePartitionTag` annotations on the command schema.
* AutomationSlice.Spec drops consumedEvent;
AutomationSlice_Builder.Make takes Mappings as 3rd arg; make signature
swaps ~dcbEventLog for ~allEventTopics + ~context; Plugin_Builder.Spec
gains platformName. Existing slices need a sibling _Mappings.res file
and updated Plugin.res (regenerate via prebuild hook).

Tests: 362/362 pass. Build clean, zero warnings.

Plan: docs/plans/done/mixed-source-automationslice.md
Guide: docs/guides/mixed-source-automationslice.md



# 3.0.0-alpha.31 (2026-04-22)

### Bug Fixes

* **core:** correct plugin structure graph and dcb event publishing ([a61a9d0](https://github.com/ReventlessDev/reventless-core/commit/a61a9d024cffdf36faafc6bec8b8c04221ca3db2))
* wire DCB cross-plugin event routing and AutoUI command linking ([8baabad](https://github.com/ReventlessDev/reventless-core/commit/8baabad8bce02ab0954a0eeefffb4cf5f448e1e7))
### Features

* add [@ref](https://github.com/ref) ppx annotation for explicit cross-entity field references ([079c732](https://github.com/ReventlessDev/reventless-core/commit/079c732e81b481e9b2836ea755e1610b13f828fc))
* add composite [@display](https://github.com/display)Name annotation with projected displayName column ([115f550](https://github.com/ReventlessDev/reventless-core/commit/115f5506231f635e261d977da0ca32bdabef817f))
* **logs:** bold event and command names in log output ([3b09f41](https://github.com/ReventlessDev/reventless-core/commit/3b09f41299bc1f851e15cfb7b8c4a8433f499c7d))
* **spec:** add Message.variantNameOfJson helper ([a9efb5f](https://github.com/ReventlessDev/reventless-core/commit/a9efb5f1d3ac6180ea8e04dc3c1c2f183d15a984))
* **spec:** wire UI fragment manifest through plugin make via ~uiBundleUrl ([e07fa3a](https://github.com/ReventlessDev/reventless-core/commit/e07fa3a05d6effdd4c6c6686ab1f7e4e4312c438))
* surface labelField and searchableFields on Platform_UIReadSideDef ([fb7bff8](https://github.com/ReventlessDev/reventless-core/commit/fb7bff8f6fca51c2ed9261adbfedec0f45777d59))


# 3.0.0-alpha.30 (2026-04-20)

### Bug Fixes

* use run-generator.mjs wrapper so shebang survives rescript builds ([7f091d8](https://github.com/ReventlessDev/reventless-core/commit/7f091d8c6144bcd70fbc9d8e69288bc45a45ccd6))
### Features

* add automationSlices, translation slices, and extensions to pluginStructure ([631e2f3](https://github.com/ReventlessDev/reventless-core/commit/631e2f3636f0a422e58712f70106c0df8effc1e9))
* Platform_EventGraph StateViewSlice aggregating cross-plugin event graph ([718f0be](https://github.com/ReventlessDev/reventless-core/commit/718f0bed258da62c4ff5f2ab188e2d43b85e91b6))
* **plugin-structure:** add mutationField to commandDef ([80f2c8d](https://github.com/ReventlessDev/reventless-core/commit/80f2c8db6a61a705f8b05cb7429187a4b69ccf37))
* **reventless-spec:** add StateViewSliceStream, EventMappings, and Task support to AWS codegen variant ([22d6b4a](https://github.com/ReventlessDev/reventless-core/commit/22d6b4aa22a57740090fa78b8c055c798e88194f))


# 3.0.0-alpha.29 (2026-04-19)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.28 (2026-04-18)

### Features

* **core:** AutoUI definition — makeAutoUIDefinition, Platform_UIDefinitions query, generator support ([513ca53](https://github.com/ReventlessDev/reventless-core/commit/513ca5399b0b6e5ae6a982fd15693de2ea208b8d))
* **core:** uiFragments manifest — Phase 1 implementation with generic types ([1e73f62](https://github.com/ReventlessDev/reventless-core/commit/1e73f623984118081d2b985c48521812e4f8417e))


# 3.0.0-alpha.27 (2026-04-15)

### Bug Fixes

* **schema:** make pluginDefinition.apiTarget JSON-safe for union variant payloads ([556457f](https://github.com/ReventlessDev/reventless-core/commit/556457fd2f09f3ae572fc18aefb3262d80582524))


# 3.0.0-alpha.26 (2026-04-15)

### Bug Fixes

* **platform:** split-API schema routing for Platform-target plugins ([6b4c58d](https://github.com/ReventlessDev/reventless-core/commit/6b4c58dfed15c40db0e70339f0148ff445eb5c6a))


# 3.0.0-alpha.25 (2026-04-15)

### Features

* zero-touch plugin assembly — generate Plugin.res from folder structure ([73ea654](https://github.com/ReventlessDev/reventless-core/commit/73ea654ab9a73f15ea7e18631e8194bfe0f4580f))


# 3.0.0-alpha.24 (2026-04-12)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# 3.0.0-alpha.23 (2026-04-07)

### Bug Fixes

* **dcb-validation:** handle union and object types in schemasAreCompatible ([8b13bb5](https://github.com/ReventlessDev/reventless-core/commit/8b13bb552cfa643f486c2761a441d1a2ae1cd7e0))


# 3.0.0-alpha.22 (2026-04-07)

### Features

* **ppx+querydb:** annotation-driven key design and sort key queries ([dee6de8](https://github.com/ReventlessDev/reventless-core/commit/dee6de84c2d2de5431d064f18ac7132bc8c23110))


# 3.0.0-alpha.21 (2026-04-07)

### Bug Fixes

* replace S.reverseConvertToJsonOrThrow with JSON.stringifyAny round-trip ([406acee](https://github.com/ReventlessDev/reventless-core/commit/406acee7bf98eb517419db23791b8ecb3668ada7))


# 3.0.0-alpha.20 (2026-04-06)

### Bug Fixes

* add package-specs to all rescript.json to prevent CJS .js output ([780f1e0](https://github.com/ReventlessDev/reventless-core/commit/780f1e035173b73b17b78466ad01fb69c7cca350))


# 3.0.0-alpha.19 (2026-04-06)

### Features

* implement [@composite](https://github.com/composite)PartitionTag PPX annotation for multi-field DCB partition keys ([cf26b15](https://github.com/ReventlessDev/reventless-core/commit/cf26b15f639d151451c9aa04d32603ef9d5df315))


# 3.0.0-alpha.18 (2026-04-04)

### Bug Fixes

* DCB [@partition](https://github.com/partition)Tag runtime errors, GraphQL Node interface, and ESM config ([dc4c4e1](https://github.com/ReventlessDev/reventless-core/commit/dc4c4e10f1ef09aba840e7b359df453b122c6aa4))
* feat!: add reventless-ppx with @@reventless.spec, @@reventless.behavior, @@reventless.dcbTags ([cb203ec](https://github.com/ReventlessDev/reventless-core/commit/cb203ece5ea3a1b92ba7d1a57d9e12bb6c4c2487))

### BREAKING CHANGES

* Example spec files no longer export manual moduleUrl/name/Id
declarations — these are now PPX-generated. Downstream code referencing these
exports is unaffected (same values, different source).



# 3.0.0-alpha.17 (2026-04-03)

* feat!: support multi-command returns in InboundTranslationSlice ([eaac621](https://github.com/ReventlessDev/reventless-core/commit/eaac6213829b876db508b6a98db081ee40dc3e95))

### BREAKING CHANGES

* All `translate` implementations must wrap returns in arrays.



# [3.0.0-alpha.16](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.14...@reventlessdev/reventless-spec@3.0.0-alpha.16) (2026-03-28)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# [3.0.0-alpha.15](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.14...@reventlessdev/reventless-spec@3.0.0-alpha.15) (2026-03-27)

**Note:** Version bump only for package @reventlessdev/reventless-spec





# [3.0.0-alpha.14](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.11...@reventlessdev/reventless-spec@3.0.0-alpha.14) (2026-03-27)

* feat!: remove resolverConfig from Behavior module type ([6f54015](https://github.com/ReventlessDev/reventless-core/commit/6f54015e3abc1c5c05472c8f54645723a0f5ed28))
* feat!: decouple DCB slices from shared event log union type ([2a40e8d](https://github.com/ReventlessDev/reventless-core/commit/2a40e8dd9babfb88440fcaccde6fb667b60e0ba9))
* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* Behavior.T no longer requires resolverConfig. Remove it
from all Behavior implementations.
* All DCB slice specs must use `producedEvent`/`consumedEvent`
instead of `module DcbEventLogSpec`. Plugin `DcbSpec` no longer has `type event`
or `with type dcbEvent` constraints.
* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [3.0.0-alpha.13](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.11...@reventlessdev/reventless-spec@3.0.0-alpha.13) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [3.0.0-alpha.12](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.11...@reventlessdev/reventless-spec@3.0.0-alpha.12) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [3.0.0-alpha.11](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.10...@reventlessdev/reventless-spec@3.0.0-alpha.11) (2026-03-23)

* refactor!: streamline component function naming to unified two-function pattern ([06814fd](https://github.com/ReventlessDev/reventless-core/commit/06814fd8589cf05ce8a9f9654552e7d5cd9c6bf2))
* fix(reventless-aws)!: resolve DcbEventLogSpec undefined at runtime and add AppSync routing ([85138a3](https://github.com/ReventlessDev/reventless-core/commit/85138a39afe97047ea5f063508994e20544eb780))

### BREAKING CHANGES

* All component function signatures changed. Behavior.decide
now returns result<array<event>, error> instead of using errorHandler callback.
StateChangeSlice type decisionModel renamed to state. Projection.Mapping.map
renamed to project. StateViewSlice.project takes one argument instead of two.

* DcbEventLog.Spec now requires `let moduleUrl: string` field.
Add `let moduleUrl: string = %raw(\`import.meta.url\`)` to event log modules.
# [3.0.0-alpha.10](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.9...@reventlessdev/reventless-spec@3.0.0-alpha.10) (2026-03-22)

* feat(reventless-aws)!: replace esbuild pipeline with compiled ReScript entry points ([6cb3133](https://github.com/ReventlessDev/reventless-core/commit/6cb313323c73a078d0922fa6b977466f61de74ea))

### BREAKING CHANGES

* esbuild removed from dependencies, `makeBundled` and
`makeBundledFromEntryPoint` removed from RuntimeEnvironment_Lambda,
`BundledEnvironment` module type removed from Runtime.
# [3.0.0-alpha.9](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.8...@reventlessdev/reventless-spec@3.0.0-alpha.9) (2026-03-16)

* feat!: auto-detect plugin version from package.json via V8 stack trace ([e172673](https://github.com/ReventlessDev/reventless-core/commit/e17267390c197fa34052cef8325c579bb781419f))
### Features

* read version from package.json, make cloner opt-in, log platform version ([d8216a1](https://github.com/ReventlessDev/reventless-core/commit/d8216a1d569064ca14eff6e0c3be86923e5b84ad))

### BREAKING CHANGES

* Plugin.make no longer accepts ~version.
# [3.0.0-alpha.8](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.7...@reventlessdev/reventless-spec@3.0.0-alpha.8) (2026-03-12)

### Features

* **deps:** upgrade rescript to 12.2 and migrate Belt usages to stdlib ([eaa96ea](https://github.com/ReventlessDev/reventless-core/commit/eaa96ea61ca40d61573fb5fe2002a1f73d43ce3e))
# [3.0.0-alpha.7](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.5...@reventlessdev/reventless-spec@3.0.0-alpha.7) (2026-03-08)

### Bug Fixes

* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
* replace explicit queryMode with automatic schema-driven DCB query construction ([8df4350](https://github.com/ReventlessDev/reventless-core/commit/8df4350c37f1f15678f4796f229647eaeb3e8222))
# [3.0.0-alpha.6](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.5...@reventlessdev/reventless-spec@3.0.0-alpha.6) (2026-03-08)

### Bug Fixes

* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
# [3.0.0-alpha.5](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.4...@reventlessdev/reventless-spec@3.0.0-alpha.5) (2026-03-03)

### Features

* **api:** implement Api component with GraphQL fragment generation and schema stitching ([c882d3a](https://github.com/ReventlessDev/reventless-core/commit/c882d3aae8722cf6cbe9b4fbf9518d9f434ce06a))
# [3.0.0-alpha.4](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.3...@reventlessdev/reventless-spec@3.0.0-alpha.4) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-spec

# [3.0.0-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.2...@reventlessdev/reventless-spec@3.0.0-alpha.3) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-spec

# [3.0.0-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.1...@reventlessdev/reventless-spec@3.0.0-alpha.2) (2026-03-01)

* feat(reventless-spec)!: swap namespaces — spec→Reventless, core→ReventlessCore ([0fcf24e](https://github.com/ReventlessDev/reventless-core/commit/0fcf24e3fc1dcc88e9ee741dc99eb7bd726f9fd7))
### Features

* **rescript-effect:** Effect library bindings + stream-based framework handlers ([#30](https://github.com/ReventlessDev/reventless-core/issues/30)) ([f2ca5cf](https://github.com/ReventlessDev/reventless-core/commit/f2ca5cf3d56d66a9f4ab56b543d7bf82e48448dd))

### BREAKING CHANGES

* ReventlessSpec namespace renamed to Reventless; the reventless-core
package namespace renamed from Reventless to ReventlessCore.
All usages of ReventlessSpec.* must be updated to Reventless.*;
all usages of Reventless.* (core) in dependent packages must be updated to ReventlessCore.*
# [3.0.0-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@3.0.0-alpha.0...@reventlessdev/reventless-spec@3.0.0-alpha.1) (2026-02-14)

**Note:** Version bump only for package @reventlessdev/reventless-spec

# [3.0.0-alpha.0](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@2.3.1-alpha.2...@reventlessdev/reventless-spec@3.0.0-alpha.0) (2026-02-13)

* refactor!: remove AWS dependencies from reventless core package ([bc2c4af](https://github.com/ReventlessDev/reventless-core/commit/bc2c4aff85af4f83b9d131584845260b060db647))

### BREAKING CHANGES

* Builder functions now require explicit resourceNaming and runtimeOps parameters
## [2.3.1-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@2.3.1-alpha.1...@reventlessdev/reventless-spec@2.3.1-alpha.2) (2026-02-12)

**Note:** Version bump only for package @reventlessdev/reventless-spec

## [2.3.1-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-spec@2.3.1-alpha.0...@reventlessdev/reventless-spec@2.3.1-alpha.1) (2026-02-12)

**Note:** Version bump only for package @reventlessdev/reventless-spec

## 2.3.1-alpha.0 (2026-02-12)
### Bug Fixes

* **publish:** add publishConfig to packages for GitHub Package Registry ([987a00a](https://github.com/ReventlessDev/reventless-core/commit/987a00af049fed112aa91fd53d8fad719cd80c94))
