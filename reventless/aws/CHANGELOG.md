# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 3.0.0-alpha.471 (2027-01-02)

### Bug Fixes

* **aws:** a deployed view stores its rows in their written form, so a price keeps its amount ([e07c32d](https://github.com/ReventlessDev/reventless-core/commit/e07c32d6fcb1ba79512f1936d7824f8154927874))


# 3.0.0-alpha.470 (2027-01-02)

### Bug Fixes

* **aws:** a deployed view passes over the event types it does not consume, without an error for each ([80f296b](https://github.com/ReventlessDev/reventless-core/commit/80f296bcf4d35c6bd681acfda15dd327c0d83c93))
* **aws:** an event collector's environment stays under 4 KB when an app adds variables of its own ([2cbd6ef](https://github.com/ReventlessDev/reventless-core/commit/2cbd6ef11935f966dab0f07e38c26a162f90a18d))


# 3.0.0-alpha.469 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.468 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.467 (2027-01-01)

### Bug Fixes

* **aws:** a deployed event collector finds an extension point delegate its mapping file aliases ([db6d1a0](https://github.com/ReventlessDev/reventless-core/commit/db6d1a0e92db32d45cd5d0617c896da649465ca8))
* **aws:** a function that reads no app event no longer carries every plugin's versions packages, and the versions loader counts a linked package as one the archive carries ([9905bb2](https://github.com/ReventlessDev/reventless-core/commit/9905bb25d2af741c7f1a1f5be3c1ace91c769f9c))
* **aws:** an AWS deploy refuses a plugin whose events have old versions until its functions read them, and the shape check refuses a first upcast while production's branch holds no record ([2ba1500](https://github.com/ReventlessDev/reventless-core/commit/2ba1500c04274e720494d5b513858e68118edaa0))
* **aws:** each deployed function that reads or stores an app's event is tested with one of an old version, and the side effect, the event mapper and the shells' archive root are fixed on the way ([a4ae676](https://github.com/ReventlessDev/reventless-core/commit/a4ae676bf76db3e49ba6338f7f2fc474285076bf))
* **core:** a plugin's event versions apply to its own slices' log only, an old event without details that gained one is read, and a deployed view throws on an event newer than its code ([8c82e26](https://github.com/ReventlessDev/reventless-core/commit/8c82e26c51eef9e245f63ea891050cc6dc6827b4))
* **core:** the registry's commands and the plugin extension point's messages heal on read again, a command refused only by a value's rule is not retried, and the shape check accepts changes stored events read through ([bb57061](https://github.com/ReventlessDev/reventless-core/commit/bb57061224b6f6b2d972cfe36531d8857d7e7d9a))
### Features

* **aws:** an AWS deploy compares each plugin with the event shapes its logs hold and refuses code that cannot read them ([dc609dd](https://github.com/ReventlessDev/reventless-core/commit/dc609dd7e4c033eee8eb6e61502b2369ffa844ba))
* **aws:** deployed functions read old event versions: the generator writes a plugin's versions module, every code archive lists it, and each function loads it at its start ([5df2c36](https://github.com/ReventlessDev/reventless-core/commit/5df2c36f48662cd4e0e8ef17553bd0db7a7256c6))
* **local:** a local store keeps the event shapes its logs were last started with, and a start whose code cannot read them is refused and names the reset ([6229a0b](https://github.com/ReventlessDev/reventless-core/commit/6229a0b4ecd679ce6e9b4f990b15ea5cb93e6830))


# 3.0.0-alpha.466 (2026-12-26)

### Bug Fixes

* **local:** an automation's waiting items survive a restart ([2e48fbf](https://github.com/ReventlessDev/reventless-core/commit/2e48fbfb6c49f7612de613b5a2eb21b858c666ad))
* **local:** unfinished outgoing calls survive a restart and are retried ([bfb718b](https://github.com/ReventlessDev/reventless-core/commit/bfb718b15a73658fbf13dbc8c93be453e2babcfa))


# 3.0.0-alpha.465 (2026-12-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.464 (2026-12-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.463 (2026-12-07)

### Features

* **automation:** an automation works through a view's rows while a time lasts ([e95920c](https://github.com/ReventlessDev/reventless-core/commit/e95920c73d5c1e25851780f14b7e3c8958ad80e4))


# 3.0.0-alpha.462 (2026-12-07)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.461 (2026-12-07)

### Features

* **local:** two systems may each keep a read model of one name ([6ce9090](https://github.com/ReventlessDev/reventless-core/commit/6ce90907b6263f895631b0d881bd9514c1cce182))


# 3.0.0-alpha.460 (2026-12-06)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.459 (2026-12-06)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.458 (2026-12-05)

### Bug Fixes

* **aws:** one unreadable plugin no longer fails the provisioned read ([958c573](https://github.com/ReventlessDev/reventless-core/commit/958c573d8db815bcb4c6c5b0d83d1f27f2350633))
### Features

* **aws:** the deployed platform API says what the platform provisions ([c020f21](https://github.com/ReventlessDev/reventless-core/commit/c020f21fdd95f81be911765956d46c1e6fac2a4d))
* **spec:** a record per provisioned capability ([edaac4f](https://github.com/ReventlessDev/reventless-core/commit/edaac4f54a5a829f2bdd946256acd61e81878245))


# 3.0.0-alpha.457 (2026-12-03)

### Features

* **example:** the hybrid shop invites merchandisers, and a deploy asks an invitation-only plugin for what an invitation needs ([b7fb75c](https://github.com/ReventlessDev/reventless-core/commit/b7fb75c1babb6cc9538e22e39977dce8342eb491))


# 3.0.0-alpha.456 (2026-12-03)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.455 (2026-12-03)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.454 (2026-12-02)

### Features

* **spec:** a command keeps where its request came from ([0e99e79](https://github.com/ReventlessDev/reventless-core/commit/0e99e7913a4f26d42c91e2ac8508ed7f6ec03cf4))
* **spec:** a command knows when, and in which language, it was sent ([b35abdb](https://github.com/ReventlessDev/reventless-core/commit/b35abdb885d479a1cfcda0cd6213d2643164b8e6))


# 3.0.0-alpha.453 (2026-11-30)

### Bug Fixes

* **aws:** a refused command on AppSync is answered by the aggregate it is for ([932b579](https://github.com/ReventlessDev/reventless-core/commit/932b5792b7021463f5105253b7e91d630fd5cf42))


# 3.0.0-alpha.452 (2026-11-29)

### Features

* **aws:** a refused command on AppSync carries its field and rule ([d2379bf](https://github.com/ReventlessDev/reventless-core/commit/d2379bf4a9473fc225ec11bdd4b026d3e2a6ad32))
* **semantic:** a recorded event is read by its shape, not its value rules ([f48e668](https://github.com/ReventlessDev/reventless-core/commit/f48e6683a5f39393fdd72a25bee1728658e89567))


# 3.0.0-alpha.451 (2026-11-27)

### Features

* **dcb:** a decision reads a small kind of event whole ([ec618b4](https://github.com/ReventlessDev/reventless-core/commit/ec618b47f185f72a202391bb7a0c2e4d48a5c932))


# 3.0.0-alpha.450 (2026-11-26)

### Features

* **core:** a store says how it orders, and a read model sorts by every plain field where it can ([f1fd83b](https://github.com/ReventlessDev/reventless-core/commit/f1fd83b13665419a51d7142f9220d39877faee40))
* **core:** an ordered list pages by value and id, rows without a value last ([458f2cb](https://github.com/ReventlessDev/reventless-core/commit/458f2cbc1358dea47427323f5b5623907bbf9534))


# 3.0.0-alpha.449 (2026-11-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.448 (2026-11-24)

### Features

* **spec:** a reference code is made by the platform and found by its value ([41c8e83](https://github.com/ReventlessDev/reventless-core/commit/41c8e83b507e9cd5222394472cfee360d836a49b))


# 3.0.0-alpha.447 (2026-11-23)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.446 (2026-11-23)

* feat(core)!: a door open to visitors keeps no audit log ([1ff2c23](https://github.com/ReventlessDev/reventless-core/commit/1ff2c23fca3b66479d76e2d4e92b24ad6f45e94a))
### Features

* **aws:** a view for visitors has a limit of its own, and a door allows 20 an hour ([3eeef52](https://github.com/ReventlessDev/reventless-core/commit/3eeef52292be1c8f19598e84654cf59ca5389136))
* **core:** a plugin with doors for visitors counts their requests in a view its operators read ([a8e7612](https://github.com/ReventlessDev/reventless-core/commit/a8e76126ed5d3476c09fdd3f2b4a51cc2288f6e0))

### BREAKING CHANGES

* <Plugin>_<Slice>Audit, …Audits, …AuditsByIds and
…AuditsRefs are gone for an inbound translation whose door is open to
visitors.



# 3.0.0-alpha.445 (2026-11-23)

### Bug Fixes

* **live:** a live update carries a trail's dates as a read returns them ([83e857f](https://github.com/ReventlessDev/reventless-core/commit/83e857fb5fae64c869f7b4e973e47439b6b739a3))


# 3.0.0-alpha.444 (2026-11-22)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.443 (2026-11-22)

### Bug Fixes

* **aws:** a deployed function loads a slice body a plugin applies to its declaration ([b83e7d2](https://github.com/ReventlessDev/reventless-core/commit/b83e7d27ba9b04eb6ffb9dc67300811d8e0cab28))
* **aws:** a fingerprint key too short to use is refused at the platform's deploy ([09d2e8a](https://github.com/ReventlessDev/reventless-core/commit/09d2e8a54dd6074d93a0212d834f52f46d4727d9))
* **aws:** a view for visitors waits for the command function that counts it ([e6832f6](https://github.com/ReventlessDev/reventless-core/commit/e6832f68eda8810caf2bfa3b6574904177b2bb85))


# 3.0.0-alpha.442 (2026-11-22)

### Bug Fixes

* **aws:** a door that checks for a person deploys to AWS ([cac325c](https://github.com/ReventlessDev/reventless-core/commit/cac325c2d73cdd0a8cca5db9650e0e4508e6ef6d))
* **aws:** the key of the API for visitors is made after its schema ([904d20b](https://github.com/ReventlessDev/reventless-core/commit/904d20b4fb05351cedc30ac655a98c9a45396d35))
### Features

* **aws:** a stash on DynamoDB, handed and granted where a slice declares it ([9d4ee19](https://github.com/ReventlessDev/reventless-core/commit/9d4ee19009be79c12530e095b13faf6ad7735232))
* **aws:** fields for visitors are served by a narrow API with its own key ([5667465](https://github.com/ReventlessDev/reventless-core/commit/56674655d4817ec53cb7d2590e0241c5cdd96664))
* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **aws:** the narrow API for visitors is limited per source address ([a42fea7](https://github.com/ReventlessDev/reventless-core/commit/a42fea707d926715c75745776f1c27d8b6dc8162))
* **aws:** the shell learns where to sign up from a file the plugin stack writes ([716638e](https://github.com/ReventlessDev/reventless-core/commit/716638e72d8e135e3c674d119f51beaf4ae7cdbf))
* **registration:** a self-service role starts open or closed, per platform ([3cf8de0](https://github.com/ReventlessDev/reventless-core/commit/3cf8de045bb893a8b0579cd1351a892fb7c4dbf4))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))


# 3.0.0-alpha.441 (2026-11-22)

### Bug Fixes

* **aws:** a door that checks for a person deploys to AWS ([cac325c](https://github.com/ReventlessDev/reventless-core/commit/cac325c2d73cdd0a8cca5db9650e0e4508e6ef6d))
* **aws:** the key of the API for visitors is made after its schema ([904d20b](https://github.com/ReventlessDev/reventless-core/commit/904d20b4fb05351cedc30ac655a98c9a45396d35))
### Features

* **aws:** a stash on DynamoDB, handed and granted where a slice declares it ([9d4ee19](https://github.com/ReventlessDev/reventless-core/commit/9d4ee19009be79c12530e095b13faf6ad7735232))
* **aws:** fields for visitors are served by a narrow API with its own key ([5667465](https://github.com/ReventlessDev/reventless-core/commit/56674655d4817ec53cb7d2590e0241c5cdd96664))
* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **aws:** the narrow API for visitors is limited per source address ([a42fea7](https://github.com/ReventlessDev/reventless-core/commit/a42fea707d926715c75745776f1c27d8b6dc8162))
* **aws:** the shell learns where to sign up from a file the plugin stack writes ([716638e](https://github.com/ReventlessDev/reventless-core/commit/716638e72d8e135e3c674d119f51beaf4ae7cdbf))
* **registration:** a self-service role starts open or closed, per platform ([3cf8de0](https://github.com/ReventlessDev/reventless-core/commit/3cf8de045bb893a8b0579cd1351a892fb7c4dbf4))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))


# 3.0.0-alpha.440 (2026-11-22)

### Bug Fixes

* **core:** numeric fields compare as numbers, and a state's date lists the rows that entered it ([a575c35](https://github.com/ReventlessDev/reventless-core/commit/a575c3541f0ff2f44d266b2cb6baea8c070977dc))
### Features

* **aws:** a trail's opted-in states are DynamoDB indexes the list door queries ([5cb84bc](https://github.com/ReventlessDev/reventless-core/commit/5cb84bcf23da2afbbb4d81965e2b6780ef6f1541))
* **core:** a view reads its trail's dates over GraphQL ([76bb419](https://github.com/ReventlessDev/reventless-core/commit/76bb4190974e56de217e34e077a5a680c4649f26))
* **core:** derive each state's entry dates from a lifecycle trail ([c21ec0a](https://github.com/ReventlessDev/reventless-core/commit/c21ec0aed905bafcc5cbaa2b41a7ff93c55b38b0))


# 3.0.0-alpha.439 (2026-11-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.438 (2026-11-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.437 (2026-11-20)

### Features

* **spec:** a translation tells one thing something through a devices capability ([548f28b](https://github.com/ReventlessDev/reventless-core/commit/548f28bcff1caa6f40273619826a387f0bcf9b70))


# 3.0.0-alpha.436 (2026-11-19)

### Bug Fixes

* **aws:** an outbound translation's row is claimed before it is translated ([8c4390f](https://github.com/ReventlessDev/reventless-core/commit/8c4390f8433e326166329005322c81eab9c0faf9))
### Features

* **aws:** a cross-partition fence counts the events that carry its tag ([dc5d683](https://github.com/ReventlessDev/reventless-core/commit/dc5d6835a832cdc5b2f8145781c3fbeee3dd108a))
* **aws:** a fence first written after the backfill is trusted from its first event ([555dd09](https://github.com/ReventlessDev/reventless-core/commit/555dd09acd41a69347d95284062a9e39793862cb))
* **aws:** count-fences completes the counts of cross-partition fences ([a698686](https://github.com/ReventlessDev/reventless-core/commit/a6986866b870c319a2644076e7cceaef866fac91))
* **dcb:** a cross-partition read checks it saw every event its fence counted ([3c9f343](https://github.com/ReventlessDev/reventless-core/commit/3c9f34374c49834923a17432aab9c41672232108))
* **dcb:** a pair's events are read across partitions, its hits fetched in batches ([636b9e7](https://github.com/ReventlessDev/reventless-core/commit/636b9e7cdc85c31fe2aa9ca8909fc439f446536d))
* **dcb:** a pair's writers keep a fence of the reader's, and the reader checks it ([a347a14](https://github.com/ReventlessDev/reventless-core/commit/a347a1412da4db3ecbf2c68cfb8dc1377f9a5bc2))
* **dcb:** an append checks a cross-partition fence's count, not its position ([86f60cd](https://github.com/ReventlessDev/reventless-core/commit/86f60cd889a2a70346223a8669224d4d756f6455))


# 3.0.0-alpha.435 (2026-11-16)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.434 (2026-11-16)

### Bug Fixes

* **aws:** a new plugin stack's preview no longer waits for the DCB command Lambda ([175f61b](https://github.com/ReventlessDev/reventless-core/commit/175f61b6b5a5f9c81de28de1c238ed5231a95a80))


# 3.0.0-alpha.433 (2026-11-15)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.432 (2026-11-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.431 (2026-11-11)

### Features

* **local:** a mail is written in the language of the account it goes to ([71cfabc](https://github.com/ReventlessDev/reventless-core/commit/71cfabc26bcb2ad94e53d9d99c949e7755e0753a))
* **local:** how far each language is translated, and the release gate ([889cf94](https://github.com/ReventlessDev/reventless-core/commit/889cf9470fcef1a9470557a959a368887b6c6165))
* **spec:** a server's messages are written in the recipient's language ([31bbf5f](https://github.com/ReventlessDev/reventless-core/commit/31bbf5f0a613131113d6f3e8a569578d29c439af))


# 3.0.0-alpha.430 (2026-11-09)

### Features

* **core:** a deployment serves its catalogues beside config.json ([299f6eb](https://github.com/ReventlessDev/reventless-core/commit/299f6eb50fdcb8ae2fdd76a32cfc264004088075))


# 3.0.0-alpha.429 (2026-11-08)

* feat(core)!: an automation or outbound translation hears that its command was refused ([8c9b4b6](https://github.com/ReventlessDev/reventless-core/commit/8c9b4b6c643a5a9e95c85f823fbc333638224346))
### Features

* **aws:** an automation on AWS hears its command's outcome from the DCB command Lambda ([c9e7edf](https://github.com/ReventlessDev/reventless-core/commit/c9e7edf1c4906238d3a499403335b56f34f6cfd4))
* **core:** an inbound caller hears the target's refusal, and an unheard refusal is a warning ([3ed23f9](https://github.com/ReventlessDev/reventless-core/commit/3ed23f963fd3abf79d573aa6b0722cfd3e028a74))

### BREAKING CHANGES

* an AutomationSlice Automation module written outside an
@@reventless.automation file must declare onExhausted with ~lastError. External
consumers need the republished reventless-ppx for the injection.



# 3.0.0-alpha.428 (2026-11-08)

### Bug Fixes

* **dcb:** a query clause with no event type matches nothing in every store, and a slice that consumes nothing records without a read ([962fd6a](https://github.com/ReventlessDev/reventless-core/commit/962fd6afd68e22142ae8f47d2603b25d4191fe02))


# 3.0.0-alpha.427 (2026-11-07)

### Bug Fixes

* **aws:** AWS errors are classified by their code, and retried when transient ([8353b74](https://github.com/ReventlessDev/reventless-core/commit/8353b74e27d23ed45c0336dcd75c4a5a5005bb56))


# 3.0.0-alpha.426 (2026-11-07)

### Bug Fixes

* **aws:** the DCB reader's merge keeps its producers alive under Effect 4 ([5082130](https://github.com/ReventlessDev/reventless-core/commit/5082130d7329c4012d49af6515d007a044ea273a))


# 3.0.0-alpha.425 (2026-11-06)

### Features

* **aws:** deployed functions run on Node 24 ([4ac104e](https://github.com/ReventlessDev/reventless-core/commit/4ac104e9506851265a8a33419514bc53ecb97450))


# 3.0.0-alpha.424 (2026-11-06)

### Bug Fixes

* **deps:** update sury to 11.1.0 ([512bc78](https://github.com/ReventlessDev/reventless-core/commit/512bc78da92c03664fa52fb3ab32df65f5e49b19))


# 3.0.0-alpha.423 (2026-11-05)

### Bug Fixes

* **aws:** a line logged outside its invocation's fiber still names the plugin ([8e6f553](https://github.com/ReventlessDev/reventless-core/commit/8e6f553cc8ac2e439862bf1f3636ac86a4a22137))
* **aws:** an extension's lines name its extension point once ([b448c59](https://github.com/ReventlessDev/reventless-core/commit/b448c5976feafd7d49ae8c04a67dcfbb72e973b5))


# 3.0.0-alpha.422 (2026-11-05)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.421 (2026-11-02)

### Bug Fixes

* **aws:** a dead letter's first delivery writes its full line ([3436633](https://github.com/ReventlessDev/reventless-core/commit/3436633809b671fc750fc5f717523f080c084b64))
### Features

* a view row knows its last change, and the local platform keeps every change ([1a1fd71](https://github.com/ReventlessDev/reventless-core/commit/1a1fd7117d9837696a7c0080dcd6f0983e57780c))
* **local:** the app's API logs each request and subscription it answers ([31a163c](https://github.com/ReventlessDev/reventless-core/commit/31a163c945d8929e9a604cc0dc8a74939320f85e))


# 3.0.0-alpha.420 (2026-11-01)

### Features

* **core:** a component's log line carries the ids of the message it is about ([9c26267](https://github.com/ReventlessDev/reventless-core/commit/9c26267ca6d03ff66b8406caa32243e205e29b5a))


# 3.0.0-alpha.419 (2026-11-01)

### Features

* **core:** a command's outcome, the flow through automations, and each view change are told ([dcaeed2](https://github.com/ReventlessDev/reventless-core/commit/dcaeed2fabe2047a21797b459f2931618474dec3))


# 3.0.0-alpha.418 (2026-11-01)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.417 (2026-10-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.416 (2026-10-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.415 (2026-10-30)

### Bug Fixes

* **aws:** the aggregate handler's no-op event topic has publishJson ([ad0f35e](https://github.com/ReventlessDev/reventless-core/commit/ad0f35ed0aa36b7447b7869cff85f3ba7e7374b3))


# 3.0.0-alpha.414 (2026-10-30)

### Bug Fixes

* **core:** the envelope replay is reachable from the deployed aggregate handler ([4f42ed1](https://github.com/ReventlessDev/reventless-core/commit/4f42ed190482c9f3de90357a1f7509e943ed1a04))


# 3.0.0-alpha.413 (2026-10-30)

### Features

* **automation:** a work item with personal data is stored like an event ([f9e173f](https://github.com/ReventlessDev/reventless-core/commit/f9e173fb6f1dc671900052f2c4b6590ee99b5bdf))


# 3.0.0-alpha.412 (2026-10-30)

### Features

* **outbound:** a work item with personal data is stored like an event ([5588bbe](https://github.com/ReventlessDev/reventless-core/commit/5588bbeaccc5032800d02871243c70147c669ebd))


# 3.0.0-alpha.411 (2026-10-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.410 (2026-10-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.409 (2026-10-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.408 (2026-10-29)

### Features

* **aws:** every reader's Lambda fetches the keys its events name before decoding ([62b22c7](https://github.com/ReventlessDev/reventless-core/commit/62b22c74ba6e79783c67db962e43f86c273f4503))


# 3.0.0-alpha.407 (2026-10-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.406 (2026-10-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.405 (2026-10-29)

### Features

* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))


# 3.0.0-alpha.404 (2026-10-29)

### Features

* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))


# 3.0.0-alpha.403 (2026-10-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.402 (2026-10-29)

* feat(core)!: the caller's IP address leaves the messages a request causes ([aa9e8c7](https://github.com/ReventlessDev/reventless-core/commit/aa9e8c79c0360528a5cfeda2bb88d1da52f28674))
### Features

* **upload:** an upload's path carries nothing a person typed ([456c88c](https://github.com/ReventlessDev/reventless-core/commit/456c88c4ccee6a50943e3a71011a2e78aef0d770))

### BREAKING CHANGES

* `Message.generateMeta` no longer takes `~ip`. Drop the argument; a
message that must carry the address declares it as a field of its own payload.

Step PD3 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.401 (2026-10-29)

* refactor!: drop `dcbSources`, the cross-plugin DCB subscription nobody declared ([cf3b66d](https://github.com/ReventlessDev/reventless-core/commit/cf3b66d8c1b5d87673197b64eaee174598bb8253))
* refactor!: a read model hears another plugin only through an Extension and a slice ([15c7cae](https://github.com/ReventlessDev/reventless-core/commit/15c7cae214d5aa04404779fcd87a8429aad1965c))

### BREAKING CHANGES

* `Reventless.Plugin.extensionDefinition` has no `dcbSources`
field, and `Platform_PluginExtensions.dcbSources` is gone from the GraphQL
schema. A query that selects it fails as a whole; drop the selection.
* `ReventlessInfra.Extension.T.make` and the core
`Extension_Builder.make` no longer take `~readModelNamesForSourceName` and
`~publishToReadModels`. Both arguments did nothing; drop them at the call site.



# 3.0.0-alpha.400 (2026-10-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.399 (2026-10-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.398 (2026-10-25)

### Bug Fixes

* **aws:** provision-accounts mints a domain id only when the deployed trigger reads the store ([2c4b172](https://github.com/ReventlessDev/reventless-core/commit/2c4b172338c2dff8add8121517f2d7caf17fe42b))
* refactor!: internal results and tool records whose parts may be absent are optional fields ([7009ddf](https://github.com/ReventlessDev/reventless-core/commit/7009ddf5d522f39ec9946a3b5cd062ceae889bbf))
* refactor(aws)!: deploy and runtime configuration a function may lack are optional fields ([de80a54](https://github.com/ReventlessDev/reventless-core/commit/de80a546501a97b39cbe71200120f062bb260da4))
* refactor(aws)!: command-line arguments a tool may not be given are optional fields ([82d5880](https://github.com/ReventlessDev/reventless-core/commit/82d5880e9aeda73fe9625dee73a1ca633b20a59a))
* refactor(spec)!: the plugin structure's optional parts are optional fields ([130bad5](https://github.com/ReventlessDev/reventless-core/commit/130bad581caf725a9d61b5a3df3d012e4f8ba402))
* feat!: an inbound translation is async and handed the platform's capabilities, and its audit row withholds sensitive fields ([dae6049](https://github.com/ReventlessDev/reventless-core/commit/dae6049e084f81408a494a2cd2011ec564dda65c))
### Features

* a plugin declares per role how a person is admitted, and the local platform honors the self-service and provisioned halves ([9c37bf5](https://github.com/ReventlessDev/reventless-core/commit/9c37bf50f15cac1703bf2c351713518121a56211))
* a stash capability holds a value for minutes outside the log and hands it over once ([627f285](https://github.com/ReventlessDev/reventless-core/commit/627f28529ead2d2d31bdd091c9f42e7faca40f6f))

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



# 3.0.0-alpha.397 (2026-10-23)

### Bug Fixes

* **aws:** a supplied pool without an identity store deploys, and its accounts keep their pool id ([49695ef](https://github.com/ReventlessDev/reventless-core/commit/49695ef79de89925c1e718ee9afa9a6ad7abd1f9))


# 3.0.0-alpha.396 (2026-10-23)

### Features

* **aws:** a new account gets a domain user id, carried as a token claim from a pool-scoped identity store ([ccfc90c](https://github.com/ReventlessDev/reventless-core/commit/ccfc90ced0c211cab23843864a2b4e580001b3ae))
* **aws:** a slice declaring the identity provider is handed one over the platform's Cognito pool ([b3a933b](https://github.com/ReventlessDev/reventless-core/commit/b3a933bbda475d0ce932a8de30616f738d639417))


# 3.0.0-alpha.395 (2026-10-22)

* feat(aws)!: the host shell's config.json names the identity provider under the neutral keys only ([6ce24ba](https://github.com/ReventlessDev/reventless-core/commit/6ce24ba7dde27da02f76f7f9f6284ad09a48f15a))
### Features

* **local:** the local platform provisions an identity provider over the accounts file ([1a46867](https://github.com/ReventlessDev/reventless-core/commit/1a46867ac391b3b4a2d6973606d782547190dcb8))

### BREAKING CHANGES

* a reader of the host shell's config.json that only knows cognitoClientId
or cognitoUserPoolId finds neither; read identityProviderClientId and identityProviderId.



# 3.0.0-alpha.394 (2026-10-22)

### Features

* **local:** the local platform provisions an identity provider over the accounts file ([1a46867](https://github.com/ReventlessDev/reventless-core/commit/1a46867ac391b3b4a2d6973606d782547190dcb8))


# 3.0.0-alpha.393 (2026-10-21)

### Bug Fixes

* **aws:** a failed AppSync schema push names the API and AWS's message ([01f662a](https://github.com/ReventlessDev/reventless-core/commit/01f662a7c664807808c15933f6234b6b6588addd))


# 3.0.0-alpha.392 (2026-10-21)

### Features

* **aws:** a UI bundle uploads as one resource, putting only the files that changed ([9e28682](https://github.com/ReventlessDev/reventless-core/commit/9e286829817c6679aace100b3f17195a777a4cf4))


# 3.0.0-alpha.391 (2026-10-21)

### Features

* **aws:** a UI bundle's per-file objects are retained on delete, and the deploy workflow takes a pulumi-parallel ([7155acf](https://github.com/ReventlessDev/reventless-core/commit/7155acfc85680f7eebef843e2c34d40a79114a7c))


# 3.0.0-alpha.390 (2026-10-21)

* feat!: a rejected command says whether the model, the access check or the platform said no ([6a8a6b0](https://github.com/ReventlessDev/reventless-core/commit/6a8a6b0f2f31e766ae26a944c23b0904e51a5865))

### BREAKING CHANGES

* a type error variant with one of those names fails to
compile; rename it for what the model means, such as AlreadyBooked. On
AWS, rebuild every plugin against this release before a client selects
cause: a plugin built earlier answers it with a non-null error.



# 3.0.0-alpha.389 (2026-10-21)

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



# 3.0.0-alpha.388 (2026-10-21)

* feat!: the write-side logic module is called the decision, and a codemod moves an app over ([cb573ff](https://github.com/ReventlessDev/reventless-core/commit/cb573ff5b928c7d7f3e75988dfaa65066f8c95eb))

### BREAKING CHANGES

* <Spec>_Behavior.res, @@reventless.behavior,
Reventless.Behavior.T, StateChangeSlice.Behavior, Behavior_GWT and
thenRefused no longer exist. Run `npx reventless-rename-to-decision` at an
app's root, then rebuild; comments are not rewritten. The PPX must be the
matching release.



# 3.0.0-alpha.387 (2026-10-19)

### Features

* **spec,aws,local:** tell the host shell which environment it runs in, and write local host UI files into a chosen assetsDir ([4f896d1](https://github.com/ReventlessDev/reventless-core/commit/4f896d13ae9ec0d211c33dbd9271e7197cfebc41))


# 3.0.0-alpha.386 (2026-10-17)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.385 (2026-10-16)

* feat!(inbound): a translation slice can declare a signed webhook URL ([0ad6994](https://github.com/ReventlessDev/reventless-core/commit/0ad69949fcc91c2756c60ca8cb120dd468841d8b))

### BREAKING CHANGES

* InboundTranslationSlice.Spec requires `endpoint`. Specs under
@@reventless.spec get it from the PPX (republish reventless-ppx with this
release); hand-written specs add `let endpoint = None`.



# 3.0.0-alpha.384 (2026-10-16)

* fix(auth)!: only operators read the framework's own stores ([a2fd202](https://github.com/ReventlessDev/reventless-core/commit/a2fd2022b6876dae855b185df7f8263353fc971d))

### BREAKING CHANGES

* a caller outside the elevated groups is refused the
framework's to-do, schedule and audit stores. On AWS, a roles-gated
view's …ByIds, …Refs, …Items and …By<Index> fields refuse callers
outside its roles.



# 3.0.0-alpha.383 (2026-10-16)

* feat!(automation): schedules set by events ([53bc436](https://github.com/ReventlessDev/reventless-core/commit/53bc4363dffce81ef36475728bf0dae704716021))
* feat!(automation): declared schedules tick an automation ([420acd2](https://github.com/ReventlessDev/reventless-core/commit/420acd2233aadf700141a31d9d3e0fdc8074bef7))

### BREAKING CHANGES

* a hand-written AutomationSlice.Mapping.Make the PPX does
not see must define `let reschedule = _ => []`.
* a hand-written AutomationSlice spec the PPX does not see must
declare `let schedule = None`.



# 3.0.0-alpha.382 (2026-10-16)

### Bug Fixes

* **aws:** a schedule group carries no empty tag value ([f7c5074](https://github.com/ReventlessDev/reventless-core/commit/f7c507474ee5a31555e2af7fb8c87d58fb75ed54))


# 3.0.0-alpha.381 (2026-10-15)

* feat!: schedules take a Schedule.time, run on EventBridge Scheduler on AWS ([2d74557](https://github.com/ReventlessDev/reventless-core/commit/2d74557a6304917ded8f2b9f4107af9298c91ac0))

### BREAKING CHANGES

* Schedule.rate is replaced by Schedule.time, and a
schedule's `rate` field is now `time`. A once-only time already past
never fires, locally as on AWS.



# 3.0.0-alpha.380 (2026-10-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.379 (2026-10-10)

### Bug Fixes

* **pulumi-aws:** a list's last page no longer promises another ([00b141f](https://github.com/ReventlessDev/reventless-core/commit/00b141fbfdbf44544fbea8ab979356831381f48a))
* feat!: a command's rule is looked up by its name, without a cast ([5f02c40](https://github.com/ReventlessDev/reventless-core/commit/5f02c4081d077bf4a6951d8c9b2b16553a8ca87b))

### BREAKING CHANGES

* a spec that writes `commandAuthorization` by hand writes
`authorizationOf = (name: string) => …` instead; the PPX refuses the old name.



# 3.0.0-alpha.378 (2026-10-10)

### Bug Fixes

* an inbound translation is gated alike on every door, and encodes its commands by schema ([6ec3ce6](https://github.com/ReventlessDev/reventless-core/commit/6ec3ce672e53e2c162c64a90d103be691391be5e))


# 3.0.0-alpha.377 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.376 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.375 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.374 (2026-10-06)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.373 (2026-10-05)

### Bug Fixes

* **deploy:** the bake waits for a review's plugins, and never follows a cancelled deploy ([84bdfbd](https://github.com/ReventlessDev/reventless-core/commit/84bdfbd13a892ceb9741a573e7928328e45f9d79))


# 3.0.0-alpha.372 (2026-10-05)

### Bug Fixes

* **deploy:** the pending-creates recovery runs from reventless-aws, and works ([b9e749e](https://github.com/ReventlessDev/reventless-core/commit/b9e749eb09354a559505fa6facc7f58e38afd2a9))
### Features

* **deploy:** a plugin names its own region, and can stay out of review environments ([7edd318](https://github.com/ReventlessDev/reventless-core/commit/7edd3187f51f74e57c331b1cb417b17de8067b58))
* **deploy:** the deploy workflow names its state backend ([a370346](https://github.com/ReventlessDev/reventless-core/commit/a3703461bae9dc22c098315a09bbabcf0c5816b1))


# 3.0.0-alpha.371 (2026-10-01)

### Bug Fixes

* check a plugin's roles against the user pool's groups ([ddb3c42](https://github.com/ReventlessDev/reventless-core/commit/ddb3c422b7226a19800e781abd5f03af18867007))


# 3.0.0-alpha.370 (2026-10-01)

* feat!: roles a plugin declares, groups a platform provides ([43daace](https://github.com/ReventlessDev/reventless-core/commit/43daace6ca588afe22562d079af1e6f1da81942e))

### BREAKING CHANGES

* AllowGroups and AdminGroup are removed — write AllowRoles over
the plugin's Roles.t, and use Role.admin / Platform.adminGroup(). Spec module
types declare `type role`, and their rules are Authorization.rule<role>; a spec
that writes its own rule declares `type role` (Reventless.Role.name for a rule
over Authorization.permission). Role.name is a private string: make one from a
string with Role.make.



# 3.0.0-alpha.369 (2026-10-01)

### Features

* **spec, aws, core, local:** an app declares its environments, and every deployment records its commit ([c7cc925](https://github.com/ReventlessDev/reventless-core/commit/c7cc92573e97742b681a9000cea0bdfd6e9a33fc))


# 3.0.0-alpha.368 (2026-09-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.367 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.366 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.365 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.364 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.363 (2026-09-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.362 (2026-09-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.361 (2026-09-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.360 (2026-09-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.359 (2026-09-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.358 (2026-09-24)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.357 (2026-09-24)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.356 (2026-09-23)

* feat(node)!: every command-line tool reads its arguments through parseArgs ([2e41979](https://github.com/ReventlessDev/reventless-core/commit/2e41979b73646c46356e197e17eb4a3da0154c73))

### BREAKING CHANGES

* NodeProcess.onSignal takes the new NodeProcess.signal
variant (SIGINT | SIGTERM | SIGHUP) instead of a polymorphic variant:
write onSignal(SIGINT, …) for onSignal(#SIGINT, …). Node receives the
same string.



# 3.0.0-alpha.355 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.354 (2026-09-22)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.353 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))
* **deps:** update sury to 11.0.0 ([8715b22](https://github.com/ReventlessDev/reventless-core/commit/8715b22b33856c46ba57518aad151065c123a995))


# 3.0.0-alpha.352 (2026-09-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.351 (2026-09-21)

* feat(spec)!: typed projection keys ([fc6a018](https://github.com/ReventlessDev/reventless-core/commit/fc6a01811ba788f3289e84a435a09f77fa627e1a))

### BREAKING CHANGES

* a projection that keys a row by a payload `string`, or uses
the envelope id as a `string`, converts explicitly with
`Target.Id.makeFromString` / `Source.Id.toString`. `StateChangeSlice.Spec` no
longer requires `module Id`.



# 3.0.0-alpha.350 (2026-09-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.349 (2026-09-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.348 (2026-09-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.347 (2026-09-16)

### Bug Fixes

* **aws:** make the demo accounts work on a pool that signs in by email ([97b036f](https://github.com/ReventlessDev/reventless-core/commit/97b036f86979ba55dbbf93d460fe8076c35abf1a))
* **aws:** stop a plugin stack that does not name its platform ([8ba09da](https://github.com/ReventlessDev/reventless-core/commit/8ba09da55b72d06b19ca6b78dd9abbc744a9b167))
* **aws:** the anonymous-field refusal recommended the door that was ruled out ([062c0a0](https://github.com/ReventlessDev/reventless-core/commit/062c0a08b5db239a86cc6b77d29e942f527cadae))
* fix(aws)!: stop a deploy that finds no Lambda layer ([62957f4](https://github.com/ReventlessDev/reventless-core/commit/62957f444ab2120f672b9ac0564f786d64090864))
* feat(spec)!: infer the DCB partition key per slice, and drop @partitionTag where inference agrees ([6c10161](https://github.com/ReventlessDev/reventless-core/commit/6c101611d438beea4bc9175ae8ea0ea1f6f7493b))
### Features

* **aws:** bake the component manifest with a command, in CI and by hand ([4b0dccc](https://github.com/ReventlessDev/reventless-core/commit/4b0dccc8fc3b99874108c82db282d73cc93a48e9))
* **aws:** deploy and remove a whole app with deploy-app up and down ([b7d0587](https://github.com/ReventlessDev/reventless-core/commit/b7d0587bd02a4b067a3a9fa21b5f77ea5210d792))
* **aws:** let a stack declare itself disposable ([a8a8f29](https://github.com/ReventlessDev/reventless-core/commit/a8a8f29bccb7ed9994dea11aefb059953be4b095))
* **spec:** let a slice's chapter break a partition-key tie ([2b9ae77](https://github.com/ReventlessDev/reventless-core/commit/2b9ae77e98eb42177d2bdd4977bc62bb7c7911aa))

### BREAKING CHANGES

* PulumiAws.Lambda.reventlessLayerArn is now a function that
returns the ARN and throws when there is none. Use Lambda.reventlessLayers()
for a function's layers argument.
* DcbTag.derivePartitionTag is removed; a boundary whose
partition cannot be inferred no longer deploys.



# 3.0.0-alpha.346 (2026-09-11)

### Bug Fixes

* **aws:** the schema refuses a rule it cannot enforce, instead of inverting it ([47da2ff](https://github.com/ReventlessDev/reventless-core/commit/47da2ffeff34498a5589d6df347de400f7360f63))
* feat(spec)!: a secret is a capability, so a test can know it in advance ([71507c6](https://github.com/ReventlessDev/reventless-core/commit/71507c6459b49178746f00c5040cb479d7fdade8))
* feat(spec)!: making a principal is a capability, so the provider is replaceable ([3e59b9b](https://github.com/ReventlessDev/reventless-core/commit/3e59b9b665cc7e4b6b6f156b63b1b6bd0c6181ca))
### Features

* **aws:** the first administrator is one command, not the console ([5f1a846](https://github.com/ReventlessDev/reventless-core/commit/5f1a84603b21a9feb691a08a148751c6c6e8eca8))
* **aws:** the rest of the cast is a file, not a comment ([aa23581](https://github.com/ReventlessDev/reventless-core/commit/aa23581f09948a47fb451ec2ecf2fc2bdd8e6ee6))
* **aws:** the sign-in attribute is chosen at first deploy, not hard-coded ([21ff246](https://github.com/ReventlessDev/reventless-core/commit/21ff24693fb8ddf8d50abeb5197d4b0d1ad54f83))
* **aws:** who may create an account is a setting, not a hard-coded field ([a89e13f](https://github.com/ReventlessDev/reventless-core/commit/a89e13f0b3929898ae604a101d0b338755008bfb))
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



# 3.0.0-alpha.345 (2026-09-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.344 (2026-09-09)

### Bug Fixes

* **aws:** the archive asks what the layer holds, not what resolves ([fca352f](https://github.com/ReventlessDev/reventless-core/commit/fca352f7a19f0518a84944d4efd23eb98285f6bf))


# 3.0.0-alpha.343 (2026-09-08)

### Bug Fixes

* **aws:** the collector gate waits on the one property an update changes ([2c48193](https://github.com/ReventlessDev/reventless-core/commit/2c481934d58c64b8e637d0df1b051b03cf59a35c))


# 3.0.0-alpha.342 (2026-09-08)

### Bug Fixes

* **aws:** the boot files a deploy rewrites in place carry no-cache ([01a4d21](https://github.com/ReventlessDev/reventless-core/commit/01a4d21a50a7890fcbd541f8a336b1333100148a))


# 3.0.0-alpha.341 (2026-09-08)

### Bug Fixes

* **aws:** the readiness gate waits for the collector's update, not its record ([c5a1d27](https://github.com/ReventlessDev/reventless-core/commit/c5a1d273be2c499bf1d1297a416d2cf6fce85ccf))


# 3.0.0-alpha.340 (2026-09-08)

### Bug Fixes

* **aws:** a deployed state view slice composes its [@display](https://github.com/display)Name ([05ba7c5](https://github.com/ReventlessDev/reventless-core/commit/05ba7c531e605c5eb8d190a1fcb4f3d99888253d))
### Features

* a slice folder is named for its kind, without the Slice ([a400555](https://github.com/ReventlessDev/reventless-core/commit/a400555121b023823983ebe846e99cda27063c1f))
* **core:** a reference names a row and shows its picture ([2b40d04](https://github.com/ReventlessDev/reventless-core/commit/2b40d0418bba2bf83463f446e94e372ea0c9898c))
* **core:** a state view records when it reached each state ([5216f71](https://github.com/ReventlessDev/reventless-core/commit/5216f71b8dcafcb2f0c991923ebcf2438b27e347))


# 3.0.0-alpha.339 (2026-09-07)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.338 (2026-09-07)

### Bug Fixes

* **aws:** give the dead-letter handler a managed log group ([8631bd4](https://github.com/ReventlessDev/reventless-core/commit/8631bd457d168a5996c42e48db3c66d353bdda34))
* **aws:** stop a dead letter from being redelivered every three minutes ([1ae3a06](https://github.com/ReventlessDev/reventless-core/commit/1ae3a0686003c05079214a4eeeb60a38fcb775af))
* **aws:** the alarm backend stops wrapping Outputs in options ([476d974](https://github.com/ReventlessDev/reventless-core/commit/476d974223748024ae637b6cd5a6ebee95c21354))
* **logging:** log a message's identity, not its serialisation ([cd7467a](https://github.com/ReventlessDev/reventless-core/commit/cd7467abdc59609279f16f358cdd8884cc49f063))
* **ui:** a declared slot module is named, not only written ([de000ba](https://github.com/ReventlessDev/reventless-core/commit/de000baf428249f64cfc719ed52df3760198b82a))
### Features

* **aws:** alarm every execution unit a stack provisions ([46614af](https://github.com/ReventlessDev/reventless-core/commit/46614af92efb9596a09d3e7a15699712707b7ca6))
* **ui:** a deployment can name the module that draws its own surfaces ([b43828c](https://github.com/ReventlessDev/reventless-core/commit/b43828ca50cddd31f7aefae016669fcb7c059838))


# 3.0.0-alpha.337 (2026-09-04)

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



# 3.0.0-alpha.336 (2026-09-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.335 (2026-09-02)

### Bug Fixes

* **aws:** a deployed Lambda carries its plugin's own dependencies ([8dfac24](https://github.com/ReventlessDev/reventless-core/commit/8dfac24285723beb74f84c6cc821864e56ee75a2))


# 3.0.0-alpha.334 (2026-09-02)

* feat(aws)!: the messaging sender is configuration, and a stack can choose to only log ([23b8b4b](https://github.com/ReventlessDev/reventless-core/commit/23b8b4bfe9c70555de4d74266ca686cb427485ca))

### BREAKING CHANGES

* `Capability_Messaging_Ses.make` is replaced by
`Capability_Messaging.make(~name)`, which reads the transport and the address
from config; the SES module keeps only `emailSender`. A deployment that named its
sender in code must move it to `platform:messagingEmailSender` or the deploy is
refused.



# 3.0.0-alpha.333 (2026-09-02)

### Bug Fixes

* **automation:** the slice registry rides in the archive, not the environment ([d03b42c](https://github.com/ReventlessDev/reventless-core/commit/d03b42cc074181fb6506f00e40205d617bc70ddb))


# 3.0.0-alpha.332 (2026-09-01)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.331 (2026-09-01)

### Bug Fixes

* **capabilities:** a plugin's geocoding need was declared nowhere and failed silently ([67917dd](https://github.com/ReventlessDev/reventless-core/commit/67917dd504b43fa78b7c6a51644c9eae656b7f6b))
### Features

* **capabilities:** a plugin can send a message without naming a provider ([b001a1e](https://github.com/ReventlessDev/reventless-core/commit/b001a1e9361a0f4d0affe228cb4c08c38a5a995e))
* **spec:** a command declares its lifecycle edge as a value ([40eee9f](https://github.com/ReventlessDev/reventless-core/commit/40eee9f7723dc05e418be680528f01967d074da4))
* **spec:** a graft leaves a trace the deployed plugin can read ([c08ff6c](https://github.com/ReventlessDev/reventless-core/commit/c08ff6c0f6177d58603e7ae1e5cec392d9bac16a))


# 3.0.0-alpha.330 (2026-08-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.329 (2026-08-27)

### Bug Fixes

* **aws:** report why the manifest bake is waiting, and what a pass proved ([7ba2a04](https://github.com/ReventlessDev/reventless-core/commit/7ba2a04c7dfa88bc10ca4336f9298f5fee1eb763))


# 3.0.0-alpha.328 (2026-08-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.327 (2026-08-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.326 (2026-08-25)

### Bug Fixes

* **aws:** open the subscription socket on the host AppSync serves it from ([426d932](https://github.com/ReventlessDev/reventless-core/commit/426d9322d6aff694e3c82c64ea1483760457b8e4))


# 3.0.0-alpha.325 (2026-08-24)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.324 (2026-08-24)

### Bug Fixes

* **aws:** keep a served bucket's read grant when serving moves distributions ([40b712a](https://github.com/ReventlessDev/reventless-core/commit/40b712a62d7b9d44621962984ff63c7719df642e))


# 3.0.0-alpha.323 (2026-08-23)

### Bug Fixes

* **querydb:** serve the previous page instead of refusing it ([48341c9](https://github.com/ReventlessDev/reventless-core/commit/48341c9f61b5155b441deeb0edc9abf461948346))


# 3.0.0-alpha.322 (2026-08-23)

### Bug Fixes

* **aws:** grant the AppSync data source Query on the table's indexes ([0dc5ed2](https://github.com/ReventlessDev/reventless-core/commit/0dc5ed2e783be22af5b418c94c95fc35f4b73851))


# 3.0.0-alpha.321 (2026-08-23)

### Bug Fixes

* **aws:** serve a full page from a filtered AppSync read ([b7dca5d](https://github.com/ReventlessDev/reventless-core/commit/b7dca5dac02e8c35c4848828152b90ade0f3c8ba))
### Features

* **querydb:** serve owner-scoped lists from an index instead of a filtered Scan ([ad26c28](https://github.com/ReventlessDev/reventless-core/commit/ad26c284b4b0650fa3f3b6109ed33bbfe8608f6d))


# 3.0.0-alpha.320 (2026-08-23)

### Bug Fixes

* **aws:** make the identity provisioning script reachable and legible ([a5e7059](https://github.com/ReventlessDev/reventless-core/commit/a5e7059044cf8ab65a1dea92b0d70cbd6d306717))
* feat(aws)!: scope the active-role store to the identity provider ([08e287d](https://github.com/ReventlessDev/reventless-core/commit/08e287db9721977b818bad76671ec4c62be6f9af))
### Features

* **aws:** publish identity names alongside the cognito ones ([e240d4f](https://github.com/ReventlessDev/reventless-core/commit/e240d4f01fbda20b71edf822596e634b0d4cdbc0))

### BREAKING CHANGES

* platform:cognitoUserPoolId is now
platform:identityProviderId (REVENTLESS_IDENTITY_PROVIDER_ID). The old
spelling is still read and warns — do not drop it until the new secret
is in place, because an unset provider id is auto mode, and auto mode
creates a new user pool.



# 3.0.0-alpha.319 (2026-08-22)

* feat(core)!: a slice that has given up says so ([f5559ab](https://github.com/ReventlessDev/reventless-core/commit/f5559abede3a9cf2c9a48aadc69a666c46cc75bf))

### BREAKING CHANGES

* `onExhausted` is required on the Translation and Automation
module types. ReScript has no optional module-type fields, so the alternative
was a PPX-injected default — and defaulting this one to silence is the bug.
A slice now states what abandonment means for its domain, `None` included.
GeocodeCustomerAddress answers with MarkAddressUnresolvable; the others say
nothing, on purpose.



# 3.0.0-alpha.318 (2026-08-21)

### Bug Fixes

* **core:** make @resolves/[@resolves](https://github.com/resolves)Many work end to end ([4c52957](https://github.com/ReventlessDev/reventless-core/commit/4c5295759dcb4b3eda4f0f4f2c1bc387fed88fcb))
* **deps:** update sury to 11.0.0-rc.2 to fix unreachable union constructors ([fa5744f](https://github.com/ReventlessDev/reventless-core/commit/fa5744fed8de975e2f14725c856c6e5ce7d04a74))


# 3.0.0-alpha.317 (2026-08-20)

### Bug Fixes

* **aws:** stamp union member types on the deployed projection path ([140251a](https://github.com/ReventlessDev/reventless-core/commit/140251ac7c18f484be32e8683a725f6fac2b9519))


# 3.0.0-alpha.316 (2026-08-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.315 (2026-08-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.314 (2026-08-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.313 (2026-08-20)

### Features

* **api:** emit a tagged-union state field as a GraphQL union ([3a380c0](https://github.com/ReventlessDev/reventless-core/commit/3a380c0ab055b87048d90a852ec1664f6aab6b00))


# 3.0.0-alpha.312 (2026-08-19)

### Bug Fixes

* **aws:** build the platform's definition asset from the shared value ([c0e432d](https://github.com/ReventlessDev/reventless-core/commit/c0e432d98d96af3ff4c305b62f658ae102c5d142))


# 3.0.0-alpha.311 (2026-08-19)

### Bug Fixes

* **aws:** decode the plugin definition asset instead of casting it ([5ac8a75](https://github.com/ReventlessDev/reventless-core/commit/5ac8a758673da63479049ba17658c8f91c5d72c5))


# 3.0.0-alpha.310 (2026-08-18)

### Bug Fixes

* **aws:** normalize the null a table without a sort key resolves to ([8fb15ac](https://github.com/ReventlessDev/reventless-core/commit/8fb15ac066679b6799f4287c2c8d332e2367f599))


# 3.0.0-alpha.309 (2026-08-18)

* feat(core)!: tell the Monitoring seam where a unit's logs live ([6cbd595](https://github.com/ReventlessDev/reventless-core/commit/6cbd595e2474fce3f87b7720a332e82583899bae))
* feat(sury)!: migrate to sury 11.0.0-rc.1 ([2cf8969](https://github.com/ReventlessDev/reventless-core/commit/2cf8969a222ce1b775563668a4126cb20611966c))

### BREAKING CHANGES

* Monitoring.Backend.onProvisioned gained a required
~logLocator argument. An extension that packs its backend against the
module type will not compile until onProvisioned accepts it.
* sury is a direct dependency of the published packages and
its schema and serialization surface changed; consumers must migrate to
sury 11.



# 3.0.0-alpha.308 (2026-08-18)

### Bug Fixes

* **aws:** make the unowned stub callable on the doors that call it ([931aa39](https://github.com/ReventlessDev/reventless-core/commit/931aa3968ae0e29befab7183125ed2453d4765cb))


# 3.0.0-alpha.307 (2026-08-18)

### Bug Fixes

* **api:** make the by-index door answer, and let an elevated caller widen it ([0fe0c6f](https://github.com/ReventlessDev/reventless-core/commit/0fe0c6f8dec6228ecaba39577e28d780b4f79c83))
* **aws:** apply [@owner](https://github.com/owner) on the DynamoDB by-ids and by-index doors ([a6b5afc](https://github.com/ReventlessDev/reventless-core/commit/a6b5afc2923bfa4d3e0b2990367f67e8ffdd8877))
* **aws:** narrow retirement on every DynamoDB door, not only the list ([d6a799b](https://github.com/ReventlessDev/reventless-core/commit/d6a799b287b28e9c1f75e193adbf3f6328a6bf2d))
### Features

* **core:** let a reference name a retired row, and let an elevated caller open one ([9e2623a](https://github.com/ReventlessDev/reventless-core/commit/9e2623a4b22487561607fcc0ca19d51726069ee4))


# 3.0.0-alpha.306 (2026-08-16)

### Bug Fixes

* **aws:** attach the pre-token trigger through both fields Cognito keeps ([6d6e2e9](https://github.com/ReventlessDev/reventless-core/commit/6d6e2e90e1d6cb3defabaab8ae7f3c9d1955a5df))
* **aws:** scope by-key reads to the owner, not only lists ([8232fd4](https://github.com/ReventlessDev/reventless-core/commit/8232fd4c09c1098c7265e4a17882ee44884f3bec))
* **core:** stamp the owner from each DCB slice's own command schema ([6edbdf4](https://github.com/ReventlessDev/reventless-core/commit/6edbdf4680f2535597c3b560215aa514ceed27eb))


# 3.0.0-alpha.305 (2026-08-16)

### Bug Fixes

* **aws:** move the EventCollector's queue-URL maps out of the environment ([31172cb](https://github.com/ReventlessDev/reventless-core/commit/31172cb793d267729f201794ff785f9f982315fa))


# 3.0.0-alpha.304 (2026-08-16)

### Bug Fixes

* **aws:** ship the DCB slice registry in the archive, not the environment ([3cda4cb](https://github.com/ReventlessDev/reventless-core/commit/3cda4cb780848598a436ab8e80843cf15a4d22b6))


# 3.0.0-alpha.303 (2026-08-16)

### Features

* **core:** exclude retired rows from reads a caller may not widen ([662f31a](https://github.com/ReventlessDev/reventless-core/commit/662f31abb717bda5154199d349da6dcf8e2d3e78))
* **core:** let [@retired](https://github.com/retired) name a lifecycle state, not only a boolean ([6bb346b](https://github.com/ReventlessDev/reventless-core/commit/6bb346b4f6a5f33826fc24537953482a76067177))
* **core:** mark the state that retires a row, and allow more than one ([cb1461f](https://github.com/ReventlessDev/reventless-core/commit/cb1461f024d3ca3b53fd9c8b010a054e3fcc4555))
* **core:** withhold a retired row's payload from the live channel ([82c62db](https://github.com/ReventlessDev/reventless-core/commit/82c62db00b87f7135378496e36601b544d4d2b62))


# 3.0.0-alpha.302 (2026-08-15)

### Bug Fixes

* **aws:** let a stream resource answer for its own stream ([4617773](https://github.com/ReventlessDev/reventless-core/commit/461777349f10ebc83085d59907bac5b5537429ed))
### Features

* **aws:** serve one baked manifest per journey ([16d6307](https://github.com/ReventlessDev/reventless-core/commit/16d63071f059cf1fc7025f9be9206dda51f71053))


# 3.0.0-alpha.301 (2026-08-15)

### Bug Fixes

* **aws:** ask Cognito about a caller by the name it knows them by ([265f436](https://github.com/ReventlessDev/reventless-core/commit/265f4361f9695a12d1dcc055b256ec72174d428e))
### Features

* **core:** curate the pages a shell builds across a plugin's views ([589835a](https://github.com/ReventlessDev/reventless-core/commit/589835a1ad428c5e2dea8bf6e4c64e49d2f67e0d))


# 3.0.0-alpha.300 (2026-08-14)

### Features

* **core:** one contract for which refusal a platform gave ([7705c13](https://github.com/ReventlessDev/reventless-core/commit/7705c13ec63f41a3a659bc98cfb45b880fd5b222))


# 3.0.0-alpha.299 (2026-08-14)

### Features

* **aws:** refuse to push an AppSync schema that cannot be gated ([18e9279](https://github.com/ReventlessDev/reventless-core/commit/18e92793b1b42b4b94dc61e9e285918c67e62e8a))


# 3.0.0-alpha.298 (2026-08-14)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.297 (2026-08-14)

### Bug Fixes

* **aws:** sweep undirectived fields at the schema assembly choke point ([f0ed736](https://github.com/ReventlessDev/reventless-core/commit/f0ed7369ec4dddfb697a3c93115b12f310a491b0))


# 3.0.0-alpha.296 (2026-08-14)

### Features

* **aws:** give every field and type an explicit Cognito directive ([37c1063](https://github.com/ReventlessDev/reventless-core/commit/37c1063560aaa6ee200e74d58b9de4d6881441fd))


# 3.0.0-alpha.295 (2026-08-14)

### Bug Fixes

* **aws:** enforce Cognito group gates that AppSync was silently ignoring ([1392638](https://github.com/ReventlessDev/reventless-core/commit/13926388c097500606f75c387630a19ee1a3aa71))


# 3.0.0-alpha.294 (2026-08-14)

### Bug Fixes

* **aws:** provision the active-role write door outside the host-UI branch ([2ffc121](https://github.com/ReventlessDev/reventless-core/commit/2ffc12198dfedd151c298add42fbb9bb0dc95ca6))
### Features

* **aws:** prove the pre-token-generation trigger before attaching it to a pool ([6e981a4](https://github.com/ReventlessDev/reventless-core/commit/6e981a4f6b4089a140cd7dda7df00177b98d4a65))


# 3.0.0-alpha.293 (2026-08-13)

### Features

* **aws:** narrow the token to the role a caller chose to act as ([194332f](https://github.com/ReventlessDev/reventless-core/commit/194332fa0af8e13417f72d57904e2ed469747dde))


# 3.0.0-alpha.292 (2026-08-13)

### Bug Fixes

* **aws:** re-detect once the Lambda that answers the handshake is up ([597e174](https://github.com/ReventlessDev/reventless-core/commit/597e174059e25461d66db35118c933d2ffce7e1f))
* **aws:** retain offloaded plugin structures so refs cannot dangle ([120a1a7](https://github.com/ReventlessDev/reventless-core/commit/120a1a7228087dd79f8bcfdd2fddc7b6dbdaf296))


# 3.0.0-alpha.291 (2026-08-13)

### Features

* **aws:** bake the component manifest after every plugin stack is up ([2fff09a](https://github.com/ReventlessDev/reventless-core/commit/2fff09aa32b77cc8e33a65414c58c12026ca009e))


# 3.0.0-alpha.290 (2026-08-13)

### Bug Fixes

* **aws:** move past a version number that already names other content ([bffba4f](https://github.com/ReventlessDev/reventless-core/commit/bffba4f15eff4a9c30bbf2e28484bb549b865cfc))


# 3.0.0-alpha.288 (2026-08-12)

### Bug Fixes

* **aws:** carry the elevated groups into every Lambda ([ced4d92](https://github.com/ReventlessDev/reventless-core/commit/ced4d9211c3cebe70702757ab331c8a1fa773fca))


# 3.0.0-alpha.287 (2026-08-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.286 (2026-08-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.285 (2026-08-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.284 (2026-08-12)

### Features

* **platform:** bake a curated component manifest as a static asset ([4f30265](https://github.com/ReventlessDev/reventless-core/commit/4f30265a51fc2c59e69afd8074cf1b2534c06378))
* **queries:** narrow owner-bearing reads to the caller ([ba9cc3d](https://github.com/ReventlessDev/reventless-core/commit/ba9cc3d58d7914a9e4827bda90a704a74b1b82dd))
* **spec:** let the environment name the groups exempt from owner scoping ([2de5c51](https://github.com/ReventlessDev/reventless-core/commit/2de5c5118347a46998f9ab603308fca09addf00b))


# 3.0.0-alpha.283 (2026-08-11)

### Bug Fixes

* **api:** one id contract across the read-side query doors ([c52fac2](https://github.com/ReventlessDev/reventless-core/commit/c52fac2bee87b3dd1fa33b4970a74f3cd3866280))
### Features

* **api:** infer a queryable's key field and publish its provenance ([c835a42](https://github.com/ReventlessDev/reventless-core/commit/c835a42a0da07cdc4a3f010212e1f340a4a0ca27))


# 3.0.0-alpha.282 (2026-08-10)

### Bug Fixes

* **aws:** load query-interceptor extensions in init, and let it log ([c93612b](https://github.com/ReventlessDev/reventless-core/commit/c93612b3d2208cdc3f1c4b4dbef615b974c5e74a))


# 3.0.0-alpha.281 (2026-08-10)

### Features

* **admin:** carry Internal queryables on their own manifest field ([f5aa03d](https://github.com/ReventlessDev/reventless-core/commit/f5aa03d60b0b2554d116fe9b3784d30f2c4ef356))


# 3.0.0-alpha.280 (2026-08-10)

### Bug Fixes

* **aws:** keep the interceptor data source out of an option ([d908126](https://github.com/ReventlessDev/reventless-core/commit/d90812626d64b5c408c8185ac58a63db448e4082))


# 3.0.0-alpha.279 (2026-08-10)

### Bug Fixes

* **aws:** load runtime extensions in the query interceptor, not just in entry shells ([d686407](https://github.com/ReventlessDev/reventless-core/commit/d686407239136c7370f5200c45b462109f94fdbe))
* **aws:** stop an unknown view table from deleting the collector's ESMs ([569e0b9](https://github.com/ReventlessDev/reventless-core/commit/569e0b9c86adca4286d82286ca58e096e62ffee5))
### Features

* **aws:** admit non-read-model tables to the state-topic relay ([9f7084f](https://github.com/ReventlessDev/reventless-core/commit/9f7084f4eb4040cafaead1c27044ae99e703dd97))
* **aws:** route every top-level Query field through the interceptor, not only the generated ones ([db709a9](https://github.com/ReventlessDev/reventless-core/commit/db709a9bf2f665642b5d48ef4a83e18978e9d9d7))


# 3.0.0-alpha.278 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.277 (2026-08-09)

### Features

* **core,aws:** bundle a runtime extension's companion packages, guard imports at deploy ([e975175](https://github.com/ReventlessDev/reventless-core/commit/e9751758f51582a8e46db362219f725bb5f1bcde))


# 3.0.0-alpha.276 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.275 (2026-08-09)

### Bug Fixes

* **aws:** fire the deploy-time re-detect after the deferred plugin callback ([b373ff1](https://github.com/ReventlessDev/reventless-core/commit/b373ff19cf910328c098ca63d5e52015d070a236))
* **aws:** heal a persisted structure that predates a required list field ([dc4c42c](https://github.com/ReventlessDev/reventless-core/commit/dc4c42cab5a7db538d90edbce6d13b949830aad6))


# 3.0.0-alpha.274 (2026-08-08)

### Bug Fixes

* **aws:** scope a managed log group by project as well as stack ([f3ea01a](https://github.com/ReventlessDev/reventless-core/commit/f3ea01a254465012becf6a27b401f10382439864))


# 3.0.0-alpha.273 (2026-08-08)

### Bug Fixes

* **aws:** create a Lambda's log group before the function that writes to it ([8d1e459](https://github.com/ReventlessDev/reventless-core/commit/8d1e4591127489d2ae8e84e7ade3843a1a859eb6))
* **core:** attribute resources built after a builder's construct returns ([67d6d9c](https://github.com/ReventlessDev/reventless-core/commit/67d6d9c0ff3ff1d38cd9e8ad43a4b86121abf827))
### Features

* **aws:** adopt an existing AppSync log group instead of failing on it ([ebed6c1](https://github.com/ReventlessDev/reventless-core/commit/ebed6c1ceb77b8deebff10a9c45715c107861f04))
* **core:** let an extension switch query interception on, and provision it ([4523b10](https://github.com/ReventlessDev/reventless-core/commit/4523b10597f1a028eedccc42391b250b25a6ddd3))


# 3.0.0-alpha.272 (2026-08-08)

### Bug Fixes

* **aws:** ship the admin structure as a code asset, not an env var ([93bc8a4](https://github.com/ReventlessDev/reventless-core/commit/93bc8a4891b54efeb13b99845a96f990dea6d41c))


# 3.0.0-alpha.271 (2026-08-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.270 (2026-08-08)

### Features

* **core,aws,local:** add the RuntimeExtension cold-start seam ([143e30e](https://github.com/ReventlessDev/reventless-core/commit/143e30eeded6232ce7f0fcc18328939b2917bb31))


# 3.0.0-alpha.269 (2026-08-07)

### Features

* **core,aws:** add the EventLogProvisioning seam for out-of-tree consumers ([82477b3](https://github.com/ReventlessDev/reventless-core/commit/82477b38c1ef90fbe3a6f4a114a9798770329470))


# 3.0.0-alpha.268 (2026-08-05)

### Features

* **local,aws:** carry the changed row in the live-update descriptor ([9272e2e](https://github.com/ReventlessDev/reventless-core/commit/9272e2e18e9e1d740f9a2c5aa83eccbcb41feff7))
* **local:** scoped seed:reset for the local platform ([a4dd003](https://github.com/ReventlessDev/reventless-core/commit/a4dd0033b7d01be23be91bac3f01d38ebeab7d45))


# 3.0.0-alpha.267 (2026-08-04)

### Features

* **admin:** serve the complete plugin structure to developer tooling ([e99cda0](https://github.com/ReventlessDev/reventless-core/commit/e99cda02a2f862b36bcfdb018a0fb34bb7426a2b))


# 3.0.0-alpha.266 (2026-08-04)

### Features

* **geocoding:** serve geocoding through the platform GraphQL API (D9 half 2) ([914d3c0](https://github.com/ReventlessDev/reventless-core/commit/914d3c0a99a1b67ffb89e2b8259dd30f67ff9bae))


# 3.0.0-alpha.265 (2026-08-04)

### Bug Fixes

* **aws:** make a slice's TODO backlog survive, and actually sweep it ([f35dcbd](https://github.com/ReventlessDev/reventless-core/commit/f35dcbd86374124106c2d1e48d29c6f41fdbec2c))
### Features

* **outbound:** hand translate its geocoder instead of making it fetch one ([fb18312](https://github.com/ReventlessDev/reventless-core/commit/fb1831216b37c9562868c46e1a09054e69418c67))


# 3.0.0-alpha.264 (2026-08-03)

### Bug Fixes

* **aws:** give slice command publishes a queue they can actually reach ([42fdb55](https://github.com/ReventlessDev/reventless-core/commit/42fdb55b751a197d586c49e3615ce12ffea42046))


# 3.0.0-alpha.263 (2026-08-03)

### Bug Fixes

* **aws:** make the slice callback protocol one declaration, not three ([d49e543](https://github.com/ReventlessDev/reventless-core/commit/d49e543f4715c955c75cec8bd691ee0927b7e2f4))


# 3.0.0-alpha.262 (2026-08-03)

### Bug Fixes

* **aws:** key the shared automation channel's DCB topic by convention ([fe473d5](https://github.com/ReventlessDev/reventless-core/commit/fe473d561343f39bc1d05a2afaa902459142bbd0))


# 3.0.0-alpha.261 (2026-08-03)

### Features

* **aws:** let an outbound slice read an aggregate at runtime ([24585f8](https://github.com/ReventlessDev/reventless-core/commit/24585f869c15a07910434632d76d8c8d8058042b))


# 3.0.0-alpha.260 (2026-08-03)

### Bug Fixes

* **aws:** a dimensioned DCB metric cannot carry a default value ([0c105e7](https://github.com/ReventlessDev/reventless-core/commit/0c105e7b7156ed64b923cc75731e3bc49a30bcbd))
### Features

* **aws:** let a deployment hand its plugins a geocoder ([143bf41](https://github.com/ReventlessDev/reventless-core/commit/143bf4137765362ce07dd42db0f4a57057da9f13))
* **outbound:** let an outbound slice read an aggregate, and geocode addresses with it ([867e63e](https://github.com/ReventlessDev/reventless-core/commit/867e63e774ebc8b78b2b19c78645c8a12a8d06f6))
* **platform:** let a deployment choose what the host shell does ([ae0aec3](https://github.com/ReventlessDev/reventless-core/commit/ae0aec33dcf641f02187e8d6a3f3594c506820b6))


# 3.0.0-alpha.259 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.258 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.257 (2026-08-02)

### Features

* **aws:** activate [@offload](https://github.com/offload) for plugin payloads across platform + plugin stacks ([3d9e91c](https://github.com/ReventlessDev/reventless-core/commit/3d9e91c382504f9bbb71e653dd96c503ec25a566))
* **aws:** S3 GetObject->string binding + structure offload resolver ([1274bcc](https://github.com/ReventlessDev/reventless-core/commit/1274bcce29f8a1b70db362a10585c508710e7b56))


# 3.0.0-alpha.256 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.255 (2026-08-02)

### Bug Fixes

* **aws:** apply tier LOG_LEVEL + managed log groups to bespoke Lambda builders ([8814627](https://github.com/ReventlessDev/reventless-core/commit/8814627a200199616f407f4011d4e0b0e1895397))


# 3.0.0-alpha.254 (2026-08-02)

### Features

* **aws,core,doc:** environment-tiered CloudWatch log retention and levels ([8032023](https://github.com/ReventlessDev/reventless-core/commit/803202305a7d352484b8df5e58df03c92ca58b5f))
* **aws,core,spec,seed-aws:** expire uploads nobody committed a reference to ([f63e84c](https://github.com/ReventlessDev/reventless-core/commit/f63e84c1a11cc350b799a6f69a2e7427cf1ea6e9))


# 3.0.0-alpha.253 (2026-08-01)

* feat(aws,core,spec)!: qualify store prefixes by plugin and refuse name collisions ([da39405](https://github.com/ReventlessDev/reventless-core/commit/da394059d9f8f981bf7adc79e2c1ce2b429e0267))
* feat(core,aws)!: name task buckets for their plugin and task ([05203cb](https://github.com/ReventlessDev/reventless-core/commit/05203cb3b0b019401a6f32cf78109f397b6799d5))

### BREAKING CHANGES

* objects minted under the old bare prefix are orphaned and their
refs unresolvable. The migration is `seed:reset` for the owning plugin, then
re-seed. Legacy-prefix grandfathering was considered and deliberately dropped —
it would have added a permanent prefix SET across the deploy argument, both store
configs, the presign IAM fan-out, the release scope check and the stack output,
to spare a disposable stack one wipe.
* a bucket name change is a replace. TaskBucket_S3 now sets
forceDestroy on disposable stacks (Util_StoreLayout.protectionFor), so pr-*
stacks recreate cleanly; protected stacks must have the task bucket drained by
hand before the first deploy after this, or the replace fails BucketNotEmpty.



# 3.0.0-alpha.252 (2026-08-01)

### Bug Fixes

* **aws:** let a dead letter be seen ([e64949b](https://github.com/ReventlessDev/reventless-core/commit/e64949bb3f4965cb8e6fc7a2f04971290ebe43bf))
* **aws:** let the Function URL own CORS on the upload and geocoder services ([19d4b7f](https://github.com/ReventlessDev/reventless-core/commit/19d4b7f26f0925b7c659a1b37555e952bb7c7f46))
### Features

* **upload:** add the release half of the upload contract via the domain API ([448f887](https://github.com/ReventlessDev/reventless-core/commit/448f88714a5875be420f794a08d482fcf4ba8404))


# 3.0.0-alpha.251 (2026-08-01)

### Bug Fixes

* **core:** drain the inbound audit log per request, not wholesale ([e18d4ec](https://github.com/ReventlessDev/reventless-core/commit/e18d4ec4b7ffb38a9e2bd3594d39a07e2ee91851))


# 3.0.0-alpha.250 (2026-08-01)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.249 (2026-07-31)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.248 (2026-07-30)

### Bug Fixes

* **aws:** name the presign CORS headers so authorized uploads pass preflight ([1034a4a](https://github.com/ReventlessDev/reventless-core/commit/1034a4ab82a5c3017daf5aaec0b789eb3dc2c0e1))


# 3.0.0-alpha.247 (2026-07-30)

### Bug Fixes

* **aws:** resolve the host-shell bundle from the project that pins it ([8e12fb7](https://github.com/ReventlessDev/reventless-core/commit/8e12fb762795184086080b131397a111a0e75f03))


# 3.0.0-alpha.246 (2026-07-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.245 (2026-07-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.244 (2026-07-30)

### Bug Fixes

* **aws:** point the per-side-effect arm at the compiled event-collector builder ([0aaef40](https://github.com/ReventlessDev/reventless-core/commit/0aaef403a844c36c8d13038e3695c182c5b27745))
* **core,aws:** provision the side-effect handler Lambda, which never existed ([d07311e](https://github.com/ReventlessDev/reventless-core/commit/d07311e0cfc368e9b3d51596e775a58b55a2fc0e))


# 3.0.0-alpha.243 (2026-07-29)

### Bug Fixes

* **aws:** call the AppSync operations that exist, not the resource's names ([777c8ff](https://github.com/ReventlessDev/reventless-core/commit/777c8ff7e3641b4e7d2228b332f62c14fe690a42))


# 3.0.0-alpha.242 (2026-07-29)

### Bug Fixes

* **platform:** export the bucket's physical name, not the layout's ([43b8ba4](https://github.com/ReventlessDev/reventless-core/commit/43b8ba4f04499c918c7c16921962ad640ea20198))
### Features

* **platform:** fail a plugin deploy that needs a store the platform lacks ([8f2b6e6](https://github.com/ReventlessDev/reventless-core/commit/8f2b6e6ca8ea472c70bee40e57c959a64f2a7b4e))


# 3.0.0-alpha.241 (2026-07-29)

### Features

* **platform:** serve and publish declared object stores without a host UI ([9cc4700](https://github.com/ReventlessDev/reventless-core/commit/9cc4700dc96f05e3d35fbc912a4c7be7a5531337))


# 3.0.0-alpha.240 (2026-07-28)

### Features

* **platform:** provision object stores from the fields that declare them ([b5e2a1e](https://github.com/ReventlessDev/reventless-core/commit/b5e2a1ec88099941c113e4963f9c4b346b96b0d6))


# 3.0.0-alpha.239 (2026-07-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.238 (2026-07-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.237 (2026-07-28)

### Features

* **aws:** provision platform capabilities through framework helpers ([5f87c57](https://github.com/ReventlessDev/reventless-core/commit/5f87c57c7c117dccb44c88d6132e5270e8707bc2))
* **events:** client-publishable /client namespace + local Events transport ([af98ce0](https://github.com/ReventlessDev/reventless-core/commit/af98ce07fb495bc629fcf3dc4f8383a9e0f2890d))


# 3.0.0-alpha.236 (2026-07-27)

### Bug Fixes

* **aws:** deploy AllAutomationSlices via DCB-eventlog finalizer ([d88ff1a](https://github.com/ReventlessDev/reventless-core/commit/d88ff1aac3a67881f5653c48bfd441878e822945))


# 3.0.0-alpha.235 (2026-07-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.234 (2026-07-27)

### Bug Fixes

* **aws:** thread InboundTranslationSlice audit table name without option<Output> ([8b2368a](https://github.com/ReventlessDev/reventless-core/commit/8b2368a17e49746beacc0855fd5c655517bfd41a))


# 3.0.0-alpha.233 (2026-07-27)

### Bug Fixes

* **aws:** grant DCB command Lambda write access to InboundTranslationSlice audit tables ([2c445fa](https://github.com/ReventlessDev/reventless-core/commit/2c445faf9692573d0eab2f0d4a456e8c5d723b41))
* refactor(aws)!: convert remaining Group-1 entry points to typed-core/thin-shell; fix Counter publish + EP stub wiring ([d7f1aeb](https://github.com/ReventlessDev/reventless-core/commit/d7f1aeb90cfc122106ccc3ffa522911fba5db2de))

### BREAKING CHANGES

* reventless-postgres QueryEnginePostgres.Make no longer
exposes the dead deploy-time `make` (queryEngineMaker); its Pulumi.Output
wrap was the last @pulumi/pulumi import in the PgQueryResolver Lambda's
cold-start graph. Pure helpers now alias QueryDbStorage_Postgres_Ops.



# 3.0.0-alpha.232 (2026-07-27)

### Bug Fixes

* **aws:** keep InboundTranslationSlice runtime path out of the Pulumi graph ([9166cff](https://github.com/ReventlessDev/reventless-core/commit/9166cff85939012d12e44835e2eb79a88fd1b66a))


# 3.0.0-alpha.231 (2026-07-27)

### Bug Fixes

* **aws:** route InboundTranslationSlice mutations in the deployed DCB Lambda ([feb129c](https://github.com/ReventlessDev/reventless-core/commit/feb129caf291395e7d35bb953030a1e3efa06e1a))


# 3.0.0-alpha.230 (2026-07-27)

### Bug Fixes

* **aws:** convert AWS Location geocoder to a compiled EntryPoint Lambda ([6bf9b7c](https://github.com/ReventlessDev/reventless-core/commit/6bf9b7c6b230857d8dda730fa08c3d0090081c96))
* **aws:** convert upload presign to a compiled EntryPoint Lambda ([39134f2](https://github.com/ReventlessDev/reventless-core/commit/39134f2f8e8236f043aae6ef410fa719624e625e))


# 3.0.0-alpha.229 (2026-07-26)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.228 (2026-07-26)

### Features

* **auto-ui:** write ui-hints.json from the host-ui AWS deploy ([cbb334c](https://github.com/ReventlessDev/reventless-core/commit/cbb334c5bc574d7be56746100bae93457a8831ce)), closes [#1](https://github.com/ReventlessDev/reventless-core/issues/1)
* **aws:** geocoder + upload presign Lambda Function URL services ([be43179](https://github.com/ReventlessDev/reventless-core/commit/be4317972e781dbe3c378f21a28975d1ac8b9add))
* **aws:** presign service returns the object URL as storageRef ([ec551e6](https://github.com/ReventlessDev/reventless-core/commit/ec551e69cfa82c0fa80122ebe122f827ddf280ec))
* **dcb:** emit decision-model cache hit/miss + delta metrics ([967fb7f](https://github.com/ReventlessDev/reventless-core/commit/967fb7fb42f00d22b9dd6f6261e2f5308a6e9516))
* **platform:** serve a private bucket to the UI under a same-origin prefix ([793c8b2](https://github.com/ReventlessDev/reventless-core/commit/793c8b25e13969b42ce331c698bad473be4c0c88))


# 3.0.0-alpha.227 (2026-07-24)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.226 (2026-07-23)

### Bug Fixes

* **aws:** round-trip the DynamoDB Scan cursor in full-list connections ([0e21008](https://github.com/ReventlessDev/reventless-core/commit/0e2100860767a153a5c2f50a88fd6b501787c7f4))


# 3.0.0-alpha.225 (2026-07-22)

### Bug Fixes

* **aws:** keep an empty DCB tag value from breaking the append ([1c0ab40](https://github.com/ReventlessDev/reventless-core/commit/1c0ab40f25b596702a81f42686d77c5e423e9b44))
* **aws:** key the disconnect schedule's rule name to the stack, not the Lambda ([05aebcf](https://github.com/ReventlessDev/reventless-core/commit/05aebcfacac34fd9c7cb42f353ee91e20066067e))
* **aws:** tag every taggable resource the framework still left bare ([d4f7a90](https://github.com/ReventlessDev/reventless-core/commit/d4f7a908bcaf686ff59a85e300efac4e5e6199df))


# 3.0.0-alpha.224 (2026-07-22)

### Bug Fixes

* **aws:** register the QueuePolicy -> Queue dependency so destroys order correctly ([81cf2b3](https://github.com/ReventlessDev/reventless-core/commit/81cf2b3198fea7ad280817d2414102089ba0f13d))
* **aws:** scope the CommandTopic queue policy's EventBridge send grant ([2f5f148](https://github.com/ReventlessDev/reventless-core/commit/2f5f148f4d73b2997633207f071c8d055960cc75))


# 3.0.0-alpha.223 (2026-07-22)

* refactor!: retire the stale "Admin" vocabulary for platform-owned resources ([2770bd9](https://github.com/ReventlessDev/reventless-core/commit/2770bd96f309142bdfc65b9f36bd1a3ef60641bd))

### BREAKING CHANGES

* platform-owned resources are renamed Admin* -> Platform*
(PlatformDcbEventLog, PlatformDcbCmdTopic, PlatformEventColl). This replaces
a DynamoDB table, an SQS queue and an SNS topic — wipe and redeploy rather
than migrate. Both alpha AdminDcbEventLog tables held 0 items at the time of
the rename. MCP resource URI templates change from Admin/<field>/{id} to
Platform/<field>/{id}; MCP tool names are unaffected.



# 3.0.0-alpha.222 (2026-07-22)

* refactor!: retire the stale "core" vocabulary for platform things ([34e7480](https://github.com/ReventlessDev/reventless-core/commit/34e7480992bd58906a250b0a1ce6ff2c5ba45260))

### BREAKING CHANGES

* the built-in extension point is renamed Core.Plugin ->
Platform.Plugin. This replaces the CorePluginExtPointCmdTopic SQS queue
with PlatformPluginExtPointCmdTopic (a replacement, not an update) and
breaks every already-deployed plugin's connection until redeployed.
Wipe the alpha stack and redeploy fresh rather than migrating.

Build clean; 1349 tests green (interop 50, core 518, local 501, aws 280).



# 3.0.0-alpha.221 (2026-07-22)

### Features

* **aws:** give deployed resources a complete attribution tag schema ([f931a44](https://github.com/ReventlessDev/reventless-core/commit/f931a44ab311a4aff1cd73939b42e7e5221621c9))
* **aws:** resolve plugin at deploy time for aggregate/DCB dispatch ([4d81320](https://github.com/ReventlessDev/reventless-core/commit/4d813200d77362791263357490aa31f63eac1879))
* **aws:** unify the deployed entry-point dispatch boundary; add latency fields ([ad7b3f6](https://github.com/ReventlessDev/reventless-core/commit/ad7b3f60e7b2b2213677732bbf13f486043075ef))
* **core:** attribute piece resources to the component that owns them ([2ddd91a](https://github.com/ReventlessDev/reventless-core/commit/2ddd91ae1a5394257dec4b9b6e5021d5aa6e7f63))
* **core:** attribute shared substrate to the plugin that owns it ([a440d4f](https://github.com/ReventlessDev/reventless-core/commit/a440d4f827dfab9e2e9a763ffd9fc40240852e09))


# 3.0.0-alpha.220 (2026-07-21)

### Bug Fixes

* **aws:** declare output-only props on the retrying SourceApiAssociation ([5e1cdcc](https://github.com/ReventlessDev/reventless-core/commit/5e1cdcc8612d717649afa520285f854060d1e276))


# 3.0.0-alpha.219 (2026-07-21)

### Features

* **aws:** retrying SourceApiAssociation provider for concurrent merged-API deploys ([446a8fe](https://github.com/ReventlessDev/reventless-core/commit/446a8fe77ae9ad94a46eb58ec746f56130974f8e))
* **core:** populate pluginName + route MCP dispatch through shared helper ([06ec4f9](https://github.com/ReventlessDev/reventless-core/commit/06ec4f98b2dc23a8ef547a754d140e48268ee183))


# 3.0.0-alpha.218 (2026-07-20)

### Features

* **core:** annotate comp + causationId at the dispatch boundary ([ef6d56d](https://github.com/ReventlessDev/reventless-core/commit/ef6d56d0104dbdb21b7cfbb8f3b2b1ead9787595))


# 3.0.0-alpha.217 (2026-07-19)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.216 (2026-07-17)

### Bug Fixes

* **plugin:** scale heartbeat disconnect grace and enforce single-source interval ([7ba8fb7](https://github.com/ReventlessDev/reventless-core/commit/7ba8fb7bfbe023aba7b538329d2489f939b7fcea))


# 3.0.0-alpha.215 (2026-07-17)

### Features

* **runtime:** platform-supplied EP/task pod runtime floors ([37544d0](https://github.com/ReventlessDev/reventless-core/commit/37544d029d278bbcae6eeb0f583da07d6ce70f04))


# 3.0.0-alpha.214 (2026-07-16)

### Features

* **aws:** consume per-component runtime hints; fold into shared command Lambdas ([7ba2485](https://github.com/ReventlessDev/reventless-core/commit/7ba248579f2472f2fc847b26033927199353f3e6))


# 3.0.0-alpha.213 (2026-07-15)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.212 (2026-07-14)

### Bug Fixes

* **aws:** create EC publishToAggregates SendMessage grants — cross-plugin extension→DCB publishes no longer AccessDenied ([c2126df](https://github.com/ReventlessDev/reventless-core/commit/c2126df0b9af4a79a980f2668ffc18a7760ef4c3))
* **aws:** create heartbeat SendMessage grant at top level; document the pulumi.all side-channel gotcha ([6ffa06a](https://github.com/ReventlessDev/reventless-core/commit/6ffa06ac87070af4027ba5753ac7c2cb216a76d0))
* **aws:** filter Internal read models from Platform_ComponentDefinitions ([fda1a81](https://github.com/ReventlessDev/reventless-core/commit/fda1a81f420f64bf4bdf3c988f84829719ffc0d1))
### Features

* **core:** thread ~comp through Projection.handleAction for attributed action logging ([fa32d93](https://github.com/ReventlessDev/reventless-core/commit/fa32d93dedabea1b1f655f01a4ea769a5908b143))
* surface masked GraphQL resolver errors server-side (local + AWS) ([b3bca51](https://github.com/ReventlessDev/reventless-core/commit/b3bca51b539e40c604b3db338d570de6215ea837))


# 3.0.0-alpha.211 (2026-07-14)

### Features

* **local:** plugin=subgraph composition — per-plugin subschemas merged at start (Phase 6, plan complete) ([40f44c5](https://github.com/ReventlessDev/reventless-core/commit/40f44c5c6aa32fbbd64f362841cf41ba4e2fc2e0))


# 3.0.0-alpha.210 (2026-07-14)

### Features

* **api:** merge-path codegen — stitchStandalone subgraph SDL + [@canonical](https://github.com/canonical) stamping (Phase 2) ([02ae93b](https://github.com/ReventlessDev/reventless-core/commit/02ae93b1c84a116ae47fb656cab17858a5df2c97))
* **aws:** merged-API platform stack — merged APIs + admin canonical source behind mergedApi flag (Phase 3) ([9dd7629](https://github.com/ReventlessDev/reventless-core/commit/9dd7629332736d7aeab5e07a356ebc701f06b416))
* **aws:** merged-API plugin stack — own source API + association behind mergedApi flag (Phase 4) ([f6b6eb7](https://github.com/ReventlessDev/reventless-core/commit/f6b6eb7999e50391144eb5105f958a260f202011))


# 3.0.0-alpha.209 (2026-07-13)

### Bug Fixes

* **admin:** resolve ApiSchemaPush cmd-topic URL via switch, not option<Output> ([de6c7b3](https://github.com/ReventlessDev/reventless-core/commit/de6c7b39be732d7def8667004e80fa78c31b7772)), closes [#11](https://github.com/ReventlessDev/reventless-core/issues/11)
* **admin:** unique + SQS-safe msgId for RecordApiFragmentPush write-back ([af122fa](https://github.com/ReventlessDev/reventless-core/commit/af122fa37c4a337e1cd5b8eccc0d0c4d069403a1)), closes [#12](https://github.com/ReventlessDev/reventless-core/issues/12)


# 3.0.0-alpha.208 (2026-07-13)

### Bug Fixes

* **admin:** materialise ApiSchemaPush Source.Id at runtime (part 2) ([e64eeae](https://github.com/ReventlessDev/reventless-core/commit/e64eeae9fd08c03dcadf600aac733840790772e4)), closes [#9](https://github.com/ReventlessDev/reventless-core/issues/9) [#10](https://github.com/ReventlessDev/reventless-core/issues/10)


# 3.0.0-alpha.207 (2026-07-13)

### Bug Fixes

* **admin:** materialise ApiSchemaPush SideEffect Source at runtime ([57a61d9](https://github.com/ReventlessDev/reventless-core/commit/57a61d98fa11dfe3de188cc299c89abdeea41457))


# 3.0.0-alpha.206 (2026-07-13)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.205 (2026-07-13)

### Bug Fixes

* **admin:** type-level [@aws](https://github.com/aws)_iam on Platform_ApiFragmentEntry for the SigV4 waiter (deploy [#7](https://github.com/ReventlessDev/reventless-core/issues/7)) ([927a93b](https://github.com/ReventlessDev/reventless-core/commit/927a93b550f9f3f56dca93810cafa9575663a0e9))


# 3.0.0-alpha.204 (2026-07-13)

### Bug Fixes

* **admin:** skip over-long Source-C subscriptions on the ApiFragmentRegistry aggregate (deploy [#6](https://github.com/ReventlessDev/reventless-core/issues/6)) ([0977120](https://github.com/ReventlessDev/reventless-core/commit/0977120d5c6cb2331d9384747d136fe99855690e))


# 3.0.0-alpha.203 (2026-07-13)

### Bug Fixes

* **admin:** orphan resolvers on the ApiFragmentRegistry aggregate deploy (deploy [#5](https://github.com/ReventlessDev/reventless-core/issues/5)) ([9572344](https://github.com/ReventlessDev/reventless-core/commit/95723443bad8ae8143ceaea209827ee5bd4d0ae5)), closes [#2](https://github.com/ReventlessDev/reventless-core/issues/2)


# 3.0.0-alpha.202 (2026-07-13)

### Features

* **admin:** ApiFragmentRegistry slice→singleton-aggregate + reactive schema-push SideEffect ([cf70903](https://github.com/ReventlessDev/reventless-core/commit/cf709033f0d822248ebbcfe3fe6b4019b3c1e8a0)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)


# 3.0.0-alpha.201 (2026-07-13)

### Bug Fixes

* **api:** dual-auth arg-less IAM fields — extractLeadingName dropped the trailing colon ([ea34da2](https://github.com/ReventlessDev/reventless-core/commit/ea34da229164db63988ad035138c17ba9134ac55))


# 3.0.0-alpha.200 (2026-07-12)

### Bug Fixes

* **admin:** fix admin-DCB-on-AWS deploy — Output-in-option corruption + orphan resolvers ([edde07d](https://github.com/ReventlessDev/reventless-core/commit/edde07d1d7a89a47a7496d46fbf83fbadffa74a9))


# 3.0.0-alpha.199 (2026-07-12)

### Bug Fixes

* **deploy:** gate admin status-query resolvers on the schema push ([2634694](https://github.com/ReventlessDev/reventless-core/commit/2634694b3a122bc1db44d129769f5442e124d9b7))


# 3.0.0-alpha.198 (2026-07-12)

### Features

* **admin:** event-source the API fragment registry as admin DCB slices (Phase 2b) ([3fc40d2](https://github.com/ReventlessDev/reventless-core/commit/3fc40d247c54bf66ed84d625959f08299aa04a98))
* **admin:** event-source the UI fragment registry as admin DCB slices ([711581e](https://github.com/ReventlessDev/reventless-core/commit/711581e77c626e7d0fc35db8ec351f62a70bd8f2))
* **admin:** expose the API fragment registry as system-callable mutations (Phase 2d) ([8b1ec49](https://github.com/ReventlessDev/reventless-core/commit/8b1ec49813e67f303bc86d60470c9b95d2a8408e))
* **admin:** react to ApiFragment* events with a schema single writer (Phase 2e) ([59f9e46](https://github.com/ReventlessDev/reventless-core/commit/59f9e46c154d8ca2a34537974722014fc279de3e))
* **admin:** retire the Plugin-aggregate UI-fragment path in favour of the registry slices ([1dbc708](https://github.com/ReventlessDev/reventless-core/commit/1dbc708e7439b34ff970cc3d963d7835a8c6fd48))
* **admin:** serve Platform_UIFragments from the new UiFragmentRegistry slices ([7a47533](https://github.com/ReventlessDev/reventless-core/commit/7a47533acc95977fbeeb6375e94449056b655abc))
* **api:** neutralize core-emitted SDL — [@aws](https://github.com/aws)_subscribe moves to the AWS adapter (Phase 2a) ([9b27ec8](https://github.com/ReventlessDev/reventless-core/commit/9b27ec8f6ab2b7453b1c50b9891e89781ec3b31a))
* **deploy:** deregister API fragments on plugin-stack destroy (Phase 3 tail) ([4a10614](https://github.com/ReventlessDev/reventless-core/commit/4a10614e785359ca4c8021da9813c3d485abe9ca))
* **deploy:** register API fragments via the Platform API on staged deploys (Phase 3) ([7ddb045](https://github.com/ReventlessDev/reventless-core/commit/7ddb045392380497494a0109712e7a10008f9207))


# 3.0.0-alpha.197 (2026-07-11)

### Features

* **infra:** add DeployBootstrap seam for generated deploy programs ([f0dc868](https://github.com/ReventlessDev/reventless-core/commit/f0dc8686396d21e7b39667eb0825b2e57fe4dabf))


# 3.0.0-alpha.196 (2026-07-11)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.195 (2026-07-11)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.194 (2026-07-11)

### Features

* **monitoring:** deploy-time Monitoring hook seam for provisioned execution units ([30f1c23](https://github.com/ReventlessDev/reventless-core/commit/30f1c23ba118805dae83af9115341f4aff6db92b))


# 3.0.0-alpha.193 (2026-07-10)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.192 (2026-07-10)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.191 (2026-07-10)

### Bug Fixes

* **plugin-lifecycle:** backfill plugin kind onto existing rows via deploy-time RedetectPlugin ([502dbd6](https://github.com/ReventlessDev/reventless-core/commit/502dbd65d1fdd5b8beae8a7b96df06dcfa32fe3e))


# 3.0.0-alpha.190 (2026-07-10)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.189 (2026-07-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.188 (2026-07-09)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.187 (2026-07-09)

### Bug Fixes

* **reventless-aws:** thread subIdConfig into deployed StateViewSlice projection runtime ([78ebf80](https://github.com/ReventlessDev/reventless-core/commit/78ebf8086406327a6d665d5dcf034630650c6803))


# 3.0.0-alpha.186 (2026-07-08)

### Bug Fixes

* **reventless-core:** composite DCB slices can read back their own events ([4604a91](https://github.com/ReventlessDev/reventless-core/commit/4604a9159fb8bf59b2191ad69fee6613c7f75cd9))


# 3.0.0-alpha.185 (2026-07-08)

### Bug Fixes

* **reventless-aws:** thread partitionTag into deployed DCB command Lambda append ([68f0859](https://github.com/ReventlessDev/reventless-core/commit/68f0859d3d5e44f6217a5dc0d8537cfec3d21194))


# 3.0.0-alpha.184 (2026-07-08)

### Bug Fixes

* **reventless-aws:** exclude internal rows from Platform_Plugins connection scan ([df14af2](https://github.com/ReventlessDev/reventless-core/commit/df14af2cbd70d49062f2afc03418cdbf18d151d6))


# 3.0.0-alpha.183 (2026-07-08)

### Bug Fixes

* **reventless-aws:** stop admin-base schema clobber of split-mode DomainApi ([afce85f](https://github.com/ReventlessDev/reventless-core/commit/afce85fa57474735cea3dcb1c2a151c2d8804f0e))


# 3.0.0-alpha.182 (2026-07-07)

### Bug Fixes

* **reventless-aws:** fence composite-partition DCB slices on one composite key ([e5f2d95](https://github.com/ReventlessDev/reventless-core/commit/e5f2d95652d795e4dea60e28548f96100a997e78))


# 3.0.0-alpha.181 (2026-07-07)

### Bug Fixes

* **reventless-aws:** thread inferred DCB scope into the deployed command handler ([4d8327f](https://github.com/ReventlessDev/reventless-core/commit/4d8327fad8659a1cde8c36098c72392737437af1))


# 3.0.0-alpha.180 (2026-07-07)

### Bug Fixes

* **reventless-aws:** type-level dual-auth + derived query fields for system callers ([91e01f8](https://github.com/ReventlessDev/reventless-core/commit/91e01f82f43f64f07e7eb0a4aaa8cf5dc77a916e))


# 3.0.0-alpha.179 (2026-07-07)

### Bug Fixes

* **reventless-postgres:** keep [@pulumi](https://github.com/pulumi) out of the deployed Lambda runtime graph ([0f363cd](https://github.com/ReventlessDev/reventless-core/commit/0f363cd273590591c8f9353fa38ac8b6072e6c49))


# 3.0.0-alpha.178 (2026-07-06)

### Bug Fixes

* **reventless-aws:** make deployed ESM Lambdas self-contained via layer resolver hook ([3fc768c](https://github.com/ReventlessDev/reventless-core/commit/3fc768cba5ef72fca6e4a706eb855f67ac7f0b30))
### Features

* **reventless-aws:** auth-table pipeline for group-restricted Postgres indexes (B3.2c) ([52be859](https://github.com/ReventlessDev/reventless-core/commit/52be8590ed934a2ffbc898cef381ca4ce50d8cda))
* **reventless-aws:** deploy-time Postgres schema provisioning via in-VPC migration Lambda (A3) ([44c8eee](https://github.com/ReventlessDev/reventless-core/commit/44c8eeebd351e883f2d2e21460108e2963a061ce))
* **reventless-aws:** expose DCB Postgres lock-strategy knob (C2) ([3991862](https://github.com/ReventlessDev/reventless-core/commit/3991862aa50eb939796413236a04deae80a61aa3))
* **reventless-aws:** Postgres read-model live updates via projection Lambda (B3.3) ([ff8fc43](https://github.com/ReventlessDev/reventless-core/commit/ff8fc43049a8fc7134e340a473c2a1665a139140))
* **reventless-aws:** provision the Postgres read path in plugin-stack mode (B3.2) ([719efbc](https://github.com/ReventlessDev/reventless-core/commit/719efbc20ab6e8bf5bb46499150fe07e54d9eca5))


# 3.0.0-alpha.177 (2026-07-06)

### Features

* **reventless-aws:** AppSync read path for Postgres read models (B3.2b) ([a6dd6cb](https://github.com/ReventlessDev/reventless-core/commit/a6dd6cbddfc65410bf96da49bb2603c88670aced))
* **reventless-aws:** cross-table @resolves/[@resolves](https://github.com/resolves)Many + node resolvers for Postgres reads (B3.2c) ([713b6ab](https://github.com/ReventlessDev/reventless-core/commit/713b6ab736715209e7198b2b4ab609c5447adef5))
* **reventless-postgres,reventless-aws:** items (sub-id connection) resolver for Postgres reads (B3.2c) ([2477220](https://github.com/ReventlessDev/reventless-core/commit/247722062913f5d0bcb5895b152f05033d8297d8))


# 3.0.0-alpha.176 (2026-07-06)

### Bug Fixes

* **reventless-aws:** QueryEngine deploy crash on resource-less Postgres QueryDbs (B3.1b) ([a11b5d6](https://github.com/ReventlessDev/reventless-core/commit/a11b5d6f0797f1c9324f2a4ff3ba4197c20e721b))
### Features

* **reventless-aws:** classic EventLog Postgres deploy-time wiring + relay (B1 vertical) ([8235ba4](https://github.com/ReventlessDev/reventless-core/commit/8235ba44e506f7094d17251405c6a05c39789805))
* **reventless-aws:** PgQueryResolver Lambda dispatcher for Postgres GraphQL reads (B3.2a-2) ([140d2bd](https://github.com/ReventlessDev/reventless-core/commit/140d2bd44c2443a03de16e21fd29d5a66b5db9be))
* **reventless-aws:** Postgres projection delivery via relay feed queues (B3.0) ([80a0ffb](https://github.com/ReventlessDev/reventless-core/commit/80a0ffb1696902a1df99acca1f7915dd65e5c016))
* **reventless-aws:** Postgres QueryDb storage vertical (B3.1) ([51a7993](https://github.com/ReventlessDev/reventless-core/commit/51a79934c1d9f59bb6f61233a90651d5eadf9f4e))


# 3.0.0-alpha.175 (2026-07-05)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.174 (2026-07-05)

### Features

* @[@reventless](https://github.com/reventless).systemCallable slice opt-in for deploy-time system callers ([c5ed537](https://github.com/ReventlessDev/reventless-core/commit/c5ed537309f8e4b7d4a4d4af1ed1ec83d060aea3))
* **reventless-aws:** deploy-time Postgres selection for DCB EventLog (B2.3c) ([c9ac79e](https://github.com/ReventlessDev/reventless-core/commit/c9ac79e890e183874e81ee562ed0938d1efb02df))
* **reventless-aws:** Postgres change-feed relay auto-wiring (B2.3d) ([62b430f](https://github.com/ReventlessDev/reventless-core/commit/62b430f1e6d8ec1f172de0cca324f7f26aaf5fcb))


# 3.0.0-alpha.173 (2026-07-05)

### Features

* **reventless-aws:** aggregate EventLog Postgres runtime + entry-point branch ([fd81ece](https://github.com/ReventlessDev/reventless-core/commit/fd81ece65c2bf6aebf227d74ec2d0f002833d351))
* **reventless-aws:** DCB EventLog Postgres runtime + entry-point branch (B2.1) ([a6b4f8d](https://github.com/ReventlessDev/reventless-core/commit/a6b4f8d34509ff7213273a1f71f31705b625ff40)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)
* **reventless-aws:** opt-in [@aws](https://github.com/aws)_iam dual-auth for deploy-time AppSync callers ([94037f1](https://github.com/ReventlessDev/reventless-core/commit/94037f17ae48a33415b02e8e7b178906be8b59a4))
* **reventless-aws:** Postgres change-feed relay deploy builder + Lambda VPC (B2.3a/b, C1) ([64d67f3](https://github.com/ReventlessDev/reventless-core/commit/64d67f3ecd2c42d59ba814d6d821683ae8c81612))
* **reventless-aws:** Postgres change-feed relay runtime (B2.2) ([9ccb601](https://github.com/ReventlessDev/reventless-core/commit/9ccb60192457e9da21869e0d1c98fe8dbfb42178))


# 3.0.0-alpha.172 (2026-07-05)

### Bug Fixes

* **reventless-aws:** sub-select CommandResult in AppSync mutation caller ([24cf37c](https://github.com/ReventlessDev/reventless-core/commit/24cf37cc537215b9523d1eac4a0f8ac6c610257d))
### Features

* **postgres:** add reventless-postgres backend + local-platform integration ([6913200](https://github.com/ReventlessDev/reventless-core/commit/69132001f9271e832a5af33416acd5b645feaf47))
* **postgres:** cold-start pool foundation for AWS Postgres adapters ([b393449](https://github.com/ReventlessDev/reventless-core/commit/b393449769b6cd92abd03d2d5e7f564fe092938e))
* **reventless-aws:** add PgConnection component + wire reventless-postgres dep ([a403a62](https://github.com/ReventlessDev/reventless-core/commit/a403a6292381513cfe679a2f7a967fda0ab00c0e))


# 3.0.0-alpha.171 (2026-07-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.170 (2026-07-03)

### Features

* **core,local,aws:** EventLog snapshot storage surface, all backends (aggregate-snapshotting plan, steps 3+4) ([b6e50e2](https://github.com/ReventlessDev/reventless-core/commit/b6e50e2e5fe50b7372e54811f883fa91f6758dd1))


# 3.0.0-alpha.169 (2026-07-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.168 (2026-06-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.167 (2026-06-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.166 (2026-06-23)

### Bug Fixes

* **dcb:** scope DynamoDB consistency fences per event type ([a20646f](https://github.com/ReventlessDev/reventless-core/commit/a20646f31a33041871f123cf66e65dd8dff429c3))


# 3.0.0-alpha.165 (2026-06-22)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.164 (2026-06-21)

### Bug Fixes

* **aws:** plumb tagKeysByEventType/crossPartitionTagKeys + grant ConditionCheckItem ([8d29fc4](https://github.com/ReventlessDev/reventless-core/commit/8d29fc45ccf92c004d7120d34f603716f34803b8))


# 3.0.0-alpha.163 (2026-06-21)

### Features

* **dcb:** cross-partition secondary-tag reads (Phase 7) ([9e1f8b3](https://github.com/ReventlessDev/reventless-core/commit/9e1f8b3595004b92148dd053aae380078baa42a3))
### Performance Improvements

* **dcb:** down-project per-tag DCB GSIs to KEYS_ONLY ([ac9305b](https://github.com/ReventlessDev/reventless-core/commit/ac9305b3456ea7f9bd672c5863a79081dc1ac44f))


# 3.0.0-alpha.162 (2026-06-21)

### Bug Fixes

* **appsync:** use throw instead of deprecated raise ([6b9fd40](https://github.com/ReventlessDev/reventless-core/commit/6b9fd4080e90eac76b9abc6ec029f08a0734a607))
### Features

* **dcb:** eventual-first, strong-on-retry decision reads ([b920a66](https://github.com/ReventlessDev/reventless-core/commit/b920a663c1dbb3a13cb8bd27ecbfe0cfd8ec5d65))
* **dcb:** provision CloudWatch metric filters for retry/conflict signal (AWS) ([e9a1356](https://github.com/ReventlessDev/reventless-core/commit/e9a13567c3622c83cf3becb24a47fba36fd751f5))


# 3.0.0-alpha.161 (2026-06-21)

### Features

* **appsync:** serialize deploy-time schema pushes with a shared lease ([b7d8af0](https://github.com/ReventlessDev/reventless-core/commit/b7d8af076e0af594179b64142d894b8b6ce0ac7d))


# 3.0.0-alpha.160 (2026-06-20)

### Bug Fixes

* **appsync:** shrink-guard the deploy-time schema push against concurrent clobber ([15473d7](https://github.com/ReventlessDev/reventless-core/commit/15473d7eff920385092ef2e37efece2c70b4a849))
* **dcb:** always exclude fence sentinels from scan reads (Issue 12) ([80f7658](https://github.com/ReventlessDev/reventless-core/commit/80f7658015bf668e92c8c8e02ceb8f837f4c43f9))


# 3.0.0-alpha.159 (2026-06-20)

### Bug Fixes

* **dcb:** close the after=None create-race with a per-type create guard ([e5a834b](https://github.com/ReventlessDev/reventless-core/commit/e5a834bbffd1cafdd16e2e691a5999dfd86f65b4))
* **dcb:** scope DynamoDB consistency fences to the partition tag ([2ecbd85](https://github.com/ReventlessDev/reventless-core/commit/2ecbd8599a6466c3a25299f4506dd5c5993367a8))
* **state-view-slice:** compress HANDLER_CONFIG under Lambda 4KB env limit ([c7aa606](https://github.com/ReventlessDev/reventless-core/commit/c7aa6064024de183def6ed73f453d6c5309aa63f))


# 3.0.0-alpha.158 (2026-06-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.157 (2026-06-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.156 (2026-06-20)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.155 (2026-06-18)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.154 (2026-06-18)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.153 (2026-06-18)

### Bug Fixes

* **aws:** run all runtime handlers sharing one source stream ([8a9546b](https://github.com/ReventlessDev/reventless-core/commit/8a9546b03156f50df309cc5ee935228b32581713))
### Features

* **admin:** expose PluginHistory as a visible admin read model ([8a1d86e](https://github.com/ReventlessDev/reventless-core/commit/8a1d86ee30eddefe9a363eaf041e853c1d4e4af6))


# 3.0.0-alpha.152 (2026-06-18)

### Bug Fixes

* **aws:** reject mutations on Retired plugins in the runtime status gate ([0e9afdd](https://github.com/ReventlessDev/reventless-core/commit/0e9afdd30d15f537b54c9404ddc37a78d2219ee4))
### Features

* **admin:** PluginHistory lifecycle audit view (core + AWS) ([00402ca](https://github.com/ReventlessDev/reventless-core/commit/00402ca010e3e404928e9df5ed15f6a419924d46))
* **aws:** deploy-time synthetic heartbeat for zero-downtime plugin handover ([347b14f](https://github.com/ReventlessDev/reventless-core/commit/347b14fc702f5ddb690ee9624519abf36d9a93b8))


# 3.0.0-alpha.151 (2026-06-17)

### Bug Fixes

* **admin:** dedup plugin versions in UI manifest queries ([7a21ca3](https://github.com/ReventlessDev/reventless-core/commit/7a21ca30461622287a9d3f42fe54579fbdb75eb2))


# 3.0.0-alpha.150 (2026-06-17)

### Bug Fixes

* **packaging:** executable ppx binaries + promote phantom deps for standalone installs ([9b6bea2](https://github.com/ReventlessDev/reventless-core/commit/9b6bea24570b0b0654c825d560ef781c0295512a))


# 3.0.0-alpha.149 (2026-06-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.148 (2026-06-12)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.147 (2026-06-11)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.146 (2026-06-10)

### Bug Fixes

* **aws:** deliver plugin Retire to standard command-topic queues ([f4e507d](https://github.com/ReventlessDev/reventless-core/commit/f4e507df250db8d3b96edc1251117cd8cc4be645))
* **aws:** repair StateTopic channel format so admin Plugins list live-updates ([de444b7](https://github.com/ReventlessDev/reventless-core/commit/de444b7d5a9cf6192a6880109ab77de12c07191c))
* **aws:** surface StateTopic publish failures and bound ESM retries ([6bc4e62](https://github.com/ReventlessDev/reventless-core/commit/6bc4e629d3c839778467657158f9055fe7e52e11))
* **aws:** tag Retire command with service: "Plugin" so projection picks it up ([6bd7f59](https://github.com/ReventlessDev/reventless-core/commit/6bd7f599d507a722978e15249a919b3a38aeb8b9))
* **aws:** widen EventLogSubscription channel-name rule for parity with StateTopic ([b5d30a3](https://github.com/ReventlessDev/reventless-core/commit/b5d30a35819bbea1965a25b691595dccf267fe15))
* **naming:** EP CmdHandler kind for the platform-admin Plugin extension point ([cc55347](https://github.com/ReventlessDev/reventless-core/commit/cc55347ce89a2a789cd8debd270c4ee13649d6d9))
* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([f36e17c](https://github.com/ReventlessDev/reventless-core/commit/f36e17c407714ab9740393fac96865d6a5c143c9))
### Features

* **logging:** structured JSON fields + correlationId/requestId tracing (Tier 2) ([7335638](https://github.com/ReventlessDev/reventless-core/commit/7335638c7b7da376e2368dd829c3a26290114d5e))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.145 (2026-06-08)

### Bug Fixes

* **naming:** EP CmdHandler kind for the platform-admin Plugin extension point ([19102b9](https://github.com/ReventlessDev/reventless-core/commit/19102b908a535ca62f6a5db435032ed8275a03eb))


# 3.0.0-alpha.144 (2026-06-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.143 (2026-06-08)

### Features

* **logging:** structured JSON fields + correlationId/requestId tracing (Tier 2) ([49738c5](https://github.com/ReventlessDev/reventless-core/commit/49738c5e54f0707b4a9c6991c07c61abe41ccf64))


# 3.0.0-alpha.142 (2026-06-08)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.141 (2026-06-07)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.140 (2026-06-06)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([966855f](https://github.com/ReventlessDev/reventless-core/commit/966855fd31e518d56a381bf40204735809cead15))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.139 (2026-06-04)

### Bug Fixes

* **aws:** repair StateTopic channel format so admin Plugins list live-updates ([7aaa563](https://github.com/ReventlessDev/reventless-core/commit/7aaa563246c647a913da440bd382c20c953231ab))
* **aws:** surface StateTopic publish failures and bound ESM retries ([1b0de23](https://github.com/ReventlessDev/reventless-core/commit/1b0de23c0a212ee88e9c7a54c69a511d48c896fd))
* **aws:** widen EventLogSubscription channel-name rule for parity with StateTopic ([913b17f](https://github.com/ReventlessDev/reventless-core/commit/913b17ff934640e06bda1eb012b913a27ff61ef2))


# 3.0.0-alpha.138 (2026-06-04)

### Bug Fixes

* **aws:** tag Retire command with service: "Plugin" so projection picks it up ([e1c7efd](https://github.com/ReventlessDev/reventless-core/commit/e1c7efd5d26b57e5b4caeecebf7dff77e97b8a9a))


# 3.0.0-alpha.137 (2026-06-04)

### Bug Fixes

* **aws:** deliver plugin Retire to standard command-topic queues ([c7c0158](https://github.com/ReventlessDev/reventless-core/commit/c7c0158518a56958bbcbdee27fc2631fd238d66a))


# 3.0.0-alpha.136 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.135 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.134 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.133 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.132 (2026-05-28)

### Bug Fixes

* **aws:** bundle reventless-core into DcbCommandTopic Lambda asset ([1c4fd08](https://github.com/ReventlessDev/reventless-core/commit/1c4fd089e9d4e8cc2189b1ae474ca019224ab532))
* **framework:** align DCB event tags with query tags and relax fence check when slice observed nothing ([de21635](https://github.com/ReventlessDev/reventless-core/commit/de21635bcb026d73cad0eef5561b6779df81fdc2))
* **framework:** wire user extensions with mapIncomingEvent-only to publish to their Delegate cmd-topic ([fb4644b](https://github.com/ReventlessDev/reventless-core/commit/fb4644be789b6271bebeaa1f5984f0278b45ec14))


# 3.0.0-alpha.131 (2026-05-28)

### Bug Fixes

* **aws:** keep SNS subs alive when a superseded plugin version disconnects ([e78a3ab](https://github.com/ReventlessDev/reventless-core/commit/e78a3ab0888e01968747920dc2095ce96467edbf))


# 3.0.0-alpha.130 (2026-05-28)

### Bug Fixes

* **aws:** patch Delegate.Id at runtime in EP/Extension EC Lambda wiring ([609eb83](https://github.com/ReventlessDev/reventless-core/commit/609eb8317f11c27399228feae5da962cbf7a7eec))


# 3.0.0-alpha.129 (2026-05-28)

### Bug Fixes

* **aws:** pass serviceName to runtime DcbEventLog ops in CmdTopic entry ([2881744](https://github.com/ReventlessDev/reventless-core/commit/28817440c2b61ed9adffda6e2281a01c10515c57))
* **aws:** wire plugin RM streams to StateTopic Lambda ([c874ef4](https://github.com/ReventlessDev/reventless-core/commit/c874ef4e1ef35511b650ba483bd4ac1523f50024))


# 3.0.0-alpha.128 (2026-05-28)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.127 (2026-05-28)

### Bug Fixes

* **aws:** handle flat-shape user-authored EP mappings in plugin EC Lambda ([fe34b36](https://github.com/ReventlessDev/reventless-core/commit/fe34b369c33589e9794729e75e3e56a871df4d97))


# 3.0.0-alpha.126 (2026-05-28)

### Bug Fixes

* **pulumi-aws:** sort handler arrays for deterministic HANDLER_CONFIG ([057e55f](https://github.com/ReventlessDev/reventless-core/commit/057e55f7e1b535619f6bc8d4a03522677f9ee8a0))


# 3.0.0-alpha.125 (2026-05-27)

### Bug Fixes

* **framework:** bundle ExtensionPoint spec/mapping packages into plugin EC Lambda ([cce9580](https://github.com/ReventlessDev/reventless-core/commit/cce95800ffeac95d54be7d2f72e3223689d24158))


# 3.0.0-alpha.124 (2026-05-27)

### Bug Fixes

* **framework:** wire plugin ExtensionPoints into EventCollector runtime context ([2ce8dff](https://github.com/ReventlessDev/reventless-core/commit/2ce8dff426b576811a28c012934d77ecba8a33c0))


# 3.0.0-alpha.123 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.122 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.121 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.120 (2026-05-26)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.119 (2026-05-26)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.118 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.117 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.116 (2026-05-25)

### Features

* **host-ui:** auto-provision custom domain when baseDomain + zoneId are set ([3491f86](https://github.com/ReventlessDev/reventless-core/commit/3491f8666b6965d2ace48bf1e86d64f263f42aab))
* **live-updates:** consolidate StateTopic Lambda + admin RMs live-update ([7b158c7](https://github.com/ReventlessDev/reventless-core/commit/7b158c71c97eb114d2453b81a1e8cf46e4f0bdb2))
* **readmodel:** add ReadModelStream variant for live-updating read models ([3d816fb](https://github.com/ReventlessDev/reventless-core/commit/3d816fb50e0e66693ae4a0a626f4d5b4e496c3b1))


# 3.0.0-alpha.115 (2026-05-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.114 (2026-05-21)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.113 (2026-05-21)

* feat(admin)!: replace direct DynamoDB retire write with Retire/Retired event flow ([7f5f018](https://github.com/ReventlessDev/reventless-core/commit/7f5f018e714e247331d143c304c0d671c2ac7c84))

### BREAKING CHANGES

* Platform.deployPlugin no longer accepts ~version. Generated
Main.res files are regenerated; any direct caller must drop the arg.



# 3.0.0-alpha.112 (2026-05-20)

### Bug Fixes

* **admin:** name the platform Plugins read model in the plural ([afa11a8](https://github.com/ReventlessDev/reventless-core/commit/afa11a8b7314bad5681006c93aa44196eb7c122f))
* **aws:** auto-invalidate CloudFront + cache-control on host-UI bundle deploys ([35c5fe4](https://github.com/ReventlessDev/reventless-core/commit/35c5fe45539af990c3e2d101b3e527a8b044460b))


# 3.0.0-alpha.111 (2026-05-20)

### Bug Fixes

* **aws:** make AutoUI lists live-update by fixing Events API auth + channel root ([9ebe4b8](https://github.com/ReventlessDev/reventless-core/commit/9ebe4b80c606ef27cc014dac844c2c1acd65c29f))


# 3.0.0-alpha.110 (2026-05-20)

### Bug Fixes

* **aws:** harden runtime AppSync schema update against transient clobber ([4d768e4](https://github.com/ReventlessDev/reventless-core/commit/4d768e434c28042242463e0341e1c543ddc12c63))
* **aws:** repair clobbered AppSync schema via drift-aware deploy push ([3ba690b](https://github.com/ReventlessDev/reventless-core/commit/3ba690b5f72ce80f7a8610bd534c845f4c83833d))
### Features

* **aws:** wire live-update Events config into host config.json + retire superseded plugin versions on deploy ([954cc47](https://github.com/ReventlessDev/reventless-core/commit/954cc47d93fc6f862a2045f73935560fbbd171ab))


# 3.0.0-alpha.109 (2026-05-20)

### Bug Fixes

* **aws:** treat "Type not found" as drift in AppSync resolver refresh ([5961503](https://github.com/ReventlessDev/reventless-core/commit/5961503a1cb42582d3bc2bc74843c753ee40252a))


# 3.0.0-alpha.108 (2026-05-20)

### Bug Fixes

* **admin:** make cross-plugin SNS subscriptions actually wire (Phase 3 Step 4) ([8f727df](https://github.com/ReventlessDev/reventless-core/commit/8f727dfb20d137fc7fcc307c80c1007eab802a26))
* **aws:** filter DCB FENCE rows from event stream parser ([a48436e](https://github.com/ReventlessDev/reventless-core/commit/a48436ef333b9d5e92b982281526045019fe791d))
* **aws:** load StateViewSlice projection module in entry point ([e8abf64](https://github.com/ReventlessDev/reventless-core/commit/e8abf64b6f1dccee7654c89d9233c62a5bf453bd))
### Features

* **plugin:** wire dcbEventLog into pluginDefinition for cross-plugin DCB routing (Phase 4) ([07b78f3](https://github.com/ReventlessDev/reventless-core/commit/07b78f359f8f039992ec0ce7922085b165695537))


# 3.0.0-alpha.107 (2026-05-19)

### Bug Fixes

* **aws:** wrap TransactWriteCommand input via .make() before .send() ([a6d65b5](https://github.com/ReventlessDev/reventless-core/commit/a6d65b50986809fc06e8888b3374019bb28df281))


# 3.0.0-alpha.106 (2026-05-19)

### Bug Fixes

* **admin:** gate admin createResolvers on schema push to eliminate API-lock race ([cfd282a](https://github.com/ReventlessDev/reventless-core/commit/cfd282a65cea981c67d27309808471a4d7bfb5a3))
* **aws:** retry AppSync ConcurrentModification on resolver create/update ([1b6b7b0](https://github.com/ReventlessDev/reventless-core/commit/1b6b7b0cd341cbb01c03d5bb9269a55c4415bd9f))


# 3.0.0-alpha.105 (2026-05-19)

### Bug Fixes

* **aws:** close AppSync resolver gaps for drift, inbound subs, slice query DBs ([8d10126](https://github.com/ReventlessDev/reventless-core/commit/8d10126168eade99e6dad19c8bac3f0dfa2240fa))
### Features

* **api:** batched-by-ids query field for single-key projections ([d5d836d](https://github.com/ReventlessDev/reventless-core/commit/d5d836de52a478fb096965d7c83882d6ef302508))
* **aws:** subscribeAuth registry on AppSync_EventsApi; extend ChannelNamespace binding ([47bbfb9](https://github.com/ReventlessDev/reventless-core/commit/47bbfb9122d9fa1221101ac77039f1a3aae55e87))
* **subscriptions:** emit change descriptor payload from StateTopic Lambda ([049cac8](https://github.com/ReventlessDev/reventless-core/commit/049cac823f7c77f74956d21a09ae7732cbbedfe4))


# 3.0.0-alpha.104 (2026-05-19)

### Bug Fixes

* **aws:** AggregateEntryPoint AppSync direct-invocation argument plumbing ([6dd3ce9](https://github.com/ReventlessDev/reventless-core/commit/6dd3ce927758cd1723cef3fdea31e4b388853575))
* **aws:** emit __typename in CommandResult mutation response ([aa05fb5](https://github.com/ReventlessDev/reventless-core/commit/aa05fb54e25fd7232b46ec9150bdd3a0c93080a8))
* **aws:** grant admin EventCollector dynamodb:Scan on Plugin RM table ([e32ae02](https://github.com/ReventlessDev/reventless-core/commit/e32ae024090500282447088f78b214b56265c22c))
* refactor(aws)!: rename DCB Lambdas to <Plugin>StateChanges[Async] ([f2b20ca](https://github.com/ReventlessDev/reventless-core/commit/f2b20ca86c66cfd88d87696d89b745d70c5f156b))
### Features

* @[@reventless](https://github.com/reventless).async opt-in; sync command dispatch as default ([85885c8](https://github.com/ReventlessDev/reventless-core/commit/85885c80a70cfcbf4e1ac068c7115e6b6cfa8400))
* **platform:** commandHandlerConfig for per-flavor Lambda tuning ([4154061](https://github.com/ReventlessDev/reventless-core/commit/4154061d9343f90ce61955992d9119d0f7a251e1))

### BREAKING CHANGES

* this is a Pulumi resource rename without `aliases`,
so `pulumi up` will destroy and recreate the DCB Lambda, its SQS
queue(s), the AppSync DataSource and resolvers, and associated IAM.
In-flight FIFO messages on async StateChangeSlices are lost. Plan a
maintenance window for stacks with sustained async DCB traffic.



# 3.0.0-alpha.103 (2026-05-18)

### Bug Fixes

* **aws:** resolve cross-plugin spec dynamic imports from /var/task asset ([003170e](https://github.com/ReventlessDev/reventless-core/commit/003170e8c2da784ceca061d606253a8212b15551))


# 3.0.0-alpha.102 (2026-05-18)

### Bug Fixes

* **aws:** pluginCallbackMake must read pluginDefinition from asset, not HANDLER_CONFIG ([52e814e](https://github.com/ReventlessDev/reventless-core/commit/52e814e53ae903fcfe1cc3ecd0d3b047fc6434ac))


# 3.0.0-alpha.101 (2026-05-18)

### Bug Fixes

* **aws:** ship pluginDefinition as bundle asset so plugin EC env vars stay under Lambda's 5120-byte limit ([f4007dc](https://github.com/ReventlessDev/reventless-core/commit/f4007dcc38bbfbb96a9228ee5880b9e347b1f9fa))


# 3.0.0-alpha.100 (2026-05-18)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.99 (2026-05-18)

### Bug Fixes

* **admin:** give projection files their own moduleUrl so RM lambdas don't load Platform.res ([78ef5ec](https://github.com/ReventlessDev/reventless-core/commit/78ef5ece65575671d7fce877b0cf5adf578dfd05))
* **admin:** unblock admin → plugin SNS publish chain (3 bugs) ([e3418bb](https://github.com/ReventlessDev/reventless-core/commit/e3418bbf2e08575f28e0a9cc193f373a30dbb036))
* **eventlog:** alias position keyword in DynamoDB ConditionExpression ([b11b92d](https://github.com/ReventlessDev/reventless-core/commit/b11b92d207bb93f6c735ce3f09bf1e3ab4cbc578))
### Features

* **admin:** cross-plugin SNS subscription manager in AdminEventCollector (Phase 3 Step 1) ([8f8544c](https://github.com/ReventlessDev/reventless-core/commit/8f8544c176c065b3cccb42e6eee4cdfd03b40d48))
* **admin:** IAM perms for cross-plugin SNS subscriptions (Phase 3 Step 2) ([51e56f0](https://github.com/ReventlessDev/reventless-core/commit/51e56f06b36f84e3e0f253e41f6ec13d5df9b577))
* **plugin:** unblock admin → plugin Connect via Plugin_Callback at runtime ([4076ddf](https://github.com/ReventlessDev/reventless-core/commit/4076ddf8a5c8d6c323c9ea188774030ff535b8f9))
* **plugin:** wire end-to-end user-extension dispatch through plugin EventCollectors ([f616abe](https://github.com/ReventlessDev/reventless-core/commit/f616abe169289f836f8e538b5419cb82cda886d7))


# 3.0.0-alpha.98 (2026-05-17)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.97 (2026-05-17)

### Bug Fixes

* **aws:** pass plain strings to scheduler runtime; drop Util_PulumiShim ([c4e027e](https://github.com/ReventlessDev/reventless-core/commit/c4e027ea8477fe0891e77bfc76b08429935c2259))


# 3.0.0-alpha.96 (2026-05-17)

### Bug Fixes

* **deps:** pin sury-ppx to 11.0.0-alpha.2 to prevent prerelease drift ([c9d05fe](https://github.com/ReventlessDev/reventless-core/commit/c9d05fe5118a9c0442ca3e071f2606b3a139fc81))


# 3.0.0-alpha.95 (2026-05-17)

### Bug Fixes

* **aws:** wire schedulerRoleArn through admin registers; default heartbeat to 5 min ([f9580a2](https://github.com/ReventlessDev/reventless-core/commit/f9580a2fc7f85a67747ccaab87358f303bd90ab9))


# 3.0.0-alpha.94 (2026-05-17)

### Bug Fixes

* **deps:** pin sury to 11.0.0-alpha.4 to unblock Lambda Layer deploys ([643d925](https://github.com/ReventlessDev/reventless-core/commit/643d92527fa9d092da9bef8547591e39a4c609dd))


# 3.0.0-alpha.93 (2026-05-17)

### Bug Fixes

* **aws:** pass pluginId through onHeartbeatEpChannelAvailable so heartbeat Lambda has PLUGIN_ID ([cc983bf](https://github.com/ReventlessDev/reventless-core/commit/cc983bf5b737cf282f1bdeab7e2a3e95531d59ef))
* **aws:** swap destructuring in Lambda entry points so publishToAggregates is keyed by aggregate name ([f2b3206](https://github.com/ReventlessDev/reventless-core/commit/f2b3206294714ac30344f3ef1fc82ba55037a42f))
### Features

* **admin:** strip plugin version at GraphQL boundary for UI-facing pluginIds ([a03f028](https://github.com/ReventlessDev/reventless-core/commit/a03f0283c020b38fae26bbef1fb702fa928af95b))


# 3.0.0-alpha.92 (2026-05-17)

### Features

* **aws:** dedicated DynamoDB table for plugin schema-fragment persistence ([d8cc943](https://github.com/ReventlessDev/reventless-core/commit/d8cc9432e18fb3c65dd309d0eeabca1c73c1d05d))


# 3.0.0-alpha.91 (2026-05-17)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.90 (2026-05-17)

### Bug Fixes

* **aws:** stop bundle upload from clobbering host-shell config.json ([4efbe19](https://github.com/ReventlessDev/reventless-core/commit/4efbe196eb16218ebf349856043d5dfbf90df52e))
### Features

* **aws:** stable host-shell URL across deploys via ~stableName opt-in ([6c86ab1](https://github.com/ReventlessDev/reventless-core/commit/6c86ab1d8f4a82da1e91123105696ba92b8d6233))


# 3.0.0-alpha.89 (2026-05-16)

### Bug Fixes

* **admin:** attach AppSync resolvers to Platform_Plugin(s)/PlatformEventGraph(s) ([c2cd069](https://github.com/ReventlessDev/reventless-core/commit/c2cd069880f028296de5bb625984916e9e280fe6))


# 3.0.0-alpha.88 (2026-05-16)

### Bug Fixes

* **aws:** retry AppSync StartSchemaCreation on ConcurrentModificationException ([932722a](https://github.com/ReventlessDev/reventless-core/commit/932722ab1ed0074b8925a36392add298f77a24fc))
### Features

* **ppx:** add @[@reventless](https://github.com/reventless).visibility to hide components from AutoUI ([bd302cf](https://github.com/ReventlessDev/reventless-core/commit/bd302cfc5bd5d4dfe50c8e1bf8596ab67e36c74e))


# 3.0.0-alpha.87 (2026-05-16)

### Bug Fixes

* **aws:** preserve subscription fields in AppSync auth injection ([78bb9a2](https://github.com/ReventlessDev/reventless-core/commit/78bb9a2f88309855e1fe258be6fe57077896fd00))


# 3.0.0-alpha.86 (2026-05-16)

### Bug Fixes

* **aws:** use s3.Bucket instead of deprecated s3.BucketV2 ([1d89aec](https://github.com/ReventlessDev/reventless-core/commit/1d89aecde42d61904a2b1c905b76468bbf230db3))


# 3.0.0-alpha.85 (2026-05-16)

### Features

* **admin:** expose built-in Platform admin plugin in host shell Auto UI ([e9a8cb2](https://github.com/ReventlessDev/reventless-core/commit/e9a8cb20efb958e582738720ddb5812bdf950876))
* complete plugin status gate on both adapters with tiered error codes ([2a8309b](https://github.com/ReventlessDev/reventless-core/commit/2a8309bbf324b276dbcede1be85a5f90dedd82eb))
* wire admin Plugin aggregate through standard auto-resolver flow ([73a58d3](https://github.com/ReventlessDev/reventless-core/commit/73a58d3b93922989a51bc15724dd92baa15b7037))


# 3.0.0-alpha.84 (2026-05-14)

### Bug Fixes

* **aws:** chain admin schema push behind admin Pulumi outputs ([fba902c](https://github.com/ReventlessDev/reventless-core/commit/fba902cfebed9892aaf32b26cd0f0a0b949864d9))
* **aws:** hash bundled file content for Lambda sourceCodeHash ([9fcbf39](https://github.com/ReventlessDev/reventless-core/commit/9fcbf39e8493cc2380e8ee5440a2a6697f758ecb))
* **aws:** swap sury arg order in HeartbeatEntryPoint ([09c98d7](https://github.com/ReventlessDev/reventless-core/commit/09c98d71baa3777b50063fa4a3ce773bccc58047))
* **aws:** walk up to find Pulumi.local.yaml beside Pulumi.yaml ([e53e581](https://github.com/ReventlessDev/reventless-core/commit/e53e581ecd7b1907d34f64f154ba373e2a198b7b))


# 3.0.0-alpha.83 (2026-05-14)

### Bug Fixes

* **aws:** use ALLOW defaultAction on AppSync userPoolConfig ([a461b62](https://github.com/ReventlessDev/reventless-core/commit/a461b62e472d306fbebe711f7a0bc97a4e191614))


# 3.0.0-alpha.82 (2026-05-14)

### Bug Fixes

* **aws:** drop self-namespace ref in AppSync_Adapter ([c0b8e63](https://github.com/ReventlessDev/reventless-core/commit/c0b8e63cdad59c44cf8afe9b3afa79993bfa2fe8))
### Features

* **admin:** add Platform_UIFragments GraphQL query ([cf1ae27](https://github.com/ReventlessDev/reventless-core/commit/cf1ae27d19bf396dfa71c2539fd59874c9118ca0))
* **auth:** enforce per-spec authorization at in-memory resolvers ([32c6552](https://github.com/ReventlessDev/reventless-core/commit/32c65522cf4afb61c7c56f8828a95af8db4a0ad4))
* **auth:** Stage C — Cognito UserPool provisioning + A4 hydration fixup ([08d98e0](https://github.com/ReventlessDev/reventless-core/commit/08d98e00fc18de019190d7e6e977b09375d8ff61))
* **auth:** Stage D — Cognito AppSync auth + Auth_Cognito provider ([6e4ce64](https://github.com/ReventlessDev/reventless-core/commit/6e4ce643490c9683e89cd0fe25f6fd44659ccd69))
* **auth:** Stage E2 — lift spec-level Authorization.permission into [@aws](https://github.com/aws)_auth ([5f10fc9](https://github.com/ReventlessDev/reventless-core/commit/5f10fc94f501ad6e6f0d677f754acc3761281ab3))
* **aws:** short-TTL cache behaviors for unhashed bundle entry points ([300964b](https://github.com/ReventlessDev/reventless-core/commit/300964bea011a7844abd65b5bd0fafc1c3f7eb4d))
* **host-ui:** flip config.json authMode to cognito + emit pool/client IDs ([5cc6e7d](https://github.com/ReventlessDev/reventless-core/commit/5cc6e7df5c2ab5694019d75f344a46bba814b448))
* **platform-aws:** host the static host-shell SPA on the platform CDN ([529ae4f](https://github.com/ReventlessDev/reventless-core/commit/529ae4f4b54675d43f22bb6180186e88d240b744))
* **platform,ci:** env var override for Util_LocalConfig + CI deploy wiring ([39bf14a](https://github.com/ReventlessDev/reventless-core/commit/39bf14aa765c2ef72062886ab3133ca768a87fd0))
* **platform:** Pulumi.local.yaml sidecar for per-dev config overrides ([96b5ea7](https://github.com/ReventlessDev/reventless-core/commit/96b5ea7e1caa5813355fcdecfb505d5e3e4a8d3f))
* **ppx:** inline-spec walk + Spec module types require authorization ([7db9ec0](https://github.com/ReventlessDev/reventless-core/commit/7db9ec0f186578ce0088973dba22da9257be6a61))


# 3.0.0-alpha.81 (2026-05-13)

* feat(spec)!: standardise event/command envelope (StoredEvent, optional meta, position, persisted DCB meta, causation) ([7ef3176](https://github.com/ReventlessDev/reventless-core/commit/7ef3176c6330810c817f43a52b881b5a0efee30e))

### BREAKING CHANGES

* meta.ip / meta.user go from required `string` to optional
record fields (`?: string`). Code that did `meta.user == "unknown"` to
detect system messages must check for field absence. Storage tables built
before this change are not migrated (greenfield — recreate the EventLog /
DcbEventLog tables; DynamoDB range key renamed from `seq` to `position`,
SQLite dcb_event gains meta and recorded_at columns).



# 3.0.0-alpha.80 (2026-05-10)

### Bug Fixes

* **aggregate:** atomic multi-event append via TransactWriteItems ([ef077f4](https://github.com/ReventlessDev/reventless-core/commit/ef077f4ddf7f5467d12ac8a8de4723016632db7c))
* **aggregate:** cap appendWithCondition at 100 events up front ([7079401](https://github.com/ReventlessDev/reventless-core/commit/70794017b47272ffaae4242d476e7c2406d334e9))
* **dcb:** close appendUnconditional fence-bypass on DynamoDB ([c094269](https://github.com/ReventlessDev/reventless-core/commit/c0942696bb1aea153d05c87ccb85751433a964c2))
### Performance Improvements

* **aws:** strongly-consistent reads on single-tag DCB queries ([89fe391](https://github.com/ReventlessDev/reventless-core/commit/89fe391214ece8c1ab421ba091c9eac543cd515e))


# 3.0.0-alpha.79 (2026-05-07)

### Bug Fixes

* **aws:** make DCB conditional append atomic via TransactWriteItems ([e95ae85](https://github.com/ReventlessDev/reventless-core/commit/e95ae856beec54a96a55d7929880ca16cabc6cf9))


# 3.0.0-alpha.78 (2026-05-05)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.77 (2026-05-04)

### Bug Fixes

* **aws:** drop empty Config functor args; thread per-spec metadata as direct params ([17837a3](https://github.com/ReventlessDev/reventless-core/commit/17837a3fde52581a06516c69c80e6a1ea5689d9a))


# 3.0.0-alpha.76 (2026-05-03)

### Bug Fixes

* **appsync:** IAM-safe identity in command/mutation resolvers ([3098ea0](https://github.com/ReventlessDev/reventless-core/commit/3098ea0b06d1eccc7c5d28470ab4824a3bf7df43))
* **aws:** apply curried Behavior in DcbCommandTopic Lambda entry point ([62a8471](https://github.com/ReventlessDev/reventless-core/commit/62a84711caee29b3241e43b9cffdd3dbd667b436))

### BREAKING CHANGES

* **aws:** to the runtime config shape, replaced atomically inside
the same Lambda zip.



# 3.0.0-alpha.75 (2026-05-03)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.74 (2026-05-03)

### Features

* **aws:** makeUiBundleDistribution uploads assets and supports SPA history fallback ([79ee054](https://github.com/ReventlessDev/reventless-core/commit/79ee054b78d2d0ecf91d5c87e888d8bb11e83067))
* **aws:** mirror Platform_UIDefinitions GraphQL query — Lambda DataSource backed by Plugin read model ([76e57cc](https://github.com/ReventlessDev/reventless-core/commit/76e57ccc681a66be4909bd94e131145978169c9c))


# 3.0.0-alpha.73 (2026-05-03)

### Bug Fixes

* **deps:** add uuid as direct dependency of reventless-aws ([57a7153](https://github.com/ReventlessDev/reventless-core/commit/57a7153e12d7dcd45cafa21a2404666df45c2b4a))
* feat(ppx)!: add @@reventless.mappings/extension/task; collapse AutomationSlice.Make to 2 args ([c0268ac](https://github.com/ReventlessDev/reventless-core/commit/c0268ac42c1c887fe25467af61b412ab2e27a5a7))

### BREAKING CHANGES

* Platform.AutomationSlice.Make is now 2-arg (Spec, Automation).
External callers must either rerun generate-plugin or merge their _Mappings
contents into _Automation (or add the same two-line bridge).

Verified: zero warnings, 1174/1175 tests pass — the single failing test
(OrderingE2ETest "after syncing missing product, PlaceOrder succeeds") was
confirmed pre-existing on alpha (the known testPromise concurrency race).



# 3.0.0-alpha.72 (2026-04-28)

### Features

* **aws:** server-side filter/sort on connection list resolver ([baa3f4e](https://github.com/ReventlessDev/reventless-core/commit/baa3f4e7937ff14d8e6ad2b309dbae57a242cf47))


# 3.0.0-alpha.71 (2026-04-27)

### Bug Fixes

* **in-memory:** resolve extension wirings via Output chain and use firePlatformDeployedHook ([3037fc7](https://github.com/ReventlessDev/reventless-core/commit/3037fc7af05574163873eefdb227b5421118c323))
* **spec:** regenerate plugins; simplify codegen, drop Maker suffix ([8d81302](https://github.com/ReventlessDev/reventless-core/commit/8d81302a9dc3403f98298ff69b19901d625dff7e))


# 3.0.0-alpha.70 (2026-04-26)

* feat!: mixed-source AutomationSlice — Plan 04 ([fae3fbf](https://github.com/ReventlessDev/reventless-core/commit/fae3fbf93b12ecf62d0883fe7335ed73c6f52d67))
### Features

* **core:** convert slice builders to two-arg (Spec, Impl) form — Phase 2 of Spec-First series ([4c994f3](https://github.com/ReventlessDev/reventless-core/commit/4c994f3d62003da26f5fc6a5b2a9fc9264dc241e))
* **spec:** split slice spec module types — Phase 1 of Spec-First series ([d3b1493](https://github.com/ReventlessDev/reventless-core/commit/d3b149300d09dbac45a5e316343cd79fe2a769e6))

### BREAKING CHANGES

* AutomationSlice.Spec drops consumedEvent;
AutomationSlice_Builder.Make takes Mappings as 3rd arg; make signature
swaps ~dcbEventLog for ~allEventTopics + ~context; Plugin_Builder.Spec
gains platformName. Existing slices need a sibling _Mappings.res file
and updated Plugin.res (regenerate via prebuild hook).

Tests: 362/362 pass. Build clean, zero warnings.

Plan: docs/plans/done/mixed-source-automationslice.md
Guide: docs/guides/mixed-source-automationslice.md



# 3.0.0-alpha.69 (2026-04-24)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# 3.0.0-alpha.68 (2026-04-24)

### Features

* **admin:** convert PlatformEventGraph from StateViewSlice to ReadModel ([df5746b](https://github.com/ReventlessDev/reventless-core/commit/df5746bbb419833361c2fb47ed607e2ab85ced47))


# 3.0.0-alpha.67 (2026-04-22)

### Features

* **build:** migrate from npm to pnpm (hoisted layout) ([1de8b77](https://github.com/ReventlessDev/reventless-core/commit/1de8b7753b8f45c63ea3c8d9f64de2f27febd029))
* expose sourceNames on ReadModel.T for aggregate-to-read-model linking ([379f344](https://github.com/ReventlessDev/reventless-core/commit/379f3445cfd5d18b5d439dd9c6f3bd7d86bdc3d5))


# 3.0.0-alpha.66 (2026-04-20)

### Bug Fixes

* **aws:** Source B push chain end-to-end ([d2b5cef](https://github.com/ReventlessDev/reventless-core/commit/d2b5cef2ff1dde197879461551e71d04e91962ac))
### Features

* wire Platform_EventGraph into AWS platform Admin.construct ([9ff5f33](https://github.com/ReventlessDev/reventless-core/commit/9ff5f334d5e0a64220375df0e34780986cc9d9f0))


# 3.0.0-alpha.65 (2026-04-19)

### Bug Fixes

* **aws:** recover from stale __provider read_ returning undefined on pulumi refresh ([f367c73](https://github.com/ReventlessDev/reventless-core/commit/f367c731a8782674a2f30e4dfc0eee803471dc55))


# 3.0.0-alpha.64 (2026-04-19)

### Dependency Updates

* **@reventlessdev/reventless-core** updated to `^3.0.0-alpha.56`
* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.38`
* **@reventlessdev/reventless-spec** updated to `^3.0.0-alpha.29`


# 3.0.0-alpha.63 (2026-04-18)

### Features

* **core:** AutoUI definition — makeAutoUIDefinition, Platform_UIDefinitions query, generator support ([513ca53](https://github.com/ReventlessDev/reventless-core/commit/513ca5399b0b6e5ae6a982fd15693de2ea208b8d))
* **core:** UI fragment registry — Phase 5 (CDN bundle hosting) ([949eba4](https://github.com/ReventlessDev/reventless-core/commit/949eba497139f705db1ce0b3993a4e0f051965b4))
* **core:** uiFragments manifest — Phase 1 implementation with generic types ([1e73f62](https://github.com/ReventlessDev/reventless-core/commit/1e73f623984118081d2b985c48521812e4f8417e))


# 3.0.0-alpha.62 (2026-04-18)

### Features

* **aws:** enable Source B state-change subscriptions (DynamoDB Stream → AppSync Events) ([960b203](https://github.com/ReventlessDev/reventless-core/commit/960b2035d843c2b97cf2014b05fb1a4f132e9984))


# 3.0.0-alpha.61 (2026-04-17)

### Bug Fixes

* **reventless-aws:** recover AppSync resolvers deleted by schema replacement ([63dbb32](https://github.com/ReventlessDev/reventless-core/commit/63dbb32988beb5a84bf08c7b8ffe519f14573d43))
### Features

* **reventless-aws:** add graphqlEnum helper for AppSync enum arguments ([0087235](https://github.com/ReventlessDev/reventless-core/commit/008723590863de53d1ee3ea13d2dcf454d0292a4))


# 3.0.0-alpha.60 (2026-04-16)

### Bug Fixes

* **graphql:** emit input types for nested mutation args; pass dataSourceName on subs ([9dc7107](https://github.com/ReventlessDev/reventless-core/commit/9dc7107328327470396cfe6e1e775846fee98992))


# 3.0.0-alpha.59 (2026-04-16)

### Features

* **subscriptions:** implement GraphQL subscriptions across AWS + in-memory ([a25a3b8](https://github.com/ReventlessDev/reventless-core/commit/a25a3b8928a465b7ba8de7b06e44425e206a1fcd))


# 3.0.0-alpha.58 (2026-04-16)

### Dependency Updates

* **@reventlessdev/reventless-core** updated to `^3.0.0-alpha.51`


# 3.0.0-alpha.57 (2026-04-15)

### Bug Fixes

* **reventless-aws:** detect missing AppSync API in read for pulumi refresh ([f27ba62](https://github.com/ReventlessDev/reventless-core/commit/f27ba628dd4721a6c7d4a25310a95b4239b184f5))


# 3.0.0-alpha.56 (2026-04-15)

### Bug Fixes

* **reventless-aws:** ignore NotFoundException on AppSync resolver delete ([e4e7eff](https://github.com/ReventlessDev/reventless-core/commit/e4e7eff97acfa599a9a370396770ad9a9879dbe7))


# 3.0.0-alpha.55 (2026-04-15)

### Dependency Updates

* **@reventlessdev/reventless-core** updated to `^3.0.0-alpha.50`
* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.35`
* **@reventlessdev/reventless-spec** updated to `^3.0.0-alpha.27`


# 3.0.0-alpha.54 (2026-04-15)

### Bug Fixes

* **platform:** split-API schema routing for Platform-target plugins ([6b4c58d](https://github.com/ReventlessDev/reventless-core/commit/6b4c58dfed15c40db0e70339f0148ff445eb5c6a))


# 3.0.0-alpha.53 (2026-04-15)

### Bug Fixes

* **dcb:** move position filter from FilterExpression to KeyConditionExpression ([2c83b94](https://github.com/ReventlessDev/reventless-core/commit/2c83b941bcb22bf9f7cc2f052a3a4be264132e83))
* **sqs:** cap MessageGroupId at 128 chars using SHA-256 hash ([af246a7](https://github.com/ReventlessDev/reventless-core/commit/af246a71cc6c110a821e8a3cd6180149dbf90b33))
### Features

* zero-touch plugin assembly — generate Plugin.res from folder structure ([73ea654](https://github.com/ReventlessDev/reventless-core/commit/73ea654ab9a73f15ea7e18631e8194bfe0f4580f))


# 3.0.0-alpha.52 (2026-04-13)

### Bug Fixes

* **aws:** include package versions in sourceCodeHash to detect dependency updates ([437937e](https://github.com/ReventlessDev/reventless-core/commit/437937e8a1927cb42899693f7247d7e80c4775c0))
* **aws:** remove legacy stack export names (Phase 5 of dual-api-architecture) ([a9b483d](https://github.com/ReventlessDev/reventless-core/commit/a9b483d5029303425a2892862d394a4253af95cb))
* **aws:** rename AppSync APIs to DomainApi/PlatformApi with Pulumi auto-hash suffix ([38b76a0](https://github.com/ReventlessDev/reventless-core/commit/38b76a0f1579352aa6531008d56bbe01fb604434))


# 3.0.0-alpha.51 (2026-04-13)

### Bug Fixes

* **aws:** fix off-by-one and misleading log messages in AppSync_Resolver_Retrying ([b30a70f](https://github.com/ReventlessDev/reventless-core/commit/b30a70f9a2afe44f67c1ccc6a205e64770141d51))
* **aws:** make AppSync resolver create idempotent on state/AppSync divergence ([85afaa9](https://github.com/ReventlessDev/reventless-core/commit/85afaa9a35d0ea9849edd3d958fde1cbde058d14))


# 3.0.0-alpha.50 (2026-04-13)

### Bug Fixes

* **aws:** co-bundle effect with reventless-aws to fix ESM resolution in Lambda ([29ea07d](https://github.com/ReventlessDev/reventless-core/commit/29ea07d059f09a9844bbad901773c4f5f8046c7f))
* **aws:** prevent resolver replace cascade and fix error display in AppSync_Resolver_Retrying ([7dec70d](https://github.com/ReventlessDev/reventless-core/commit/7dec70d5f3b35930b82bbfbb22e5b0aa66f6784e))


# 3.0.0-alpha.49 (2026-04-13)

### Bug Fixes

* **aws:** correct API routing for DCB/inbound resolvers and AppSync JS runtime compat ([6ef9260](https://github.com/ReventlessDev/reventless-core/commit/6ef926087404a013b0c6e166fa35aa497a3b3050))
* **aws:** defer all AppSync resolver creation into resourcesMaker ([c6c8ba2](https://github.com/ReventlessDev/reventless-core/commit/c6c8ba2878b7ed67965882ddf6d3c468780e88b6))
* **aws:** fall back to .github/layer-arn[-{stack}].txt when REVENTLESS_LAYER_ARN is unset ([98ba46a](https://github.com/ReventlessDev/reventless-core/commit/98ba46a28427b390d81380b069bcf1eec066c1a0))
* **aws:** fix runtime builder bugs and extract archive-building helper ([bdb7dc0](https://github.com/ReventlessDev/reventless-core/commit/bdb7dc0a03aaaccd6e95d649c32028ac2d3026ee))
* **aws:** retry AppSync CreateResolver on schema-propagation 404s ([8e1d19b](https://github.com/ReventlessDev/reventless-core/commit/8e1d19b5d63c3590339d5d281971081d1ed7356f))
* **aws:** route slice builder resolvers to correct API target ([7485159](https://github.com/ReventlessDev/reventless-core/commit/7485159f415d4720dd4e567d2ffef1335db432e6))
* **aws:** update AppSync_AdapterTest to match Platform_ prefix rename ([e6b2dd2](https://github.com/ReventlessDev/reventless-core/commit/e6b2dd212a0c406bd3ae6f7544827b8295ba1325))
### Features

* **api:** use aws-native AppSync Resolver to fix schema propagation race ([7009a65](https://github.com/ReventlessDev/reventless-core/commit/7009a65f115c1dd549c49cf33461537407fecbb6))
### Performance Improvements

* **aws:** skip AppSync schema push when SDL is unchanged ([5b5f30a](https://github.com/ReventlessDev/reventless-core/commit/5b5f30a402f99898739f494528ac0ca47ec1c27d))


# 3.0.0-alpha.48 (2026-04-12)

### Features

* **api:** replace ByIdConnection with Relay-compatible Items query ([1bb7a8d](https://github.com/ReventlessDev/reventless-core/commit/1bb7a8d9e10b2db76714c61f9418cc55fd7ec2ae))
* **commands:** end-to-end CommandResult — synchronous business-rule errors reach the GraphQL client ([c241d74](https://github.com/ReventlessDev/reventless-core/commit/c241d7418205799bdc79472ebbd04f40b392f870))
* **commands:** extend CommandAccepted with entityId and eventCount ([747b85d](https://github.com/ReventlessDev/reventless-core/commit/747b85dc50042124f360627c5489321eea0d26e4))
* **platform:** MakeAsync opt-in for aggregates and DCB slices ([6970d88](https://github.com/ReventlessDev/reventless-core/commit/6970d889fa05e738dbda5d8e450a1dcf927b23b7))
* **platform:** symmetric domain/platform server architecture (Phase 6) ([4bbc88d](https://github.com/ReventlessDev/reventless-core/commit/4bbc88d2dac3b0d3a6099008f3814d6aedf03e29))


# 3.0.0-alpha.47 (2026-04-11)

### Features

* **platform:** add apiTarget routing for deployPlugin (Phase 4a-4d) ([b9b2d75](https://github.com/ReventlessDev/reventless-core/commit/b9b2d754c2fb61854fc5bca8761a0d0acfb89009))


# 3.0.0-alpha.46 (2026-04-10)

### Bug Fixes

* **aws:** wrap hooked api/apiRole in {val} to prevent Pulumi Proxy corruption ([8c071b1](https://github.com/ReventlessDev/reventless-core/commit/8c071b130d1dbe43610ae6cf8d75bb43be0ed7d5))


# 3.0.0-alpha.45 (2026-04-10)

### Features

* **aws:** implement dual-API architecture (Phases 1–3) ([9e11efc](https://github.com/ReventlessDev/reventless-core/commit/9e11efc21bb012552fbe1c1b510664d372f84b96))


# 3.0.0-alpha.44 (2026-04-09)

### Features

* **platform:** add apiEndpoint to platformDeployedInfo, extract Plugin_BuiltHook ([d53cfc5](https://github.com/ReventlessDev/reventless-core/commit/d53cfc5bd33671d2ca539b4eeb45bbaa7b3979e3))


# 3.0.0-alpha.43 (2026-04-09)

### Bug Fixes

* **reventless-aws:** correct sha256 hash constructor binding for SignatureV4 ([0edb56c](https://github.com/ReventlessDev/reventless-core/commit/0edb56c6b66145d501f896e90e597509400b8bd2))


# 3.0.0-alpha.42 (2026-04-09)

### Bug Fixes

* **AppSync:** use deploySchemaWithRetry in updateSchema ([3f741f7](https://github.com/ReventlessDev/reventless-core/commit/3f741f7eb435264f3b7d4ed61aa8f15eb965044f))
### Features

* **AppSync:** add deploySchemaWithRetry for concurrent schema modification handling ([f58f920](https://github.com/ReventlessDev/reventless-core/commit/f58f920af1a396aa71df6d2fe3f57351d3792190))
* **reventless-aws:** add Util_AppSync_Caller for IAM-signed AppSync dispatch ([8c0bc23](https://github.com/ReventlessDev/reventless-core/commit/8c0bc232f215b22c2bee8eac8d36f991ef18d430))


# 3.0.0-alpha.41 (2026-04-07)

### Bug Fixes

* **query-db:** use idField name for DynamoDB attribute definition in GSI ([bd2ab7d](https://github.com/ReventlessDev/reventless-core/commit/bd2ab7db101c6a3e5f89ef268503c90f38d1a453))


# 3.0.0-alpha.40 (2026-04-07)

### Features

* **ppx+querydb:** annotation-driven key design and sort key queries ([dee6de8](https://github.com/ReventlessDev/reventless-core/commit/dee6de84c2d2de5431d064f18ac7132bc8c23110))


# 3.0.0-alpha.39 (2026-04-07)

### Dependency Updates

* **@reventlessdev/reventless-core** updated to `^3.0.0-alpha.39`
* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.26`
* **@reventlessdev/reventless-spec** updated to `^3.0.0-alpha.21`


# 3.0.0-alpha.38 (2026-04-06)

### Bug Fixes

* add package-specs to all rescript.json to prevent CJS .js output ([780f1e0](https://github.com/ReventlessDev/reventless-core/commit/780f1e035173b73b17b78466ad01fb69c7cca350))
* **aws:** guard verifyTtl against undefined ttl from Pulumi ([e149204](https://github.com/ReventlessDev/reventless-core/commit/e1492042c9044e40662b643dd2713a3d389a90da))
* **aws:** inject partition key id into DynamoDB items before put ([aa51fb5](https://github.com/ReventlessDev/reventless-core/commit/aa51fb52dff1aff7845c3670394f61eb52c93d80))
* **aws:** safe claims access and GSI IAM permission for AppSync/Lambda ([f0d8324](https://github.com/ReventlessDev/reventless-core/commit/f0d8324693924314a90ad7c79d0837a923fc3197))


# 3.0.0-alpha.37 (2026-04-06)

### Bug Fixes

* DCB runtime — empty tags fallback, tag_composite GSI, stream meta ([4c3a6ad](https://github.com/ReventlessDev/reventless-core/commit/4c3a6ad9f0e1a9fa357a7230d7151ba34a0c116b))
* wire DCB EventCollector and StateViewSlice Lambda pipeline ([846228f](https://github.com/ReventlessDev/reventless-core/commit/846228fc9193a4c344399ecae924241e7944204f))
### Features

* implement [@composite](https://github.com/composite)PartitionTag PPX annotation for multi-field DCB partition keys ([cf26b15](https://github.com/ReventlessDev/reventless-core/commit/cf26b15f639d151451c9aa04d32603ef9d5df315))


# 3.0.0-alpha.36 (2026-04-05)

### Bug Fixes

* DCB runtime — empty tags fallback, tag_composite GSI, stream meta ([4c3a6ad](https://github.com/ReventlessDev/reventless-core/commit/4c3a6ad9f0e1a9fa357a7230d7151ba34a0c116b))
* wire DCB EventCollector and StateViewSlice Lambda pipeline ([846228f](https://github.com/ReventlessDev/reventless-core/commit/846228fc9193a4c344399ecae924241e7944204f))


# 3.0.0-alpha.35 (2026-04-05)

### Bug Fixes

* DCB command pipeline runtime fixes ([9646c97](https://github.com/ReventlessDev/reventless-core/commit/9646c97e7fd86f28d5035d77ff40af66f592e61e))


# 3.0.0-alpha.34 (2026-04-04)

* feat!: add reventless-ppx with @@reventless.spec, @@reventless.behavior, @@reventless.dcbTags ([cb203ec](https://github.com/ReventlessDev/reventless-core/commit/cb203ece5ea3a1b92ba7d1a57d9e12bb6c4c2487))
* feat!: Extension Blueprint pattern with auto-merge and plugin naming ([0856d4d](https://github.com/ReventlessDev/reventless-core/commit/0856d4d2a23b8d5175fd091f90110d4c44927191))
### Features

* add Relay server compliance to GraphQL API ([bd9245d](https://github.com/ReventlessDev/reventless-core/commit/bd9245da87023247643c5fa37cee21b0cde0f61e))
* make Relay connection spec the default for all list queries ([fa8d258](https://github.com/ReventlessDev/reventless-core/commit/fa8d258ddeb30bf02f97b1c1f3cc564e15632e94))

### BREAKING CHANGES

* Example spec files no longer export manual moduleUrl/name/Id
declarations — these are now PPX-generated. Downstream code referencing these
exports is unaffected (same values, different source).
* Platform.Extension.Make returns Extension.Blueprint
instead of Extension.T. Plugin.make ~extensions param type changes
accordingly. Make2/Make3/MakeMulti removed from Platform.T.



# 3.0.0-alpha.33 (2026-04-03)

### Bug Fixes

* resolve pluginRmTableName export and StackReference decoding in Platform ([de8a337](https://github.com/ReventlessDev/reventless-core/commit/de8a337551e6e0f2edad1daa97082e5cc61504c8))
### Features

* migrate AppSync resolvers from VTL to APPSYNC_JS runtime ([22f8c15](https://github.com/ReventlessDev/reventless-core/commit/22f8c15cee7d99859a56e5a6fbc11f9e9ff566c9))


# 3.0.0-alpha.32 (2026-04-02)

### Features

* add tags field to resource and resolvedResource records ([18911e6](https://github.com/ReventlessDev/reventless-core/commit/18911e66aa94e60d4a9b72ba1d1ca84dd3fb1a9f))


# 3.0.0-alpha.31 (2026-04-02)

* feat!: add deploy lifecycle hooks, enrich resource metadata, and add Adapter.make factory ([0a171f4](https://github.com/ReventlessDev/reventless-core/commit/0a171f4b8aec0ee47fd7ee5069adf5d5b194548e))

### BREAKING CHANGES

* Adapter.resource.info replaced with resourceInfo variant type.
Service field values now prefixed with provider namespace (e.g. "aws:DynamoDb").
New required fields on resource/resolvedResource: role, region, resourceType, configuration.



# 3.0.0-alpha.30 (2026-04-02)

### Features

* **aws:** add generic env var and IAM extension point for all Lambdas ([0335fe5](https://github.com/ReventlessDev/reventless-core/commit/0335fe56a0a992ddb7fed0cb768e053bfa9945df))


# 3.0.0-alpha.29 (2026-03-31)

### Bug Fixes

* migrate remaining Console.log calls to unified Logger/EffectLogger ([0216b0d](https://github.com/ReventlessDev/reventless-core/commit/0216b0dde5597b2bc539a960ac86a18071777815))
### Features

* return Plugin.outputs from deployPlugin ([22e59f7](https://github.com/ReventlessDev/reventless-core/commit/22e59f730c5c87dd0e3e8d4cf225d401298759f8))


# 3.0.0-alpha.28 (2026-03-30)

### Features

* add event publish hooks and AWS query interceptor support ([5c4ec59](https://github.com/ReventlessDev/reventless-core/commit/5c4ec598f6cc7115255b4b18c9decf8007630f15))


# [3.0.0-alpha.27](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.26...@reventlessdev/reventless-aws@3.0.0-alpha.27) (2026-03-30)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# [3.0.0-alpha.26](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.25...@reventlessdev/reventless-aws@3.0.0-alpha.26) (2026-03-29)

**Note:** Version bump only for package @reventlessdev/reventless-aws





# [3.0.0-alpha.25](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.23...@reventlessdev/reventless-aws@3.0.0-alpha.25) (2026-03-28)

* refactor!: migrate Lambda entry points from ReScript to plain ESM ([2c1ea8f](https://github.com/ReventlessDev/reventless-core/commit/2c1ea8f1601e2142690b11f8bb0ffc2fd45c7f51))
* feat!: flatten DcbSpec module type into direct Plugin.make parameters ([1c0bc57](https://github.com/ReventlessDev/reventless-core/commit/1c0bc576fcd88b92510900c16f5f117e864d9d7f))
### Features

* add identity propagation and interceptor hook to CommandGenerator pipeline ([37494a5](https://github.com/ReventlessDev/reventless-core/commit/37494a50fe70f8db7d6d35fd733a4fc75eade5bc))

### BREAKING CHANGES

* Lambda Layer entry point paths changed from
*EntryPoint.res.mjs to *EntryPoint.mjs — requires layer rebuild.
* Plugin.make no longer accepts ~dcbSpec=module(DcbSpec).
Pass slice arrays directly instead. Empty arrays can be omitted.



# [3.0.0-alpha.24](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.23...@reventlessdev/reventless-aws@3.0.0-alpha.24) (2026-03-27)

* refactor!: migrate Lambda entry points from ReScript to plain ESM ([2c1ea8f](https://github.com/ReventlessDev/reventless-core/commit/2c1ea8f1601e2142690b11f8bb0ffc2fd45c7f51))
* feat!: flatten DcbSpec module type into direct Plugin.make parameters ([1c0bc57](https://github.com/ReventlessDev/reventless-core/commit/1c0bc576fcd88b92510900c16f5f117e864d9d7f))

### BREAKING CHANGES

* Lambda Layer entry point paths changed from
*EntryPoint.res.mjs to *EntryPoint.mjs — requires layer rebuild.
* Plugin.make no longer accepts ~dcbSpec=module(DcbSpec).
Pass slice arrays directly instead. Empty arrays can be omitted.



# [3.0.0-alpha.23](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.20...@reventlessdev/reventless-aws@3.0.0-alpha.23) (2026-03-27)

### Bug Fixes

* conditionally exclude ID parameter from StateViewSlice GraphQL queries ([43de4b6](https://github.com/ReventlessDev/reventless-core/commit/43de4b667d89235ea03b3e1584070515e10e71de))
* **reventless-aws:** unwrap topicItem in DCB entry point SQS command routing ([0834056](https://github.com/ReventlessDev/reventless-core/commit/083405640d928503e8a56d5d8c7b326ad86d1313))
* feat!: remove resolverConfig from Behavior module type ([6f54015](https://github.com/ReventlessDev/reventless-core/commit/6f54015e3abc1c5c05472c8f54645723a0f5ed28))
* feat!: decouple DCB slices from shared event log union type ([2a40e8d](https://github.com/ReventlessDev/reventless-core/commit/2a40e8dd9babfb88440fcaccde6fb667b60e0ba9))

### BREAKING CHANGES

* Behavior.T no longer requires resolverConfig. Remove it
from all Behavior implementations.
* All DCB slice specs must use `producedEvent`/`consumedEvent`
instead of `module DcbEventLogSpec`. Plugin `DcbSpec` no longer has `type event`
or `with type dcbEvent` constraints.



# [3.0.0-alpha.22](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.20...@reventlessdev/reventless-aws@3.0.0-alpha.22) (2026-03-26)

### Bug Fixes

* conditionally exclude ID parameter from StateViewSlice GraphQL queries ([43de4b6](https://github.com/ReventlessDev/reventless-core/commit/43de4b667d89235ea03b3e1584070515e10e71de))
* **reventless-aws:** unwrap topicItem in DCB entry point SQS command routing ([0834056](https://github.com/ReventlessDev/reventless-core/commit/083405640d928503e8a56d5d8c7b326ad86d1313))


# [3.0.0-alpha.21](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.20...@reventlessdev/reventless-aws@3.0.0-alpha.21) (2026-03-26)

### Bug Fixes

* conditionally exclude ID parameter from StateViewSlice GraphQL queries ([43de4b6](https://github.com/ReventlessDev/reventless-core/commit/43de4b667d89235ea03b3e1584070515e10e71de))
* **reventless-aws:** unwrap topicItem in DCB entry point SQS command routing ([0834056](https://github.com/ReventlessDev/reventless-core/commit/083405640d928503e8a56d5d8c7b326ad86d1313))


# [3.0.0-alpha.20](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.19...@reventlessdev/reventless-aws@3.0.0-alpha.20) (2026-03-23)

* refactor!: streamline component function naming to unified two-function pattern ([06814fd](https://github.com/ReventlessDev/reventless-core/commit/06814fd8589cf05ce8a9f9654552e7d5cd9c6bf2))
* fix(reventless-aws)!: fix DcbEventLog DynamoDB stream event decoding and normalize field names ([c83d38a](https://github.com/ReventlessDev/reventless-core/commit/c83d38abbeb225cf68fdc22a0210da46f249a558))
* fix(reventless-aws)!: resolve DcbEventLogSpec undefined at runtime and add AppSync routing ([85138a3](https://github.com/ReventlessDev/reventless-core/commit/85138a39afe97047ea5f063508994e20544eb780))

### BREAKING CHANGES

* All component function signatures changed. Behavior.decide
now returns result<array<event>, error> instead of using errorHandler callback.
StateChangeSlice type decisionModel renamed to state. Projection.Mapping.map
renamed to project. StateViewSlice.project takes one argument instead of two.

* DynamoDB attribute names changed. Existing event log tables require migration.

* DcbEventLog.Spec now requires `let moduleUrl: string` field.
Add `let moduleUrl: string = %raw(\`import.meta.url\`)` to event log modules.
# [3.0.0-alpha.19](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.17...@reventlessdev/reventless-aws@3.0.0-alpha.19) (2026-03-22)

### Bug Fixes

* **rescript-effect:** use deep imports to avoid loading effect barrel ([1823358](https://github.com/ReventlessDev/reventless-core/commit/18233588d3564d8b4d158b949e734cbb92720fcd))
* **reventless-aws:** use deep effect imports in hand-written handler factories ([7f42d25](https://github.com/ReventlessDev/reventless-core/commit/7f42d25884ddab90fa3e4217ba9ca7db7a664eb3))
* **reventless-aws:** use namespace imports for effect deep paths ([11bedcf](https://github.com/ReventlessDev/reventless-core/commit/11bedcf48400e1be47deac6234680d2959c0b7e1))
* **reventless-aws:** use package specifiers for layer-provided modules ([7fdf04b](https://github.com/ReventlessDev/reventless-core/commit/7fdf04b6757a7006d3e425c881212c15a932f469))
* **reventless-layer-builder:** include [@smithy](https://github.com/smithy) in layer for ESM resolution ([ff7f4ab](https://github.com/ReventlessDev/reventless-core/commit/ff7f4ab4cbcd2fdd203432a48603ee766b662b9e))
* feat(reventless-aws)!: replace esbuild pipeline with compiled ReScript entry points ([6cb3133](https://github.com/ReventlessDev/reventless-core/commit/6cb313323c73a078d0922fa6b977466f61de74ea))

### BREAKING CHANGES

* esbuild removed from dependencies, `makeBundled` and
`makeBundledFromEntryPoint` removed from RuntimeEnvironment_Lambda,
`BundledEnvironment` module type removed from Runtime.
# [3.0.0-alpha.18](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.17...@reventlessdev/reventless-aws@3.0.0-alpha.18) (2026-03-21)

### Bug Fixes

* **rescript-effect:** use deep imports to avoid loading effect barrel ([1823358](https://github.com/ReventlessDev/reventless-core/commit/18233588d3564d8b4d158b949e734cbb92720fcd))
* **reventless-aws:** use deep effect imports in hand-written handler factories ([7f42d25](https://github.com/ReventlessDev/reventless-core/commit/7f42d25884ddab90fa3e4217ba9ca7db7a664eb3))
* **reventless-aws:** use package specifiers for layer-provided modules ([7fdf04b](https://github.com/ReventlessDev/reventless-core/commit/7fdf04b6757a7006d3e425c881212c15a932f469))
# [3.0.0-alpha.17](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.16...@reventlessdev/reventless-aws@3.0.0-alpha.17) (2026-03-20)

### Bug Fixes

* **aws:** make Lambda bundling deterministic to prevent unnecessary redeploys ([049abcd](https://github.com/ReventlessDev/reventless-core/commit/049abcd07e1dd5bc7270a6dd376d57963a2ce841))
* **aws:** reduce Lambda bundle size by externalizing layer packages ([c1a042a](https://github.com/ReventlessDev/reventless-core/commit/c1a042a8304bd303a4e0018954b239e9ec38d2bf))
### Features

* **aws:** add Lambda FunctionUrl bindings and AWS split-api integration tests ([07c7cbe](https://github.com/ReventlessDev/reventless-core/commit/07c7cbeb688cfa8e48d92d7ff37738312493b00a))
* **aws:** export platform component outputs and build admin Plugin aggregate/read model ([fabc069](https://github.com/ReventlessDev/reventless-core/commit/fabc069233dcf07c4eba8934868117bfe92ad59a))
* **aws:** expose api/apiRole in Platform.T and remove unused MakeBundled modules ([a3be4cc](https://github.com/ReventlessDev/reventless-core/commit/a3be4cc5dc6041fb70c8e44a9e48f0a4f730242a))
* **aws:** implement bundled DCB CommandTopic, Heartbeat, and EP fix ([4ae72ec](https://github.com/ReventlessDev/reventless-core/commit/4ae72ec20d7ea1941e9b02dc7f06461c5fff06c4))
* **aws:** implement split API and fix bundled handler issues ([a3dfa79](https://github.com/ReventlessDev/reventless-core/commit/a3dfa79612eca4c4f57fabac7768f7bbda511eae))
* **aws:** replace CallbackFunction with bundled Lambda handlers ([6f6200b](https://github.com/ReventlessDev/reventless-core/commit/6f6200b0796e5f414493f50fd2f13dd6c7871ef4))
* **interop:** add component-level resolved output types and export plugin outputs from deployPlugin ([b502cbf](https://github.com/ReventlessDev/reventless-core/commit/b502cbf189f024f8bb3fd19a75bf5d76c7de2236))
# [3.0.0-alpha.16](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.15...@reventlessdev/reventless-aws@3.0.0-alpha.16) (2026-03-17)

### Bug Fixes

* add @aws-sdk/client-appsync dep and fix ESM Component import ([aec0dcd](https://github.com/ReventlessDev/reventless-core/commit/aec0dcd73787ed9d988223c72ffd82d423f834a5))
* **reventless-aws:** resolve Pulumi deploy-time issues ([f0ce675](https://github.com/ReventlessDev/reventless-core/commit/f0ce6751cb3ac829c674991784c5f23cb45a991b))
### Features

* **reventless-aws:** implement per-plugin deployment with runtime schema stitching ([f16714c](https://github.com/ReventlessDev/reventless-core/commit/f16714c5d2b3ad869863ac30dc55ef3e1570bf4f))
# [3.0.0-alpha.15](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.14...@reventlessdev/reventless-aws@3.0.0-alpha.15) (2026-03-16)

* feat!: unify DCB and Aggregate command generation paths ([8c9bbad](https://github.com/ReventlessDev/reventless-core/commit/8c9bbad14082e7b696da35f5abb337520b1c8683))
* feat!: replace Core component with Platform_Admin, rename schema prefix Core_ → Admin_ ([940263d](https://github.com/ReventlessDev/reventless-core/commit/940263d8b39e28f4c874af3b0335ae81444928c4))
### Features

* internalize scheduler, Core, and setup in Platform.makePlatform ([ce3e1b6](https://github.com/ReventlessDev/reventless-core/commit/ce3e1b60e8ffdbab1a6b5cd08d73f5e907726481))
* read version from package.json, make cloner opt-in, log platform version ([d8216a1](https://github.com/ReventlessDev/reventless-core/commit/d8216a1d569064ca14eff6e0c3be86923e5b84ad))

### BREAKING CHANGES

* DCB mutation return value changes from "ok" to a UUID.

* GraphQL/MCP field names change from Core_ to Admin_
prefix (e.g. Core_Plugin → Admin_Plugin). makePlatform no longer accepts
~extensionPoints, ~aggregates, ~readModels, ~dcbSpec parameters.
# [3.0.0-alpha.14](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.13...@reventlessdev/reventless-aws@3.0.0-alpha.14) (2026-03-14)

### Bug Fixes

* eliminate Obj.magic from Platform DcbSpec boundaries ([135888b](https://github.com/ReventlessDev/reventless-core/commit/135888b226727d7ed8cc1e364e242b12071e107a))
### Features

* add optional DCB spec support to Core module and consolidate builder helpers ([06a5e6f](https://github.com/ReventlessDev/reventless-core/commit/06a5e6f2eeadbabd20fb7197318d760b91c34925))
* implement hybrid API/MCP schema split (core vs plugins) ([4f84866](https://github.com/ReventlessDev/reventless-core/commit/4f848667c0814533b2f3a294350c4310c61d9fc7))
# [3.0.0-alpha.13](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.12...@reventlessdev/reventless-aws@3.0.0-alpha.13) (2026-03-12)

### Features

* capitalize and prefix Core_ on GraphQL/MCP queries and mutations ([769420b](https://github.com/ReventlessDev/reventless-core/commit/769420b47ce35aba46d248d1529f7c72c7df9c0e))
* unify schema generation pipeline across GraphQL and MCP protocols ([84e05ae](https://github.com/ReventlessDev/reventless-core/commit/84e05aeca8c13000040d1230502b07350ab5daeb))
# [3.0.0-alpha.12](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.11...@reventlessdev/reventless-aws@3.0.0-alpha.12) (2026-03-12)

### Features

* **deps:** upgrade rescript to 12.2 and migrate Belt usages to stdlib ([eaa96ea](https://github.com/ReventlessDev/reventless-core/commit/eaa96ea61ca40d61573fb5fe2002a1f73d43ce3e))
# [3.0.0-alpha.11](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.9...@reventlessdev/reventless-aws@3.0.0-alpha.11) (2026-03-08)

### Bug Fixes

* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add AWS event history handlers and pagination for MCP resources ([33f6e39](https://github.com/ReventlessDev/reventless-core/commit/33f6e3910d50cfbe03c9d2d2ed2ea97b92ab7501))
* add effect-based handlers with Effect service injection at dispatch ([7ab3b3e](https://github.com/ReventlessDev/reventless-core/commit/7ab3b3e8a48890f2248b113328914755f604c07e))
* add MCP server layer for AI-native access to Reventless ([4b288bc](https://github.com/ReventlessDev/reventless-core/commit/4b288bce2fc17c28c32c6778028becb0cde4c544))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* auto-generate GraphQL mutations for InboundTranslationSlice ([7011fd2](https://github.com/ReventlessDev/reventless-core/commit/7011fd29f3029f001aa94fa78eb4f6b34d45451e))
* fix GraphQL SDL generation — correct naming, typed returns, and aggregate mutations ([ac93318](https://github.com/ReventlessDev/reventless-core/commit/ac933182dcd238b5f02ed98d1ddf03bb52b2c109))
* harmonize error handling and retry with Effect across all AWS adapters ([a817bde](https://github.com/ReventlessDev/reventless-core/commit/a817bde2fbbda314ebdbc69aee17de717ee059ed))
* lift AWS runtime handlers into pure Effect pipelines ([136f1c0](https://github.com/ReventlessDev/reventless-core/commit/136f1c0712a65e46d4be292c42b1d02babcc2f1b))
* make Logger injectable at Platform level and replace Console.log in runtime builders ([5c5dd5b](https://github.com/ReventlessDev/reventless-core/commit/5c5dd5bc07c14c13a9fc5d857d26387e14d06dd6))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
* replace timestamp-based sequenceNr with integer sequence numbers and optimistic locking ([50b7d3e](https://github.com/ReventlessDev/reventless-core/commit/50b7d3e9901daafc6dff8c9492a789bc700e9099))
# [3.0.0-alpha.10](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.9...@reventlessdev/reventless-aws@3.0.0-alpha.10) (2026-03-08)

### Bug Fixes

* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add AWS event history handlers and pagination for MCP resources ([33f6e39](https://github.com/ReventlessDev/reventless-core/commit/33f6e3910d50cfbe03c9d2d2ed2ea97b92ab7501))
* add effect-based handlers with Effect service injection at dispatch ([7ab3b3e](https://github.com/ReventlessDev/reventless-core/commit/7ab3b3e8a48890f2248b113328914755f604c07e))
* add MCP server layer for AI-native access to Reventless ([4b288bc](https://github.com/ReventlessDev/reventless-core/commit/4b288bce2fc17c28c32c6778028becb0cde4c544))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* auto-generate GraphQL mutations for InboundTranslationSlice ([7011fd2](https://github.com/ReventlessDev/reventless-core/commit/7011fd29f3029f001aa94fa78eb4f6b34d45451e))
* fix GraphQL SDL generation — correct naming, typed returns, and aggregate mutations ([ac93318](https://github.com/ReventlessDev/reventless-core/commit/ac933182dcd238b5f02ed98d1ddf03bb52b2c109))
* harmonize error handling and retry with Effect across all AWS adapters ([a817bde](https://github.com/ReventlessDev/reventless-core/commit/a817bde2fbbda314ebdbc69aee17de717ee059ed))
* lift AWS runtime handlers into pure Effect pipelines ([136f1c0](https://github.com/ReventlessDev/reventless-core/commit/136f1c0712a65e46d4be292c42b1d02babcc2f1b))
* make Logger injectable at Platform level and replace Console.log in runtime builders ([5c5dd5b](https://github.com/ReventlessDev/reventless-core/commit/5c5dd5bc07c14c13a9fc5d857d26387e14d06dd6))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
# [3.0.0-alpha.9](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.8...@reventlessdev/reventless-aws@3.0.0-alpha.9) (2026-03-03)

### Features

* **api:** implement Api component with GraphQL fragment generation and schema stitching ([c882d3a](https://github.com/ReventlessDev/reventless-core/commit/c882d3aae8722cf6cbe9b4fbf9518d9f434ce06a))
* **platform:** expose Plugin, Core, makeScheduler, makePlatform via Platform.T ([0df4bf3](https://github.com/ReventlessDev/reventless-core/commit/0df4bf333ea4f9c0e51e96df1ad0da4ab471ffe8))
# [3.0.0-alpha.8](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.7...@reventlessdev/reventless-aws@3.0.0-alpha.8) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws

# [3.0.0-alpha.7](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.6...@reventlessdev/reventless-aws@3.0.0-alpha.7) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-aws

# [3.0.0-alpha.6](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.5...@reventlessdev/reventless-aws@3.0.0-alpha.6) (2026-03-01)

* feat(reventless-spec)!: swap namespaces — spec→Reventless, core→ReventlessCore ([0fcf24e](https://github.com/ReventlessDev/reventless-core/commit/0fcf24e3fc1dcc88e9ee741dc99eb7bd726f9fd7))
* feat(reventless-core)!: rename package from @reventlessdev/reventless to @reventlessdev/reventless-core ([5e93146](https://github.com/ReventlessDev/reventless-core/commit/5e9314692b5b5d60beee187564ba94bc9fd46c05))
### Features

* **rescript-effect:** Effect library bindings + stream-based framework handlers ([#30](https://github.com/ReventlessDev/reventless-core/issues/30)) ([f2ca5cf](https://github.com/ReventlessDev/reventless-core/commit/f2ca5cf3d56d66a9f4ab56b543d7bf82e48448dd))
* **reventless-aws:** implement AWS StateViewSlice_Builder with DynamoDB/AppSync adapters ([04cc0f3](https://github.com/ReventlessDev/reventless-core/commit/04cc0f351ec4d8d18ec6eae8a7b81783ed9ecb83))

### BREAKING CHANGES

* ReventlessSpec namespace renamed to Reventless; the reventless-core
package namespace renamed from Reventless to ReventlessCore.
All usages of ReventlessSpec.* must be updated to Reventless.*;
all usages of Reventless.* (core) in dependent packages must be updated to ReventlessCore.*

* package renamed for consistency with sibling packages
and the repository name. ReScript namespace "Reventless" is unchanged —
no source code updates required.

- git mv reventless/reventless → reventless/reventless-core
- package.json and rescript.json name updated to @reventlessdev/reventless-core
- reventless-aws and reventless-local dependency references updated
- Root package.json and rescript.json renamed to "reventless-monorepo" to
  avoid name collision that caused ReScript to skip building the sub-package
- Updated recompiled .res.mjs output files with new relative import paths
# [3.0.0-alpha.5](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.4...@reventlessdev/reventless-aws@3.0.0-alpha.5) (2026-02-18)

### Bug Fixes

* **dcb:** update js file and update uuid dependency ([b6e68e7](https://github.com/ReventlessDev/reventless-core/commit/b6e68e7c05d1c763ab2ccee3269e05c5362a82b6))
### Features

* **dcb:** add DynamoDB adapter with dynamic GSI generation ([820aa82](https://github.com/ReventlessDev/reventless-core/commit/820aa82e116774c77bf3abdb2228232e67cfa4c3))
* **dcb:** integrate DCB into Plugin component ([f44c2bf](https://github.com/ReventlessDev/reventless-core/commit/f44c2bf21d13a22c64e1b49829d04ebe34aece71))
* **dcb:** shared event log and schema-based command routing per plugin ([2464ae4](https://github.com/ReventlessDev/reventless-core/commit/2464ae41f589cc0a224de2f81e186091700d91ee))
# [3.0.0-alpha.4](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.3...@reventlessdev/reventless-aws@3.0.0-alpha.4) (2026-02-14)

**Note:** Version bump only for package @reventlessdev/reventless-aws

# [3.0.0-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.2...@reventlessdev/reventless-aws@3.0.0-alpha.3) (2026-02-13)

* refactor!: remove AWS dependencies from reventless core package ([bc2c4af](https://github.com/ReventlessDev/reventless-core/commit/bc2c4aff85af4f83b9d131584845260b060db647))

### BREAKING CHANGES

* Builder functions now require explicit resourceNaming and runtimeOps parameters
# [3.0.0-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.1...@reventlessdev/reventless-aws@3.0.0-alpha.2) (2026-02-12)
### Bug Fixes

* remove all ReScript compiler warnings across packages ([a943a21](https://github.com/ReventlessDev/reventless-core/commit/a943a2107aac1a2b27a72ffe3aab9bd15e61b6c0))

# [3.0.0-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-aws@3.0.0-alpha.0...@reventlessdev/reventless-aws@3.0.0-alpha.1) (2026-02-12)
### Bug Fixes

* exclude private packages from versioning and automate doc CHANGELOG updates ([7581d78](https://github.com/ReventlessDev/reventless-core/commit/7581d78e9825fa6d837da8a136b361dee821660f))

# 3.0.0-alpha.0 (2026-02-12)
### Bug Fixes

* **publish:** add publishConfig to packages for GitHub Package Registry ([987a00a](https://github.com/ReventlessDev/reventless-core/commit/987a00af049fed112aa91fd53d8fad719cd80c94))
### Code Refactoring

* rename Behaviour to Behavior (British to American spelling) ([6575f44](https://github.com/ReventlessDev/reventless-core/commit/6575f4415fa0fb27472f3520038f158dd624da03))
### Reverts

* Revert "reventless-aws: configure QueryEngine_DynamoDb to use ConsistentRead" ([9bd8457](https://github.com/ReventlessDev/reventless-core/commit/9bd84579973a5ff5cf0e3a8902dbd341c696c1fd))
* Revert "reventless & reventless-aws: add lambdas to component resources array (#101)" ([ee1e03f](https://github.com/ReventlessDev/reventless-core/commit/ee1e03fed9c95a055f22814f545e0046fc2fa044)), closes [#101](https://github.com/ReventlessDev/reventless-core/issues/101)
* Revert "wrap Lambda.CallbackFunction param policies into Pulumi.Input" ([b023c23](https://github.com/ReventlessDev/reventless-core/commit/b023c23ef8f252b00796a062826daabd519f7cac))
* Revert "reventless-aws: add func resource to CommandGenerator, CommandTopic, Counter, EventCollector adapters" ([2b287ba](https://github.com/ReventlessDev/reventless-core/commit/2b287ba446dabfa9d78c3bcd8de49abfea84b0ba))
### BREAKING CHANGES

* All references to Behaviour module must be updated to Behavior
