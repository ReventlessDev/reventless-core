# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

# 3.0.0-alpha.377 (2027-01-02)

### Bug Fixes

* **aws:** a deployed view stores its rows in their written form, so a price keeps its amount ([e07c32d](https://github.com/ReventlessDev/reventless-core/commit/e07c32d6fcb1ba79512f1936d7824f8154927874))


# 3.0.0-alpha.376 (2027-01-02)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.375 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.374 (2027-01-01)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.373 (2027-01-01)

### Bug Fixes

* **aws:** an AWS deploy refuses a plugin whose events have old versions until its functions read them, and the shape check refuses a first upcast while production's branch holds no record ([2ba1500](https://github.com/ReventlessDev/reventless-core/commit/2ba1500c04274e720494d5b513858e68118edaa0))
* **aws:** each deployed function that reads or stores an app's event is tested with one of an old version, and the side effect, the event mapper and the shells' archive root are fixed on the way ([a4ae676](https://github.com/ReventlessDev/reventless-core/commit/a4ae676bf76db3e49ba6338f7f2fc474285076bf))
* **core:** a plugin's event versions apply to its own slices' log only, an old event without details that gained one is read, and a deployed view throws on an event newer than its code ([8c82e26](https://github.com/ReventlessDev/reventless-core/commit/8c82e26c51eef9e245f63ea891050cc6dc6827b4))
* **core:** the first command a process takes is logged without its personal values: the formatters learn which fields are personal before the command is printed, where they learned it only as it was decoded ([569aa9a](https://github.com/ReventlessDev/reventless-core/commit/569aa9a94411da4443ae644b1e322b49f63b48d3))
* **core:** the registry's commands and the plugin extension point's messages heal on read again, a command refused only by a value's rule is not retried, and the shape check accepts changes stored events read through ([bb57061](https://github.com/ReventlessDev/reventless-core/commit/bb57061224b6f6b2d972cfe36531d8857d7e7d9a))
### Features

* **core:** a corrected upcast sets aside the snapshots built through the wrong one, and the shape check names the events whose views are to be rebuilt ([c327c30](https://github.com/ReventlessDev/reventless-core/commit/c327c30da1f3d4625cfb7793116e80ba13e4dc1a))
* **core:** an event whose type has old versions is stamped with its current version as it reaches its log ([65adfd5](https://github.com/ReventlessDev/reventless-core/commit/65adfd5eea1536f227b717cc13953a01e9bb1a09))
* **gwt:** a scenario gives a stored event of an old version as raw JSON, read through the plugin's versions as the runtime reads it ([662aedb](https://github.com/ReventlessDev/reventless-core/commit/662aedb27c0a84218c736ac88c560f3260bbb459))
* **local:** a local store keeps the event shapes its logs were last started with, and a start whose code cannot read them is refused and names the reset ([6229a0b](https://github.com/ReventlessDev/reventless-core/commit/6229a0b4ecd679ce6e9b4f990b15ea5cb93e6830))
* **ppx:** a <Spec>_Versions.res file holds an event's old versions, and the generated Plugin.res lists and registers every one of them ([908f2bd](https://github.com/ReventlessDev/reventless-core/commit/908f2bdfd1eaf46b28ff8a2bf4a424d5cf164278))
* **ppx:** a pinned stored name ([@as](https://github.com/as)) is the name the PPX's passes judge a field by: a field pinned to an id name is tagged, a pinned list takes its key and a [@pii](https://github.com/pii) subject its name from the stored name ([12c04b8](https://github.com/ReventlessDev/reventless-core/commit/12c04b8ef213e7abaf65796686505ca70e9e1ad3))


# 3.0.0-alpha.372 (2026-12-26)

### Bug Fixes

* **core:** view, projection and error log lines withhold marked fields ([1a0a412](https://github.com/ReventlessDev/reventless-core/commit/1a0a412bbcbe2924588d2a401ae0a438374e3712))
* **local:** an automation's waiting items survive a restart ([2e48fbf](https://github.com/ReventlessDev/reventless-core/commit/2e48fbfb6c49f7612de613b5a2eb21b858c666ad))
* **local:** unfinished outgoing calls survive a restart and are retried ([bfb718b](https://github.com/ReventlessDev/reventless-core/commit/bfb718b15a73658fbf13dbc8c93be453e2babcfa))


# 3.0.0-alpha.371 (2026-12-09)

### Bug Fixes

* **core:** a command sent past the mutation takes its moment from its meta ([de00379](https://github.com/ReventlessDev/reventless-core/commit/de00379c97512516b3e910bd9064e86950e60640))


# 3.0.0-alpha.370 (2026-12-08)

### Bug Fixes

* **spec:** an id an event holds only in a list is no partition key ([6b98d26](https://github.com/ReventlessDev/reventless-core/commit/6b98d26d728349d7db0cba219c3e0b2cfd613a98))


# 3.0.0-alpha.369 (2026-12-07)

### Features

* **automation:** an automation works through a view's rows while a time lasts ([e95920c](https://github.com/ReventlessDev/reventless-core/commit/e95920c73d5c1e25851780f14b7e3c8958ad80e4))


# 3.0.0-alpha.368 (2026-12-07)

### Bug Fixes

* **spec:** a key a decision reads whole is another entity's, for its partition ([3d72e5c](https://github.com/ReventlessDev/reventless-core/commit/3d72e5c87e77533a97037a5a305d8e09ec3e9cc6))


# 3.0.0-alpha.367 (2026-12-07)

### Features

* **local:** two systems may each keep a read model of one name ([6ce9090](https://github.com/ReventlessDev/reventless-core/commit/6ce90907b6263f895631b0d881bd9514c1cce182))


# 3.0.0-alpha.366 (2026-12-06)

### Features

* **core:** one inbound translation takes several messages ([c4cfd53](https://github.com/ReventlessDev/reventless-core/commit/c4cfd5324af1317f2ae79ba858f753e794d0de1d))


# 3.0.0-alpha.365 (2026-12-06)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.364 (2026-12-05)

### Features

* **core:** a logged message is a record with stated fields ([9bad8f8](https://github.com/ReventlessDev/reventless-core/commit/9bad8f825a142bed6f0640edd192717709e5569d))
* **local:** the platform API says what the platform provisions ([1b57da0](https://github.com/ReventlessDev/reventless-core/commit/1b57da0638de626e6f40998e0d87226939146cd1))


# 3.0.0-alpha.363 (2026-12-03)

### Features

* **registration:** invitations are gated by who may invite, can be resent and withdrawn, and are listed ([544c46b](https://github.com/ReventlessDev/reventless-core/commit/544c46bf356bbf9a1cfb52f641d8cae86066aa1c))


# 3.0.0-alpha.362 (2026-12-03)

### Features

* **seed:** a play posts a device's step through its door ([62eb59d](https://github.com/ReventlessDev/reventless-core/commit/62eb59d4b1dccae252ede22c941f96a3f795505d))


# 3.0.0-alpha.361 (2026-12-03)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.360 (2026-12-02)

### Features

* **spec:** a command keeps where its request came from ([0e99e79](https://github.com/ReventlessDev/reventless-core/commit/0e99e7913a4f26d42c91e2ac8508ed7f6ec03cf4))
* **spec:** a command knows when, and in which language, it was sent ([b35abdb](https://github.com/ReventlessDev/reventless-core/commit/b35abdb885d479a1cfcda0cd6213d2643164b8e6))


# 3.0.0-alpha.359 (2026-11-30)

### Features

* **values:** a value type's words in code are English, other languages are catalogues ([30ce800](https://github.com/ReventlessDev/reventless-core/commit/30ce800ae9d0f2fb9292f01ebd75812a6e4795c4))
* **views:** a stored row is read and written by its shape, not its value rules ([9fde3a6](https://github.com/ReventlessDev/reventless-core/commit/9fde3a6b8819a2b87e0624e7f24500a416aa0dbd))


# 3.0.0-alpha.358 (2026-11-29)

### Features

* **platform:** publish each value type a plugin's fields are of ([12fe41a](https://github.com/ReventlessDev/reventless-core/commit/12fe41ad8b7eff6bc7427a0ba36c5ce6f1a4968b))
* **semantic:** a recorded event is read by its shape, not its value rules ([f48e668](https://github.com/ReventlessDev/reventless-core/commit/f48e6683a5f39393fdd72a25bee1728658e89567))
* **semantic:** a refused value says why, with its rule ([4d9cd1c](https://github.com/ReventlessDev/reventless-core/commit/4d9cd1c6d133568077ebcc2c718a6d74d5d26545))
* **semantic:** a value type anyone may declare, its rules written as data ([7c3898a](https://github.com/ReventlessDev/reventless-core/commit/7c3898a7dd177230bea87cb56e372bf940bb3f9a))
* **semantic:** an email, a phone number and a person's name are personal by their type ([8e25c80](https://github.com/ReventlessDev/reventless-core/commit/8e25c803cf9e516768def1dafcf8ec8a8eca7173))


# 3.0.0-alpha.357 (2026-11-27)

### Features

* **dcb:** a decision reads a small kind of event whole ([ec618b4](https://github.com/ReventlessDev/reventless-core/commit/ec618b47f185f72a202391bb7a0c2e4d48a5c932))


# 3.0.0-alpha.356 (2026-11-26)

### Features

* **core:** a read model's schema lists the fields the server orders the whole list by ([6bc98ca](https://github.com/ReventlessDev/reventless-core/commit/6bc98ca69d64c90d57e61b443e09d5a9eb16f1d1))
* **core:** a store says how it orders, and a read model sorts by every plain field where it can ([f1fd83b](https://github.com/ReventlessDev/reventless-core/commit/f1fd83b13665419a51d7142f9220d39877faee40))
* **core:** an ordered list pages by value and id, rows without a value last ([458f2cb](https://github.com/ReventlessDev/reventless-core/commit/458f2cbc1358dea47427323f5b5623907bbf9534))


# 3.0.0-alpha.355 (2026-11-25)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.354 (2026-11-24)

### Features

* **spec:** a reference code is made by the platform and found by its value ([41c8e83](https://github.com/ReventlessDev/reventless-core/commit/41c8e83b507e9cd5222394472cfee360d836a49b))


# 3.0.0-alpha.353 (2026-11-23)

### Features

* **spec:** energy is power held over time ([a3a0f54](https://github.com/ReventlessDev/reventless-core/commit/a3a0f54a729db884bbdeecd4371ed7b4be1b821c))


# 3.0.0-alpha.352 (2026-11-23)

* feat(core)!: a door open to visitors keeps no audit log ([1ff2c23](https://github.com/ReventlessDev/reventless-core/commit/1ff2c23fca3b66479d76e2d4e92b24ad6f45e94a))
### Features

* **aws:** a view for visitors has a limit of its own, and a door allows 20 an hour ([3eeef52](https://github.com/ReventlessDev/reventless-core/commit/3eeef52292be1c8f19598e84654cf59ca5389136))
* **core:** a plugin with doors for visitors counts their requests in a view its operators read ([a8e7612](https://github.com/ReventlessDev/reventless-core/commit/a8e76126ed5d3476c09fdd3f2b4a51cc2288f6e0))

### BREAKING CHANGES

* <Plugin>_<Slice>Audit, …Audits, …AuditsByIds and
…AuditsRefs are gone for an inbound translation whose door is open to
visitors.



# 3.0.0-alpha.351 (2026-11-23)

### Bug Fixes

* **live:** a live update carries a trail's dates as a read returns them ([83e857f](https://github.com/ReventlessDev/reventless-core/commit/83e857fb5fae64c869f7b4e973e47439b6b739a3))


# 3.0.0-alpha.350 (2026-11-22)

### Bug Fixes

* **core:** the money type's description is one line, and the shop's GraphQL contract carries it ([f3bd42c](https://github.com/ReventlessDev/reventless-core/commit/f3bd42c66419209ce2eb6385273fc14d632263eb))
### Features

* **spec:** money is written down as people say it, and counted in minor units inside ([0588a5a](https://github.com/ReventlessDev/reventless-core/commit/0588a5ac4542930d518985764aaaeecf2356e4c9))


# 3.0.0-alpha.349 (2026-11-22)

### Bug Fixes

* **aws:** a fingerprint key too short to use is refused at the platform's deploy ([09d2e8a](https://github.com/ReventlessDev/reventless-core/commit/09d2e8a54dd6074d93a0212d834f52f46d4727d9))


# 3.0.0-alpha.348 (2026-11-22)

### Bug Fixes

* **spec:** a limit with a fraction or a trailing word is refused ([94a019e](https://github.com/ReventlessDev/reventless-core/commit/94a019e0255c2c845c8bcec3e6445dac725487ff))
### Features

* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **aws:** the shell learns where to sign up from a file the plugin stack writes ([716638e](https://github.com/ReventlessDev/reventless-core/commit/716638e72d8e135e3c674d119f51beaf4ae7cdbf))
* **core:** a view's schema says what its trail offers ([dceb5bf](https://github.com/ReventlessDev/reventless-core/commit/dceb5bfcf00e43f95319d5978a9cd1d055747113))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))
* **registration:** the shell is told how a role starts, and how to open and close it ([4ce8b28](https://github.com/ReventlessDev/reventless-core/commit/4ce8b28967d90f918e97ea79800f8863b48cccbc))


# 3.0.0-alpha.347 (2026-11-22)

### Bug Fixes

* **spec:** a limit with a fraction or a trailing word is refused ([94a019e](https://github.com/ReventlessDev/reventless-core/commit/94a019e0255c2c845c8bcec3e6445dac725487ff))
### Features

* **aws:** registration mail is capped per day, and an operator is told ([7d9c320](https://github.com/ReventlessDev/reventless-core/commit/7d9c3209ec5ef96bfd5948ebe2d9a2953f487958))
* **aws:** the shell learns where to sign up from a file the plugin stack writes ([716638e](https://github.com/ReventlessDev/reventless-core/commit/716638e72d8e135e3c674d119f51beaf4ae7cdbf))
* **registration:** a sign-up is checked for a person, with Cloudflare Turnstile on AWS ([e488649](https://github.com/ReventlessDev/reventless-core/commit/e48864909983219d18218b27ca40def8d96be4b3))
* **registration:** the shell is told how a role starts, and how to open and close it ([4ce8b28](https://github.com/ReventlessDev/reventless-core/commit/4ce8b28967d90f918e97ea79800f8863b48cccbc))


# 3.0.0-alpha.346 (2026-11-22)

### Bug Fixes

* **core:** numeric fields compare as numbers, and a state's date lists the rows that entered it ([a575c35](https://github.com/ReventlessDev/reventless-core/commit/a575c3541f0ff2f44d266b2cb6baea8c070977dc))
### Features

* **aws:** a trail's opted-in states are DynamoDB indexes the list door queries ([5cb84bc](https://github.com/ReventlessDev/reventless-core/commit/5cb84bcf23da2afbbb4d81965e2b6780ef6f1541))
* **core:** a view reads its trail's dates over GraphQL ([76bb419](https://github.com/ReventlessDev/reventless-core/commit/76bb4190974e56de217e34e077a5a680c4649f26))
* **core:** derive each state's entry dates from a lifecycle trail ([c21ec0a](https://github.com/ReventlessDev/reventless-core/commit/c21ec0aed905bafcc5cbaa2b41a7ff93c55b38b0))
* **core:** filter and sort a view by its trail's opted-in dates ([5cf4392](https://github.com/ReventlessDev/reventless-core/commit/5cf43928492dd7255e3576c3fcc0250971e3cc70))


# 3.0.0-alpha.345 (2026-11-21)

### Features

* **local:** a refused start says why as data ([2771ca2](https://github.com/ReventlessDev/reventless-core/commit/2771ca2e4932f6d3c0836e6f3a9265c4e764b0e4))


# 3.0.0-alpha.344 (2026-11-21)

### Bug Fixes

* **core:** an outbound translation reaches the aggregate it names, and decides on the events it reacts to ([28a520b](https://github.com/ReventlessDev/reventless-core/commit/28a520b2e845b099b29b0913fbc863d5d4824768))
### Features

* **gwt:** a flow says who acts, reacts once, and starts after another ([1cae4fc](https://github.com/ReventlessDev/reventless-core/commit/1cae4fcc3d0a3c2743efaba0ea876ff3e02664ec))


# 3.0.0-alpha.343 (2026-11-20)

### Bug Fixes

* **core:** an outbound translation keeps its claim while it translates ([56672a9](https://github.com/ReventlessDev/reventless-core/commit/56672a9db0261a53a30f10071fe64670d1ff2373))


# 3.0.0-alpha.342 (2026-11-19)

### Bug Fixes

* **aws:** an outbound translation's row is claimed before it is translated ([8c4390f](https://github.com/ReventlessDev/reventless-core/commit/8c4390f8433e326166329005322c81eab9c0faf9))
* **core:** a projection's action line carries the ids of the event it came from ([b7c35a3](https://github.com/ReventlessDev/reventless-core/commit/b7c35a3cd14c3f61f92a9d70e8fac4f9e7427dec))
### Features

* **dcb:** a cross-partition read checks it saw every event its fence counted ([3c9f343](https://github.com/ReventlessDev/reventless-core/commit/3c9f34374c49834923a17432aab9c41672232108))
* **dcb:** a pair's events are read across partitions, its hits fetched in batches ([636b9e7](https://github.com/ReventlessDev/reventless-core/commit/636b9e7cdc85c31fe2aa9ca8909fc439f446536d))
* **dcb:** a pair's writers keep a fence of the reader's, and the reader checks it ([a347a14](https://github.com/ReventlessDev/reventless-core/commit/a347a1412da4db3ecbf2c68cfb8dc1377f9a5bc2))
* **dcb:** a slice can mark its own key on a consumed event to read it across partitions ([bf380ee](https://github.com/ReventlessDev/reventless-core/commit/bf380eeffeed7a1d29ef114c8f8e500a6af306d4))
* **dcb:** an append checks a cross-partition fence's count, not its position ([86f60cd](https://github.com/ReventlessDev/reventless-core/commit/86f60cd889a2a70346223a8669224d4d756f6455))
* **spec:** a field holds a quantity in its unit, and a price per unit is money ([b35c911](https://github.com/ReventlessDev/reventless-core/commit/b35c911b5c18e5c973e18494887e19a1dcd622d3))


# 3.0.0-alpha.341 (2026-11-16)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.340 (2026-11-16)

### Bug Fixes

* **aws:** a new plugin stack's preview no longer waits for the DCB command Lambda ([175f61b](https://github.com/ReventlessDev/reventless-core/commit/175f61b6b5a5f9c81de28de1c238ed5231a95a80))
* **dcb:** a partition is a key every event the slice writes carries ([5dae458](https://github.com/ReventlessDev/reventless-core/commit/5dae458443e9dafc119a941962194e315b3c051e))
* **dcb:** no composite-read warning for a query that fans out ([67b38e5](https://github.com/ReventlessDev/reventless-core/commit/67b38e51c8d6156f52ab5f969987bf2393c573d6))


# 3.0.0-alpha.339 (2026-11-15)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.338 (2026-11-12)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.337 (2026-11-11)

### Features

* **local:** a mail is written in the language of the account it goes to ([71cfabc](https://github.com/ReventlessDev/reventless-core/commit/71cfabc26bcb2ad94e53d9d99c949e7755e0753a))
* **local:** how far each language is translated, and the release gate ([889cf94](https://github.com/ReventlessDev/reventless-core/commit/889cf9470fcef1a9470557a959a368887b6c6165))
* **ppx:** [@plural](https://github.com/plural) names a view's plural and an uploadable field's store ([a6a0fb0](https://github.com/ReventlessDev/reventless-core/commit/a6a0fb085ca528afafafd78b23fbb84c6823fcd1))
* **ppx:** [@singular](https://github.com/singular) names a view's singular where the English rule is wrong ([1f114a4](https://github.com/ReventlessDev/reventless-core/commit/1f114a4a5d8857596f61e009e24718fb59c9c23d))
* **registration:** a visitor's mails are written in the language they asked in ([b677e08](https://github.com/ReventlessDev/reventless-core/commit/b677e08cafe11af28cf917270f9ae8fafb2425da))
* **spec:** a server's messages are written in the recipient's language ([31bbf5f](https://github.com/ReventlessDev/reventless-core/commit/31bbf5f0a613131113d6f3e8a569578d29c439af))


# 3.0.0-alpha.336 (2026-11-09)

### Features

* **core:** a deployment serves its catalogues beside config.json ([299f6eb](https://github.com/ReventlessDev/reventless-core/commit/299f6eb50fdcb8ae2fdd76a32cfc264004088075))


# 3.0.0-alpha.335 (2026-11-08)

* feat(core)!: an automation or outbound translation hears that its command was refused ([8c9b4b6](https://github.com/ReventlessDev/reventless-core/commit/8c9b4b6c643a5a9e95c85f823fbc333638224346))
### Features

* **aws:** an automation on AWS hears its command's outcome from the DCB command Lambda ([c9e7edf](https://github.com/ReventlessDev/reventless-core/commit/c9e7edf1c4906238d3a499403335b56f34f6cfd4))
* **core:** an inbound caller hears the target's refusal, and an unheard refusal is a warning ([3ed23f9](https://github.com/ReventlessDev/reventless-core/commit/3ed23f963fd3abf79d573aa6b0722cfd3e028a74))

### BREAKING CHANGES

* an AutomationSlice Automation module written outside an
@@reventless.automation file must declare onExhausted with ~lastError. External
consumers need the republished reventless-ppx for the injection.



# 3.0.0-alpha.334 (2026-11-08)

### Bug Fixes

* **dcb:** a query clause with no event type matches nothing in every store, and a slice that consumes nothing records without a read ([962fd6a](https://github.com/ReventlessDev/reventless-core/commit/962fd6afd68e22142ae8f47d2603b25d4191fe02))


# 3.0.0-alpha.333 (2026-11-07)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.332 (2026-11-06)

### Features

* **core:** a plugin lifecycle command picks its version from the other connected versions ([0d1403b](https://github.com/ReventlessDev/reventless-core/commit/0d1403b13292a22e8e469ead92cc67710de616fe))


# 3.0.0-alpha.331 (2026-11-06)

### Bug Fixes

* **deps:** update sury to 11.1.0 ([512bc78](https://github.com/ReventlessDev/reventless-core/commit/512bc78da92c03664fa52fb3ab32df65f5e49b19))


# 3.0.0-alpha.330 (2026-11-05)

### Bug Fixes

* **aws:** a line logged outside its invocation's fiber still names the plugin ([8e6f553](https://github.com/ReventlessDev/reventless-core/commit/8e6f553cc8ac2e439862bf1f3636ac86a4a22137))


# 3.0.0-alpha.329 (2026-11-05)

### Features

* each command's outcome is written as a line of its own ([84e5e3f](https://github.com/ReventlessDev/reventless-core/commit/84e5e3fa4d77e629c6f72d9079a8f82f6b26a5ac))
* the API's line names the door a command came through ([e1f707f](https://github.com/ReventlessDev/reventless-core/commit/e1f707f2bff6e6fe29c43557e294b86a07c075fc))


# 3.0.0-alpha.328 (2026-11-02)

### Features

* a view row knows its last change, and the local platform keeps every change ([1a1fd71](https://github.com/ReventlessDev/reventless-core/commit/1a1fd7117d9837696a7c0080dcd6f0983e57780c))
* every component that sends a command names it in a line of its own ([84d5742](https://github.com/ReventlessDev/reventless-core/commit/84d57420fe58d47f483e726d1748b1a98da7f1b8))
* **local:** the app's API logs each request and subscription it answers ([31a163c](https://github.com/ReventlessDev/reventless-core/commit/31a163c945d8929e9a604cc0dc8a74939320f85e))
* **local:** the local platform counts its metrics instead of logging them ([76c6094](https://github.com/ReventlessDev/reventless-core/commit/76c60946fa74520519dccb4ae39fae5880817832))


# 3.0.0-alpha.327 (2026-11-01)

### Features

* **core:** a component's log line carries the ids of the message it is about ([9c26267](https://github.com/ReventlessDev/reventless-core/commit/9c26267ca6d03ff66b8406caa32243e205e29b5a))
* **local:** the registry entry names the platform API, and a command's outcome names its cause ([51717c4](https://github.com/ReventlessDev/reventless-core/commit/51717c441820c19dc59e595559b037b808ca716a))


# 3.0.0-alpha.326 (2026-11-01)

### Features

* **core:** a command's outcome, the flow through automations, and each view change are told ([dcaeed2](https://github.com/ReventlessDev/reventless-core/commit/dcaeed2fabe2047a21797b459f2931618474dec3))
* **local:** the local platform serves its logs and events to whoever watches it ([0c29b0d](https://github.com/ReventlessDev/reventless-core/commit/0c29b0d08c668ad5b948a8017178dad8692647d0))


# 3.0.0-alpha.325 (2026-10-30)

### Features

* **spec:** an aggregate keyed by its owner's id refuses other callers ([e05f287](https://github.com/ReventlessDev/reventless-core/commit/e05f287eee959d26190af494691c4fa472797cad))


# 3.0.0-alpha.324 (2026-10-30)

### Bug Fixes

* **core:** an SQS command body keeps a stable msgId ([eb098db](https://github.com/ReventlessDev/reventless-core/commit/eb098dbca24d63d15b9f9a7d961a170e3a86b961))


# 3.0.0-alpha.323 (2026-10-30)

### Bug Fixes

* **core:** the envelope replay is reachable from the deployed aggregate handler ([4f42ed1](https://github.com/ReventlessDev/reventless-core/commit/4f42ed190482c9f3de90357a1f7509e943ed1a04))


# 3.0.0-alpha.322 (2026-10-30)

### Features

* **automation:** a work item with personal data is stored like an event ([f9e173f](https://github.com/ReventlessDev/reventless-core/commit/f9e173fb6f1dc671900052f2c4b6590ee99b5bdf))


# 3.0.0-alpha.321 (2026-10-30)

### Features

* **outbound:** a work item with personal data is stored like an event ([5588bbe](https://github.com/ReventlessDev/reventless-core/commit/5588bbeaccc5032800d02871243c70147c669ebd))


# 3.0.0-alpha.320 (2026-10-30)

### Features

* **pii:** a consumed event's field needs no subject ([e2b71a7](https://github.com/ReventlessDev/reventless-core/commit/e2b71a7f4cc9b5a34db42501e3bb2ee31712a909))
* **pii:** in an aggregate's spec, a field that names no subject is about the aggregate ([dc77529](https://github.com/ReventlessDev/reventless-core/commit/dc7752955fb97c34fd9512ac79fbd0242f05ce32))


# 3.0.0-alpha.319 (2026-10-30)

### Features

* **pii:** a provider can be installed while it is built, and a deployment can require one ([3ce346f](https://github.com/ReventlessDev/reventless-core/commit/3ce346f66063af9221800278595abcfb7bf95884))


# 3.0.0-alpha.318 (2026-10-29)

* feat(core)!: every reader opens a sealed field, with the keys its batch prepared ([d4ac204](https://github.com/ReventlessDev/reventless-core/commit/d4ac204c307d34617d4e32c556030b44bb55b178))
### Features

* **aws:** every reader's Lambda fetches the keys its events name before decoding ([62b22c7](https://github.com/ReventlessDev/reventless-core/commit/62b22c74ba6e79783c67db962e43f86c273f4503))

### BREAKING CHANGES

* `Pii.provider` has `prefetch` and `openNow` in place of `open_`.

Not yet: `prepare` in the AWS entry points, the conformance scenario, the runs on
DynamoDB and Postgres.

Begins step PD10 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.317 (2026-10-29)

* feat(core)!: every reader opens a sealed field, with the keys its batch prepared ([d4ac204](https://github.com/ReventlessDev/reventless-core/commit/d4ac204c307d34617d4e32c556030b44bb55b178))

### BREAKING CHANGES

* `Pii.provider` has `prefetch` and `openNow` in place of `open_`.

Not yet: `prepare` in the AWS entry points, the conformance scenario, the runs on
DynamoDB and Postgres.

Begins step PD10 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.316 (2026-10-29)

### Features

* **core:** an event's personal fields are sealed once at append and opened on read ([ef3daae](https://github.com/ReventlessDev/reventless-core/commit/ef3daae9ad02090b9ec6de4decbe41c44b5dd554))


# 3.0.0-alpha.315 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))
### Features

* **bindings:** AES-256-GCM in rescript-node and a KMS client in rescript-aws-sdk ([4c57d9a](https://github.com/ReventlessDev/reventless-core/commit/4c57d9a4572b8d4986670f923b57e5b81912e857))
* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.314 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))
### Features

* **core:** no log line prints a personal value ([af03709](https://github.com/ReventlessDev/reventless-core/commit/af037090770992c254e5dc69ab71ef251bad2db9))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.313 (2026-10-29)

* feat(ppx)!: `@pii` marks a value about a person, and an event reads it as `Pii.t` ([37174c1](https://github.com/ReventlessDev/reventless-core/commit/37174c10eb80e9e3adbb93a52ad7a9ef5def7100))

### BREAKING CHANGES

* the ledger's events carry `address: Pii.t<Email.t>`. Pattern-match
`Value(address)` where the address is read.

The published per-platform PPX binary does not know `@pii` until it is republished.

Step PD2 of docs/plans/a-personal-field-is-marked-redacted-and-encrypted-at-the-seam.md.
Claude-Session: https://claude.ai/code/session_01HiQfdxVEsHwLHRoHSUcus1



# 3.0.0-alpha.312 (2026-10-29)

* feat(registration)!: the ledger tags an address by its keyed fingerprint ([ccafddf](https://github.com/ReventlessDev/reventless-core/commit/ccafddfc7eb8039687afc62a483ce34b8e7081dd))
* feat(core)!: the caller's IP address leaves the messages a request causes ([aa9e8c7](https://github.com/ReventlessDev/reventless-core/commit/aa9e8c79c0360528a5cfeda2bb88d1da52f28674))
### Features

* **spec:** personal data has a type, three stored forms and a provider seam ([134c0d1](https://github.com/ReventlessDev/reventless-core/commit/134c0d1e0a3c97304a5cd418db76c7d6b3447dcb))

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



# 3.0.0-alpha.311 (2026-10-29)

* refactor!: drop `dcbSources`, the cross-plugin DCB subscription nobody declared ([cf3b66d](https://github.com/ReventlessDev/reventless-core/commit/cf3b66d8c1b5d87673197b64eaee174598bb8253))
* refactor!: a read model hears another plugin only through an Extension and a slice ([15c7cae](https://github.com/ReventlessDev/reventless-core/commit/15c7cae214d5aa04404779fcd87a8429aad1965c))
### Features

* **core:** a handler drops a command it has already handled ([605862b](https://github.com/ReventlessDev/reventless-core/commit/605862bba765b1501eb19d08f3924bf619159e21))
* **infra:** a message a mapping derives gets a stable id and names its parent ([a72a08f](https://github.com/ReventlessDev/reventless-core/commit/a72a08f9af4440eff5fa36e9a364a426bc70918c))

### BREAKING CHANGES

* `Reventless.Plugin.extensionDefinition` has no `dcbSources`
field, and `Platform_PluginExtensions.dcbSources` is gone from the GraphQL
schema. A query that selects it fails as a whole; drop the selection.
* `ReventlessInfra.Extension.T.make` and the core
`Extension_Builder.make` no longer take `~readModelNamesForSourceName` and
`~publishToReadModels`. Both arguments did nothing; drop them at the call site.



# 3.0.0-alpha.310 (2026-10-25)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.309 (2026-10-25)

### Features

* **admission:** the open-roles view marks itself, and the shell's key names its query ([4b91015](https://github.com/ReventlessDev/reventless-core/commit/4b910153c3c477b6830ce4636b93ed5b4dfde482))


# 3.0.0-alpha.308 (2026-10-25)

### Bug Fixes

* **core:** the plugin-structures query carries a plugin's admission and its doors ([c881564](https://github.com/ReventlessDev/reventless-core/commit/c881564eefe9d9d67fd14a792ca4788a89cf40df))
* refactor!: internal results and tool records whose parts may be absent are optional fields ([7009ddf](https://github.com/ReventlessDev/reventless-core/commit/7009ddf5d522f39ec9946a3b5cd062ceae889bbf))
* refactor(aws)!: deploy and runtime configuration a function may lack are optional fields ([de80a54](https://github.com/ReventlessDev/reventless-core/commit/de80a546501a97b39cbe71200120f062bb260da4))
* refactor(spec)!: the plugin structure's optional parts are optional fields ([130bad5](https://github.com/ReventlessDev/reventless-core/commit/130bad581caf725a9d61b5a3df3d012e4f8ba402))
* feat!: an inbound translation is async and handed the platform's capabilities, and its audit row withholds sensitive fields ([dae6049](https://github.com/ReventlessDev/reventless-core/commit/dae6049e084f81408a494a2cd2011ec564dda65c))
### Features

* a door open to anonymous callers is limited per source address, and answers Throttled past the limit ([259a671](https://github.com/ReventlessDev/reventless-core/commit/259a671969dd25579d26227a8fe80cba3194f0aa))
* a plugin declares per role how a person is admitted, and the local platform honors the self-service and provisioned halves ([9c37bf5](https://github.com/ReventlessDev/reventless-core/commit/9c37bf50f15cac1703bf2c351713518121a56211))
* a stash capability holds a value for minutes outside the log and hands it over once ([627f285](https://github.com/ReventlessDev/reventless-core/commit/627f28529ead2d2d31bdd091c9f42e7faca40f6f))
* **core:** a slice that reads no earlier event about its own identity creates its row ([21d8efe](https://github.com/ReventlessDev/reventless-core/commit/21d8efe646894689f7afe076244198b25643a15a))

### BREAKING CHANGES

* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`; a destructure of one of them binds a
field that may be absent with `?name`.
* code that builds these records drops `name: None` and
writes `name: x` for `name: Some(x)`.
* code that builds these records drops `name: None`, writes
`name: x` for `name: Some(x)`, and `name: ?x` for a value already of type
option.
* an inbound translation's translate takes ~capabilities and
returns a promise, and its spec must declare capabilityNeeds ([] for one that
only maps input). FromSlice steps return promises.



# 3.0.0-alpha.307 (2026-10-23)

### Features

* **aws:** a new account gets a domain user id, carried as a token claim from a pool-scoped identity store ([ccfc90c](https://github.com/ReventlessDev/reventless-core/commit/ccfc90ced0c211cab23843864a2b4e580001b3ae))


# 3.0.0-alpha.306 (2026-10-22)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.305 (2026-10-22)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.304 (2026-10-21)

### Bug Fixes

* **core:** a typed id links to the view in its own chapter ([5420e30](https://github.com/ReventlessDev/reventless-core/commit/5420e302b835e11f6b85293239869776068120da))


# 3.0.0-alpha.303 (2026-10-21)

* feat!: a rejected command says whether the model, the access check or the platform said no ([6a8a6b0](https://github.com/ReventlessDev/reventless-core/commit/6a8a6b0f2f31e766ae26a944c23b0904e51a5865))

### BREAKING CHANGES

* a type error variant with one of those names fails to
compile; rename it for what the model means, such as AlreadyBooked. On
AWS, rebuild every plugin against this release before a client selects
cause: a plugin built earlier answers it with a non-null error.



# 3.0.0-alpha.302 (2026-10-21)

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



# 3.0.0-alpha.301 (2026-10-21)

* feat!: the write-side logic module is called the decision, and a codemod moves an app over ([cb573ff](https://github.com/ReventlessDev/reventless-core/commit/cb573ff5b928c7d7f3e75988dfaa65066f8c95eb))

### BREAKING CHANGES

* <Spec>_Behavior.res, @@reventless.behavior,
Reventless.Behavior.T, StateChangeSlice.Behavior, Behavior_GWT and
thenRefused no longer exist. Run `npx reventless-rename-to-decision` at an
app's root, then rebuild; comments are not rewritten. The PPX must be the
matching release.



# 3.0.0-alpha.300 (2026-10-19)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.299 (2026-10-17)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.298 (2026-10-16)

* feat!(inbound): a translation slice can declare a signed webhook URL ([0ad6994](https://github.com/ReventlessDev/reventless-core/commit/0ad69949fcc91c2756c60ca8cb120dd468841d8b))

### BREAKING CHANGES

* InboundTranslationSlice.Spec requires `endpoint`. Specs under
@@reventless.spec get it from the PPX (republish reventless-ppx with this
release); hand-written specs add `let endpoint = None`.



# 3.0.0-alpha.297 (2026-10-16)

* fix(auth)!: only operators read the framework's own stores ([a2fd202](https://github.com/ReventlessDev/reventless-core/commit/a2fd2022b6876dae855b185df7f8263353fc971d))

### BREAKING CHANGES

* a caller outside the elevated groups is refused the
framework's to-do, schedule and audit stores. On AWS, a roles-gated
view's …ByIds, …Refs, …Items and …By<Index> fields refuse callers
outside its roles.



# 3.0.0-alpha.296 (2026-10-16)

### Bug Fixes

* **core:** a core test names the schedules module directly ([ac459e5](https://github.com/ReventlessDev/reventless-core/commit/ac459e5ece6479086b86f86019ed1176b4471c9b))
* feat!(automation): schedules set by events ([53bc436](https://github.com/ReventlessDev/reventless-core/commit/53bc4363dffce81ef36475728bf0dae704716021))
* feat!(automation): declared schedules tick an automation ([420acd2](https://github.com/ReventlessDev/reventless-core/commit/420acd2233aadf700141a31d9d3e0fdc8074bef7))
### Features

* **examples:** a marketing digest at the time each customer chooses ([3521b10](https://github.com/ReventlessDev/reventless-core/commit/3521b10c4f3ff64f3e4561e94e051892cdfe5d5f))

### BREAKING CHANGES

* a hand-written AutomationSlice.Mapping.Make the PPX does
not see must define `let reschedule = _ => []`.
* a hand-written AutomationSlice spec the PPX does not see must
declare `let schedule = None`.



# 3.0.0-alpha.295 (2026-10-15)

* feat!: an automation's process takes ~now, and collect the event's recorded time ([8c8f3f5](https://github.com/ReventlessDev/reventless-core/commit/8c8f3f570474b1658b605b726077debc7d6a1dc7))
* feat!: schedules take a Schedule.time, run on EventBridge Scheduler on AWS ([2d74557](https://github.com/ReventlessDev/reventless-core/commit/2d74557a6304917ded8f2b9f4107af9298c91ac0))
### Features

* **local:** sweep pending automation items, as AWS does ([96acec0](https://github.com/ReventlessDev/reventless-core/commit/96acec0ba226ee560790bd14b6fd38e44328a47c))

### BREAKING CHANGES

* a process the PPX does not see — in an Automation module
written by hand, or a SliceSpec given to the deprecated Automation_GWT.Make
or Flow_GWT.AutomationStep — must take ~now.
* Schedule.rate is replaced by Schedule.time, and a
schedule's `rate` field is now `time`. A once-only time already past
never fires, locally as on AWS.



# 3.0.0-alpha.294 (2026-10-12)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.293 (2026-10-10)

* feat!: a command's rule is looked up by its name, without a cast ([5f02c40](https://github.com/ReventlessDev/reventless-core/commit/5f02c4081d077bf4a6951d8c9b2b16553a8ca87b))

### BREAKING CHANGES

* a spec that writes `commandAuthorization` by hand writes
`authorizationOf = (name: string) => …` instead; the PPX refuses the old name.



# 3.0.0-alpha.292 (2026-10-10)

### Bug Fixes

* an inbound translation is gated alike on every door, and encodes its commands by schema ([6ec3ce6](https://github.com/ReventlessDev/reventless-core/commit/6ec3ce672e53e2c162c64a90d103be691391be5e))
### Features

* **gwt:** automation and translation tests take the slice as written, and the sidecars read them ([93a0919](https://github.com/ReventlessDev/reventless-core/commit/93a0919a0d66730cf9bf89144ad8fba3cb025332))


# 3.0.0-alpha.291 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.290 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.289 (2026-10-08)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.288 (2026-10-06)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.287 (2026-10-01)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.286 (2026-10-01)

* feat!: roles a plugin declares, groups a platform provides ([43daace](https://github.com/ReventlessDev/reventless-core/commit/43daace6ca588afe22562d079af1e6f1da81942e))

### BREAKING CHANGES

* AllowGroups and AdminGroup are removed — write AllowRoles over
the plugin's Roles.t, and use Role.admin / Platform.adminGroup(). Spec module
types declare `type role`, and their rules are Authorization.rule<role>; a spec
that writes its own rule declares `type role` (Reventless.Role.name for a rule
over Authorization.permission). Role.name is a private string: make one from a
string with Role.make.



# 3.0.0-alpha.285 (2026-10-01)

### Features

* **spec, aws, core, local:** an app declares its environments, and every deployment records its commit ([c7cc925](https://github.com/ReventlessDev/reventless-core/commit/c7cc92573e97742b681a9000cea0bdfd6e9a33fc))
* **spec, core, gwt, ppx:** a command acts only on what its caller owns ([2636f0e](https://github.com/ReventlessDev/reventless-core/commit/2636f0ee44797ee2c0b0c40a7107cf306113173f))


# 3.0.0-alpha.284 (2026-09-29)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.283 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.282 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.281 (2026-09-28)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.280 (2026-09-28)

### Features

* **core,spec:** an identity the plugin declares is information, not a dangling reference ([30d7917](https://github.com/ReventlessDev/reventless-core/commit/30d7917669ff062439f9c65e5274ab63a2e20de0))


# 3.0.0-alpha.279 (2026-09-27)

### Features

* **core,spec:** an identity the plugin declares is information, not a dangling reference ([30d7917](https://github.com/ReventlessDev/reventless-core/commit/30d7917669ff062439f9c65e5274ab63a2e20de0))


# 3.0.0-alpha.278 (2026-09-25)

### Bug Fixes

* **core:** an identity is published as a string, not a UUID ([f3781ba](https://github.com/ReventlessDev/reventless-core/commit/f3781ba5cae75f156175f649d51f32c3ca053907))


# 3.0.0-alpha.277 (2026-09-25)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.276 (2026-09-25)

### Bug Fixes

* **spec:** a chapter that carries both keys backs neither ([cbd823e](https://github.com/ReventlessDev/reventless-core/commit/cbd823e4f87ddd5810debd929bb536b2003d0e4c))


# 3.0.0-alpha.275 (2026-09-25)

### Bug Fixes

* **spec,core:** a partition tag its chapter backs overrides inference ([4244a4a](https://github.com/ReventlessDev/reventless-core/commit/4244a4af9e7aad4378d9b6276ddeb44878e125b2))


# 3.0.0-alpha.274 (2026-09-24)

### Features

* **dcb:** a command reference no decision reads by stays out of the query ([3ae149a](https://github.com/ReventlessDev/reventless-core/commit/3ae149ae91ebab63413be57df5827c5fd4390160))


# 3.0.0-alpha.273 (2026-09-24)

### Features

* **dcb:** a command reference no decision reads by stays out of the query ([3ae149a](https://github.com/ReventlessDev/reventless-core/commit/3ae149ae91ebab63413be57df5827c5fd4390160))


# 3.0.0-alpha.272 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.271 (2026-09-23)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.270 (2026-09-22)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.269 (2026-09-21)

### Bug Fixes

* **deps:** update rescript to 12.3.1 ([ea1ce37](https://github.com/ReventlessDev/reventless-core/commit/ea1ce377297640f6d0d360e6c84c778d59ecbcc5))
* **deps:** update sury to 11.0.0 ([8715b22](https://github.com/ReventlessDev/reventless-core/commit/8715b22b33856c46ba57518aad151065c123a995))


# 3.0.0-alpha.268 (2026-09-21)

### Bug Fixes

* **core:** a creating command's own id derives no reference ([58a921c](https://github.com/ReventlessDev/reventless-core/commit/58a921c84352f6522e7c175387927e32365aa94a))


# 3.0.0-alpha.267 (2026-09-21)

### Bug Fixes

* **core:** an event mapping that commands its own source no longer hangs ([d30ce6b](https://github.com/ReventlessDev/reventless-core/commit/d30ce6b360707d933732fa2c90aba49c03dda006))
* feat(spec)!: typed projection keys ([fc6a018](https://github.com/ReventlessDev/reventless-core/commit/fc6a01811ba788f3289e84a435a09f77fa627e1a))
### Features

* **core:** references derived from identities, and identity checks ([7cb1376](https://github.com/ReventlessDev/reventless-core/commit/7cb1376e56cdb4e4d5ab5954cd97fd37fd3ba258))

### BREAKING CHANGES

* a projection that keys a row by a payload `string`, or uses
the envelope id as a `string`, converts explicitly with
`Target.Id.makeFromString` / `Source.Id.toString`. `StateChangeSlice.Spec` no
longer requires `module Id`.



# 3.0.0-alpha.266 (2026-09-21)

### Bug Fixes

* **core:** an aggregate read model is not keyed by a foreign id ([0dfed74](https://github.com/ReventlessDev/reventless-core/commit/0dfed747c4182b1fc58675b42f5d3cb3eb6309c7))
### Features

* **spec:** one Id type per identity ([203be38](https://github.com/ReventlessDev/reventless-core/commit/203be389b9047db0a7a0294fe3c1c04ba5119965))
* **spec:** the runtime reads identities ([417c5f6](https://github.com/ReventlessDev/reventless-core/commit/417c5f613b031a08c7849a81c75de6a8bbeb841b))


# 3.0.0-alpha.265 (2026-09-20)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.264 (2026-09-20)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.263 (2026-09-16)

* feat(spec)!: infer the DCB partition key per slice, and drop @partitionTag where inference agrees ([6c10161](https://github.com/ReventlessDev/reventless-core/commit/6c101611d438beea4bc9175ae8ea0ea1f6f7493b))
### Features

* **core:** fail the build when an extension cannot find its slice's partition key ([cf2b093](https://github.com/ReventlessDev/reventless-core/commit/cf2b093dd5dc7cf9425cdac919cd3910fc4aeefd))
* **spec:** let a slice's chapter break a partition-key tie ([2b9ae77](https://github.com/ReventlessDev/reventless-core/commit/2b9ae77e98eb42177d2bdd4977bc62bb7c7911aa))

### BREAKING CHANGES

* DcbTag.derivePartitionTag is removed; a boundary whose
partition cannot be inferred no longer deploys.



# 3.0.0-alpha.262 (2026-09-11)

* feat(spec)!: a secret is a capability, so a test can know it in advance ([71507c6](https://github.com/ReventlessDev/reventless-core/commit/71507c6459b49178746f00c5040cb479d7fdade8))
### Features

* **aws:** the first administrator is one command, not the console ([5f1a846](https://github.com/ReventlessDev/reventless-core/commit/5f1a84603b21a9feb691a08a148751c6c6e8eca8))

### BREAKING CHANGES

* Capabilities.t gains a secrets member. A platform that builds
the record literally no longer compiles until it supplies one;
Capabilities.none.secrets is the refusing value. Code that spreads
Capabilities.none is unaffected.



# 3.0.0-alpha.261 (2026-09-09)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.260 (2026-09-08)

### Features

* **spec:** a field declares the value a form opens it on ([1d541fe](https://github.com/ReventlessDev/reventless-core/commit/1d541fe497e1df2ff48b72e26a06a1b8fd3c9e06))


# 3.0.0-alpha.259 (2026-09-08)

### Features

* a slice folder is named for its kind, without the Slice ([a400555](https://github.com/ReventlessDev/reventless-core/commit/a400555121b023823983ebe846e99cda27063c1f))
* **core:** a reference names a row and shows its picture ([2b40d04](https://github.com/ReventlessDev/reventless-core/commit/2b40d0418bba2bf83463f446e94e372ea0c9898c))
* **core:** a state view records when it reached each state ([5216f71](https://github.com/ReventlessDev/reventless-core/commit/5216f71b8dcafcb2f0c991923ebcf2438b27e347))
* **ppx:** a marker composes onto a branded type instead of replacing it ([250c455](https://github.com/ReventlessDev/reventless-core/commit/250c4559aec142558adadcb7f539fea607da5032))
* **spec:** an instant is a type, and a calendar day is a different one ([a60bebc](https://github.com/ReventlessDev/reventless-core/commit/a60bebc20fe5f3413f9252be36f94ba2a9fb620d))


# 3.0.0-alpha.258 (2026-09-07)

### Bug Fixes

* **core:** a state view slice composes its [@display](https://github.com/display)Name like a read model ([851aa1d](https://github.com/ReventlessDev/reventless-core/commit/851aa1d12ddae9dd39f91084f5719cd98fe1cbd4))


# 3.0.0-alpha.257 (2026-09-07)

### Bug Fixes

* **core:** hold a monitoring announcement until someone is listening ([9cc4526](https://github.com/ReventlessDev/reventless-core/commit/9cc4526d3a21ce130e219b6da88fd4f3201974bd))
* **logging:** log a message's identity, not its serialisation ([cd7467a](https://github.com/ReventlessDev/reventless-core/commit/cd7467abdc59609279f16f358cdd8884cc49f063))
* **ui:** a declared slot module is named, not only written ([de000ba](https://github.com/ReventlessDev/reventless-core/commit/de000baf428249f64cfc719ed52df3760198b82a))
* feat(dcb)!: a record inside an array is still a reference and a key ([bcb9b13](https://github.com/ReventlessDev/reventless-core/commit/bcb9b13958323d8319d7fcf25c055800e84150f3))
### Features

* **core:** a command's lifecycle edge comes from its scenarios, not its claim ([1879d05](https://github.com/ReventlessDev/reventless-core/commit/1879d0570a981e7fae5bcd3808f8a36e898bd0fd))

### BREAKING CHANGES

* an `int` field is now `Int` in the generated SDL and
`"integer"` in JSON Schema, where it was `Float`/`"number"`. A client
declaring `$retryCount: Float!` against one of these fields must move to
`Int!`.



# 3.0.0-alpha.256 (2026-09-04)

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



# 3.0.0-alpha.255 (2026-09-04)

### Features

* **api:** a view says when a second *Id field took its key away ([10b5a4e](https://github.com/ReventlessDev/reventless-core/commit/10b5a4e41b01cfd27146f7f596573af27e4937d9))
* **plugin:** a slice publishes which topics it subscribes to ([c689695](https://github.com/ReventlessDev/reventless-core/commit/c6896957ecb636204678222ac5a26b30870439cb))
* **spec,traits:** an image carries the text that goes with it, and a set's first member is its primary ([e4e5845](https://github.com/ReventlessDev/reventless-core/commit/e4e58458aee7b3db5564727d358a3a9767362ca4))
* **spec:** a field can say it selects one of the values its row already holds ([2ae50c3](https://github.com/ReventlessDev/reventless-core/commit/2ae50c34deee48508a9f1f39e3eef6a5d2f5df00))
* **spec:** a field can say its value must not be rendered into a message ([3183f53](https://github.com/ReventlessDev/reventless-core/commit/3183f53a0ae667f794bbd1a3d77acf362dfa8e57))


# 3.0.0-alpha.254 (2026-09-02)

* feat(aws)!: the messaging sender is configuration, and a stack can choose to only log ([23b8b4b](https://github.com/ReventlessDev/reventless-core/commit/23b8b4bfe9c70555de4d74266ca686cb427485ca))
### Features

* **dcb:** a boundary that cannot derive its scope says so ([db79969](https://github.com/ReventlessDev/reventless-core/commit/db79969df36bd90607425f6a22b4624227cfc4a0))

### BREAKING CHANGES

* `Capability_Messaging_Ses.make` is replaced by
`Capability_Messaging.make(~name)`, which reads the transport and the address
from config; the SES module keeps only `emailSender`. A deployment that named its
sender in code must move it to `platform:messagingEmailSender` or the deploy is
refused.



# 3.0.0-alpha.253 (2026-09-01)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.252 (2026-09-01)

### Bug Fixes

* **api:** [@no](https://github.com/no)Api was lost when a command variant was spliced into another type ([00403fb](https://github.com/ReventlessDev/reventless-core/commit/00403fb4b8873a68a69558829e598339a5012833))
* **automation:** a mapping is handed the envelope's id ([9ee482c](https://github.com/ReventlessDev/reventless-core/commit/9ee482c5ad0aae09efd1259eeb7f39b781867b91))
* **capabilities:** a plugin's geocoding need was declared nowhere and failed silently ([67917dd](https://github.com/ReventlessDev/reventless-core/commit/67917dd504b43fa78b7c6a51644c9eae656b7f6b))
### Features

* **plugin:** refuse two DCB slices that declare one command name ([8c6ec39](https://github.com/ReventlessDev/reventless-core/commit/8c6ec39cb3c6768446f46d0fc6dc04c256e2e9d9))
* **plugin:** the admin lifecycle commands name their argument ([ea552ec](https://github.com/ReventlessDev/reventless-core/commit/ea552ec64e5db0b3dc465c0d9a80cac89627f727))
* **spec:** a command declares its lifecycle edge as a value ([40eee9f](https://github.com/ReventlessDev/reventless-core/commit/40eee9f7723dc05e418be680528f01967d074da4))
* **spec:** a graft leaves a trace the deployed plugin can read ([c08ff6c](https://github.com/ReventlessDev/reventless-core/commit/c08ff6c0f6177d58603e7ae1e5cec392d9bac16a))


# 3.0.0-alpha.251 (2026-08-27)

* feat(spec)!: reflect the command direction across a port, both halves ([f2fe258](https://github.com/ReventlessDev/reventless-core/commit/f2fe258d195b74f4a61488edee305665341020ea))
* feat(spec)!: drop the plugin protocol's reconnect event, which nothing published ([7549db6](https://github.com/ReventlessDev/reventless-core/commit/7549db6aac6ad3f94dbb8d72dac4b4e783756ad1))
* feat(spec)!: read the port's translation table off the mapping's arms ([956348a](https://github.com/ReventlessDev/reventless-core/commit/956348a9fcb256cfff9db51809bdc27d73360e6c))

### BREAKING CHANGES

* `ExtensionPointMapping.Mapping` gains `acceptedCommands` and
`ExtensionMapping.Mapping` gains `issuedCommands`; both are derived, so a
mapping the ppx can read needs no source change, and one it cannot names itself
at compile time. Definitions persisted before the two new def fields must be
re-emitted before a consumer can read them as present — and until then they
decode as None, which means unknown, not "issues nothing".
* `PluginExtensionPointSpec.event` no longer declares
`PluginReconnected`. An extension matching on it was matching an event it could
never receive; drop the arm.
* `ExtensionPointMapping.Mapping` requires `publishedEvents` and
`ExtensionMapping.Mapping` requires `handledEvents`; the ppx injects both for
mappings it can read, so app code must build against the matching ppx. Plugin
definitions persisted before the new fields must be re-emitted before a consumer
reads them as present.



# 3.0.0-alpha.250 (2026-08-23)

### Bug Fixes

* **querydb:** serve the previous page instead of refusing it ([48341c9](https://github.com/ReventlessDev/reventless-core/commit/48341c9f61b5155b441deeb0edc9abf461948346))


# 3.0.0-alpha.249 (2026-08-23)

### Features

* **querydb:** serve owner-scoped lists from an index instead of a filtered Scan ([ad26c28](https://github.com/ReventlessDev/reventless-core/commit/ad26c284b4b0650fa3f3b6109ed33bbfe8608f6d))


# 3.0.0-alpha.248 (2026-08-23)

* feat(aws)!: scope the active-role store to the identity provider ([08e287d](https://github.com/ReventlessDev/reventless-core/commit/08e287db9721977b818bad76671ec4c62be6f9af))

### BREAKING CHANGES

* platform:cognitoUserPoolId is now
platform:identityProviderId (REVENTLESS_IDENTITY_PROVIDER_ID). The old
spelling is still read and warns — do not drop it until the new secret
is in place, because an unset provider id is auto mode, and auto mode
creates a new user pool.



# 3.0.0-alpha.247 (2026-08-22)

* feat(core)!: a slice that has given up says so ([f5559ab](https://github.com/ReventlessDev/reventless-core/commit/f5559abede3a9cf2c9a48aadc69a666c46cc75bf))

### BREAKING CHANGES

* `onExhausted` is required on the Translation and Automation
module types. ReScript has no optional module-type fields, so the alternative
was a PPX-injected default — and defaulting this one to silence is the bug.
A slice now states what abandonment means for its domain, `None` included.
GeocodeCustomerAddress answers with MarkAddressUnresolvable; the others say
nothing, on purpose.



# 3.0.0-alpha.246 (2026-08-21)

### Bug Fixes

* **core:** make @resolves/[@resolves](https://github.com/resolves)Many work end to end ([4c52957](https://github.com/ReventlessDev/reventless-core/commit/4c5295759dcb4b3eda4f0f4f2c1bc387fed88fcb))
* **deps:** update sury to 11.0.0-rc.2 to fix unreachable union constructors ([fa5744f](https://github.com/ReventlessDev/reventless-core/commit/fa5744fed8de975e2f14725c856c6e5ce7d04a74))


# 3.0.0-alpha.245 (2026-08-20)

### Features

* **core:** report a union value stored without its member type ([3a834b5](https://github.com/ReventlessDev/reventless-core/commit/3a834b51d1d9441f5dfcaebec5fac365063c905e))


# 3.0.0-alpha.244 (2026-08-20)

### Bug Fixes

* **api:** name a union after itself, not after the keyword ([58ab956](https://github.com/ReventlessDev/reventless-core/commit/58ab956b8fa310c60f118595768e40e750d61784))


# 3.0.0-alpha.243 (2026-08-20)

### Features

* **spec:** type a geocoder's answer as one Geolocation value ([157be7a](https://github.com/ReventlessDev/reventless-core/commit/157be7aca4806ae19dba1f58979af13b88dc1821))


# 3.0.0-alpha.242 (2026-08-20)

### Features

* **api:** emit a tagged-union state field as a GraphQL union ([3a380c0](https://github.com/ReventlessDev/reventless-core/commit/3a380c0ab055b87048d90a852ec1664f6aab6b00))


# 3.0.0-alpha.241 (2026-08-19)

### Bug Fixes

* **aws:** build the platform's definition asset from the shared value ([c0e432d](https://github.com/ReventlessDev/reventless-core/commit/c0e432d98d96af3ff4c305b62f658ae102c5d142))


# 3.0.0-alpha.240 (2026-08-18)

### Bug Fixes

* **core:** derive the platform's own command defs from its spec ([599d0b6](https://github.com/ReventlessDev/reventless-core/commit/599d0b64e1ab1687841dbff9383f9bda5d2e629b))
* **core:** give the Plugin lifecycle its transitions back ([1dc2ab2](https://github.com/ReventlessDev/reventless-core/commit/1dc2ab28cf145f2e709359d2a5a67a50b46f5ce4))
* **core:** let the Plugins view say which field its lifecycle lives in ([45511c5](https://github.com/ReventlessDev/reventless-core/commit/45511c5476e45586b2a6ae8ebac67786360d0d85))
* **core:** let the Plugins view state its own read rule ([1fe9fcf](https://github.com/ReventlessDev/reventless-core/commit/1fe9fcfb198334923dd8342861315ac53cb78cac))
* **core:** order union constructors so every one decodes ([39c17ad](https://github.com/ReventlessDev/reventless-core/commit/39c17ad8cedd6f120e92d81b4a05b8c733b4617d)), closes [DZakh/sury#392](https://github.com/DZakh/sury/issues/392)
* **core:** report the real reason a decode failed ([233c835](https://github.com/ReventlessDev/reventless-core/commit/233c835be47cb83fbd247ab0d8a7073cad622fee)), closes [DZakh/sury#392](https://github.com/DZakh/sury/issues/392)
* feat(core)!: tell the Monitoring seam where a unit's logs live ([6cbd595](https://github.com/ReventlessDev/reventless-core/commit/6cbd595e2474fce3f87b7720a332e82583899bae))
* feat(sury)!: migrate to sury 11.0.0-rc.1 ([2cf8969](https://github.com/ReventlessDev/reventless-core/commit/2cf8969a222ce1b775563668a4126cb20611966c))
### Features

* **core:** let a command declare the edge that creates the row ([a5b6dbd](https://github.com/ReventlessDev/reventless-core/commit/a5b6dbddd3f81ac23117f9ccb9ffdbdd07781dcc))
* **spec,ppx:** uploadable types that derive their store from the field name ([722b404](https://github.com/ReventlessDev/reventless-core/commit/722b4044a2e8dfb6a34231d6bfb529526de38b20))

### BREAKING CHANGES

* Monitoring.Backend.onProvisioned gained a required
~logLocator argument. An extension that packs its backend against the
module type will not compile until onProvisioned accepts it.
* sury is a direct dependency of the published packages and
its schema and serialization surface changed; consumers must migrate to
sury 11.



# 3.0.0-alpha.239 (2026-08-18)

### Bug Fixes

* **api:** declare the reference door in the SDL every backend is built from ([5c1857e](https://github.com/ReventlessDev/reventless-core/commit/5c1857ea90ff40305a1c44a9e57043528e6a93aa))
* **api:** make the by-index door answer, and let an elevated caller widen it ([0fe0c6f](https://github.com/ReventlessDev/reventless-core/commit/0fe0c6f8dec6228ecaba39577e28d780b4f79c83))
* **core:** fail the build on a retired state the field's enum does not declare ([781935b](https://github.com/ReventlessDev/reventless-core/commit/781935bf8f3e9c418d1e7b25e7235717e4812d7c))
### Features

* **core:** let a reference name a retired row, and let an elevated caller open one ([9e2623a](https://github.com/ReventlessDev/reventless-core/commit/9e2623a4b22487561607fcc0ca19d51726069ee4))


# 3.0.0-alpha.238 (2026-08-16)

### Bug Fixes

* **core:** stamp the owner from each DCB slice's own command schema ([6edbdf4](https://github.com/ReventlessDev/reventless-core/commit/6edbdf4680f2535597c3b560215aa514ceed27eb))
### Features

* **core:** check a declared lifecycle edge against the states that exist ([d427d92](https://github.com/ReventlessDev/reventless-core/commit/d427d92f8912b4dc9a9407c3c0cec3200d41a5f1))
* **core:** report a lifecycle state no command can reach ([eb24dbd](https://github.com/ReventlessDev/reventless-core/commit/eb24dbd90df07185f0f4785c4bb726f5b617e7b2))
* **ppx:** declare a command's lifecycle edge once, as [@transition](https://github.com/transition) ([dd35130](https://github.com/ReventlessDev/reventless-core/commit/dd3513014f14b71879ee21263c6755d3c3d95096))


# 3.0.0-alpha.237 (2026-08-16)

### Features

* **core:** exclude retired rows from reads a caller may not widen ([662f31a](https://github.com/ReventlessDev/reventless-core/commit/662f31abb717bda5154199d349da6dcf8e2d3e78))
* **core:** let [@retired](https://github.com/retired) name a lifecycle state, not only a boolean ([6bb346b](https://github.com/ReventlessDev/reventless-core/commit/6bb346b4f6a5f33826fc24537953482a76067177))
* **core:** mark the state that retires a row, and allow more than one ([cb1461f](https://github.com/ReventlessDev/reventless-core/commit/cb1461f024d3ca3b53fd9c8b010a054e3fcc4555))
* **core:** publish queryableDef.retiredField from the [@retired](https://github.com/retired) annotation ([b44436a](https://github.com/ReventlessDev/reventless-core/commit/b44436a997b6c4ff0531f0b07d793cc858eef94a))
* **spec:** [@retired](https://github.com/retired) state-field annotation and its schema emission ([2d8234b](https://github.com/ReventlessDev/reventless-core/commit/2d8234b6b3dd8f479031a67eb5b4b47b5c0c2ff9))


# 3.0.0-alpha.236 (2026-08-15)

### Bug Fixes

* **core:** describe a DCB event log by every event it carries ([047bc0b](https://github.com/ReventlessDev/reventless-core/commit/047bc0beb9be1468410fde37a7f787a3d68f92d2))
### Features

* **aws:** serve one baked manifest per journey ([16d6307](https://github.com/ReventlessDev/reventless-core/commit/16d63071f059cf1fc7025f9be9206dda51f71053))


# 3.0.0-alpha.235 (2026-08-15)

### Features

* **core:** curate the pages a shell builds across a plugin's views ([589835a](https://github.com/ReventlessDev/reventless-core/commit/589835a1ad428c5e2dea8bf6e4c64e49d2f67e0d))


# 3.0.0-alpha.234 (2026-08-14)

### Features

* **core:** one contract for which refusal a platform gave ([7705c13](https://github.com/ReventlessDev/reventless-core/commit/7705c13ec63f41a3a659bc98cfb45b880fd5b222))


# 3.0.0-alpha.233 (2026-08-14)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.232 (2026-08-13)

### Features

* **aws:** narrow the token to the role a caller chose to act as ([194332f](https://github.com/ReventlessDev/reventless-core/commit/194332fa0af8e13417f72d57904e2ed469747dde))


# 3.0.0-alpha.231 (2026-08-13)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.230 (2026-08-13)

### Features

* **aws:** bake the component manifest after every plugin stack is up ([2fff09a](https://github.com/ReventlessDev/reventless-core/commit/2fff09aa32b77cc8e33a65414c58c12026ca009e))
* **local:** bake one curated surface per audience ([3be6f63](https://github.com/ReventlessDev/reventless-core/commit/3be6f63e579cef8cd213a84b6ccded773b1abc9e))


# 3.0.0-alpha.229 (2026-08-12)

### Bug Fixes

* **command:** drop null arguments, and let a caller read why a payload was refused ([bfee0dc](https://github.com/ReventlessDev/reventless-core/commit/bfee0dc37755596ea8bcce1fe2cccdace7759f10))
* **schema:** stop publishing a nested record's optional field as required ([44ed433](https://github.com/ReventlessDev/reventless-core/commit/44ed433fd40fc54cee41d7ab50aa7aafec851a2a))


# 3.0.0-alpha.228 (2026-08-12)

### Features

* **api:** publish each mutation argument's GraphQL type on the command schema ([9ea1a5b](https://github.com/ReventlessDev/reventless-core/commit/9ea1a5bdf1957a726f6452e122c8fcda73ae824f))


# 3.0.0-alpha.227 (2026-08-12)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.226 (2026-08-12)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.225 (2026-08-12)

### Features

* **commands:** stamp owner-marked fields from the authenticated caller ([5266655](https://github.com/ReventlessDev/reventless-core/commit/5266655b34de4d90c8148dec686cb0f336ac223d))
* **core:** warn when an owner-scoped view exempts nobody ([cafa7a8](https://github.com/ReventlessDev/reventless-core/commit/cafa7a8b2082aeb00e53a9ed9da5bb978158db2d))
* **platform:** bake a curated component manifest as a static asset ([4f30265](https://github.com/ReventlessDev/reventless-core/commit/4f30265a51fc2c59e69afd8074cf1b2534c06378))
* **plugin:** publish the access a component's authorization rule implies ([e0d0f09](https://github.com/ReventlessDev/reventless-core/commit/e0d0f096b72fe44b185ed28dc1c133364fa841b8))
* **plugin:** publish which field ties a component to its owner ([ca71289](https://github.com/ReventlessDev/reventless-core/commit/ca7128931ce525af0d7d3a4487b2b5c54b19bec0))
* **queries:** narrow owner-bearing reads to the caller ([ba9cc3d](https://github.com/ReventlessDev/reventless-core/commit/ba9cc3d58d7914a9e4827bda90a704a74b1b82dd))
* **spec:** let a record name the field that identifies its owner ([b69ee91](https://github.com/ReventlessDev/reventless-core/commit/b69ee9123e6beb38fcdd716519103ab9328213c6))
* **spec:** let the environment name the groups exempt from owner scoping ([2de5c51](https://github.com/ReventlessDev/reventless-core/commit/2de5c5118347a46998f9ab603308fca09addf00b))


# 3.0.0-alpha.224 (2026-08-11)

### Bug Fixes

* **api:** one id contract across the read-side query doors ([c52fac2](https://github.com/ReventlessDev/reventless-core/commit/c52fac2bee87b3dd1fa33b4970a74f3cd3866280))
* feat(core)!: name semantic composites once instead of once per field ([09536ba](https://github.com/ReventlessDev/reventless-core/commit/09536badf338f898b24d749270acd5c7df851ddb))
### Features

* **api:** infer a queryable's key field and publish its provenance ([c835a42](https://github.com/ReventlessDev/reventless-core/commit/c835a42a0da07cdc4a3f010212e1f340a4a0ca27))
* **plugin:** publish singleQueryField on queryableDef ([a724ab5](https://github.com/ReventlessDev/reventless-core/commit/a724ab573614792c0615d68b6486b94da14f9f82))

### BREAKING CHANGES

* generated GraphQL type names change. A price field is now
`MoneyInput!` in a command and `Money!` in a read model, where it was named
after the field that carried it (`Catalog_AddProductPriceCurrency`,
`Ordering_SyncNewProductPriceCurrency`, …). AutoUI builds its queries at
runtime from the component-definitions manifest and adapts on its own; a client
naming the old types in a hand-written query does not.



# 3.0.0-alpha.223 (2026-08-10)

### Bug Fixes

* **core:** collect [@ref](https://github.com/ref) declared on an array field ([6f9e2fe](https://github.com/ReventlessDev/reventless-core/commit/6f9e2fef2568ad57a8bf2efbaa9cd4830a947f26))
### Features

* **admin:** carry Internal queryables on their own manifest field ([f5aa03d](https://github.com/ReventlessDev/reventless-core/commit/f5aa03d60b0b2554d116fe9b3784d30f2c4ef356))


# 3.0.0-alpha.222 (2026-08-10)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.221 (2026-08-09)

### Features

* **ppx,spec,core:** [@live](https://github.com/live) on state declarations → top-level x-reventless-live schema key ([0f38f38](https://github.com/ReventlessDev/reventless-core/commit/0f38f38dc83c38da2fde6615b89a98cd7fda6fed))


# 3.0.0-alpha.220 (2026-08-09)

### Features

* **core,aws:** bundle a runtime extension's companion packages, guard imports at deploy ([e975175](https://github.com/ReventlessDev/reventless-core/commit/e9751758f51582a8e46db362219f725bb5f1bcde))


# 3.0.0-alpha.219 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.218 (2026-08-09)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.217 (2026-08-08)

### Bug Fixes

* **core:** attribute resources built after a builder's construct returns ([67d6d9c](https://github.com/ReventlessDev/reventless-core/commit/67d6d9c0ff3ff1d38cd9e8ad43a4b86121abf827))
### Features

* **core:** let an extension switch query interception on, and provision it ([4523b10](https://github.com/ReventlessDev/reventless-core/commit/4523b10597f1a028eedccc42391b250b25a6ddd3))


# 3.0.0-alpha.216 (2026-08-08)

### Features

* **core,spec:** surface a write-side component's declared error types ([c9c2505](https://github.com/ReventlessDev/reventless-core/commit/c9c25057c70595fe27d73447c9aef9b451f86168))
* **core:** add a runtime hook for command outcomes ([f2092a8](https://github.com/ReventlessDev/reventless-core/commit/f2092a8f9a8d8d7feee4f3de19bea7297a250cbd))


# 3.0.0-alpha.215 (2026-08-08)

### Features

* **core,aws,local:** add the RuntimeExtension cold-start seam ([143e30e](https://github.com/ReventlessDev/reventless-core/commit/143e30eeded6232ce7f0fcc18328939b2917bb31))


# 3.0.0-alpha.214 (2026-08-07)

### Features

* **core,aws:** add the EventLogProvisioning seam for out-of-tree consumers ([82477b3](https://github.com/ReventlessDev/reventless-core/commit/82477b38c1ef90fbe3a6f4a114a9798770329470))


# 3.0.0-alpha.213 (2026-08-05)

### Bug Fixes

* **core:** describe slice TODO items by their own schema in the API ([d863056](https://github.com/ReventlessDev/reventless-core/commit/d863056ba734ba3dc76721c32bfb766d777ceb9a))
### Features

* **core:** cap rendered values in command, event and action logs ([8e07752](https://github.com/ReventlessDev/reventless-core/commit/8e077527ad3c8258582951544ee53d2722876191))
* **local:** offload large pluginDefinition fields to the object store ([84c5fab](https://github.com/ReventlessDev/reventless-core/commit/84c5fab339856b5d64f0c05110b1fa7f38646f5e))
* **local:** scoped seed:reset for the local platform ([a4dd003](https://github.com/ReventlessDev/reventless-core/commit/a4dd0033b7d01be23be91bac3f01d38ebeab7d45))


# 3.0.0-alpha.212 (2026-08-04)

### Bug Fixes

* **admin:** declare the component fields the resolver already returned ([879fdf3](https://github.com/ReventlessDev/reventless-core/commit/879fdf3e7ac68be23f915db6bdd0fdc68294de5d))
### Features

* **admin:** serve the complete plugin structure to developer tooling ([e99cda0](https://github.com/ReventlessDev/reventless-core/commit/e99cda02a2f862b36bcfdb018a0fb34bb7426a2b))


# 3.0.0-alpha.211 (2026-08-04)

### Features

* **geocoding:** serve geocoding through the platform GraphQL API (D9 half 2) ([914d3c0](https://github.com/ReventlessDev/reventless-core/commit/914d3c0a99a1b67ffb89e2b8259dd30f67ff9bae))


# 3.0.0-alpha.210 (2026-08-04)

### Bug Fixes

* **core:** tag a slice's published command with its target, not itself ([bb2b063](https://github.com/ReventlessDev/reventless-core/commit/bb2b063f914e45fb8efcba28e0b691713cf93d8a))
### Features

* **outbound:** hand translate its geocoder instead of making it fetch one ([fb18312](https://github.com/ReventlessDev/reventless-core/commit/fb1831216b37c9562868c46e1a09054e69418c67))


# 3.0.0-alpha.209 (2026-08-03)

### Bug Fixes

* **aws:** give slice command publishes a queue they can actually reach ([42fdb55](https://github.com/ReventlessDev/reventless-core/commit/42fdb55b751a197d586c49e3615ce12ffea42046))
### Features

* **dcb:** route an outbound slice's command to the aggregate it targets ([897b37b](https://github.com/ReventlessDev/reventless-core/commit/897b37b46a4e856567646dfdc2f0652e81cf7388))


# 3.0.0-alpha.208 (2026-08-03)

### Bug Fixes

* **aws:** make the slice callback protocol one declaration, not three ([d49e543](https://github.com/ReventlessDev/reventless-core/commit/d49e543f4715c955c75cec8bd691ee0927b7e2f4))


# 3.0.0-alpha.207 (2026-08-03)

### Bug Fixes

* **dcb:** let the produced/consumed check see aggregate producers ([0075360](https://github.com/ReventlessDev/reventless-core/commit/0075360fc5915b166ab25b6acca2c8580e5b4ecb))
* **geocoding:** calibrate the confidence rule against a real index ([cd72b27](https://github.com/ReventlessDev/reventless-core/commit/cd72b2741460c871db2915a8603f7837b8191187))


# 3.0.0-alpha.206 (2026-08-03)

### Features

* **outbound:** let an outbound slice read an aggregate, and geocode addresses with it ([867e63e](https://github.com/ReventlessDev/reventless-core/commit/867e63e774ebc8b78b2b19c78645c8a12a8d06f6))


# 3.0.0-alpha.205 (2026-08-02)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.204 (2026-08-02)

### Bug Fixes

* **core:** store offloaded plugin structure untagged in the read model ([9036991](https://github.com/ReventlessDev/reventless-core/commit/9036991d9fbc7bbb01157fa58be1702ea4ba36d1))


# 3.0.0-alpha.203 (2026-08-02)

### Bug Fixes

* **core:** run the offload hook at graph-construction, not inside .apply ([5a102f1](https://github.com/ReventlessDev/reventless-core/commit/5a102f149d6d218cdeeb28dbf9bded1d6fb1252e))


# 3.0.0-alpha.202 (2026-08-02)

### Features

* **core:** deploy-time offload hook seam for plugin payloads ([7f970eb](https://github.com/ReventlessDev/reventless-core/commit/7f970eb449765e781559c6596ee49dd74b9451bc))
* **spec:** make plugin structure/apiSchemaFragment offloadable payloads ([a0391bf](https://github.com/ReventlessDev/reventless-core/commit/a0391bf26f91035460cbf90f52d105a1003414c3))


# 3.0.0-alpha.201 (2026-08-02)

### Features

* **aws,core,doc:** environment-tiered CloudWatch log retention and levels ([8032023](https://github.com/ReventlessDev/reventless-core/commit/803202305a7d352484b8df5e58df03c92ca58b5f))
* **aws,core,spec,seed-aws:** expire uploads nobody committed a reference to ([f63e84c](https://github.com/ReventlessDev/reventless-core/commit/f63e84c1a11cc350b799a6f69a2e7427cf1ea6e9))


# 3.0.0-alpha.200 (2026-08-01)

* feat(aws,core,spec)!: qualify store prefixes by plugin and refuse name collisions ([da39405](https://github.com/ReventlessDev/reventless-core/commit/da394059d9f8f981bf7adc79e2c1ce2b429e0267))
* feat(core,aws)!: name task buckets for their plugin and task ([05203cb](https://github.com/ReventlessDev/reventless-core/commit/05203cb3b0b019401a6f32cf78109f397b6799d5))
### Features

* **spec:** a coordinate is one declared point, not two fields and a name guess ([bfe2f90](https://github.com/ReventlessDev/reventless-core/commit/bfe2f90241492422d6c242e3f50e31b81ed2a010))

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



# 3.0.0-alpha.199 (2026-08-01)

### Bug Fixes

* **core:** don't flag js_nullable scalars in the required-scalar guard ([fb394a3](https://github.com/ReventlessDev/reventless-core/commit/fb394a3f556ffa6a95b1cf746cfd55ded8a5021a))
* **spec,core:** heal a missing scalar on read ([de9a98e](https://github.com/ReventlessDev/reventless-core/commit/de9a98ec5fe11ec19bef80626e99244d9c30a6b1))
* **spec,core:** make the storageRef annotation optional, as its readers already are ([c8477c5](https://github.com/ReventlessDev/reventless-core/commit/c8477c5c34384b864c06716dc5896310629dc349))
### Features

* **upload:** add the release half of the upload contract via the domain API ([448f887](https://github.com/ReventlessDev/reventless-core/commit/448f88714a5875be420f794a08d482fcf4ba8404))


# 3.0.0-alpha.198 (2026-08-01)

### Bug Fixes

* **core:** drain the inbound audit log per request, not wholesale ([e18d4ec](https://github.com/ReventlessDev/reventless-core/commit/e18d4ec4b7ffb38a9e2bd3594d39a07e2ee91851))


# 3.0.0-alpha.197 (2026-08-01)

### Features

* **spec:** add DateRange semantic type ([d85b6cc](https://github.com/ReventlessDev/reventless-core/commit/d85b6cc18241644905241df2abd99949dd758059))


# 3.0.0-alpha.196 (2026-07-31)

* feat(rescript)!: one Node bindings package, not two ([1258d8c](https://github.com/ReventlessDev/reventless-core/commit/1258d8c2b2ff2636b36a849fc5bdf9005c6fb0eb))
### Features

* **spec:** add Money and a closed ISO 4217 Currency ([d4852ab](https://github.com/ReventlessDev/reventless-core/commit/d4852ab63e823e39fac793c4fa5ac31470db9655))

### BREAKING CHANGES

* `@reventlessdev/rescript-node-streams` and
`@reventlessdev/rescript-node-zlib` are replaced by
`@reventlessdev/rescript-node`. Module names are unchanged.



# 3.0.0-alpha.195 (2026-07-30)

### Bug Fixes

* **core:** a command's field markers reach the wire, and its optional fields stay optional ([f1c1112](https://github.com/ReventlessDev/reventless-core/commit/f1c1112e9baa6b06e50097a5a618f49c9301cd0a))


# 3.0.0-alpha.194 (2026-07-30)

### Bug Fixes

* **spec,core:** record the storageRef annotation instead of inferring it ([06fb5d6](https://github.com/ReventlessDev/reventless-core/commit/06fb5d671db91fb536acefd0c2db69d98671da39))
* **spec:** read a semantic marker through an optional field's wrapper ([abebaa9](https://github.com/ReventlessDev/reventless-core/commit/abebaa9e6c73986765bb3de589ba0414eb0d85da))


# 3.0.0-alpha.193 (2026-07-30)

### Features

* **spec:** semantic branded scalars — Email, Url, Phone, Percent, Color, Bytes, Duration ([2e64ff9](https://github.com/ReventlessDev/reventless-core/commit/2e64ff992e913c038a71659c731c25a104e3c5a9))


# 3.0.0-alpha.192 (2026-07-30)

### Bug Fixes

* **core,aws:** provision the side-effect handler Lambda, which never existed ([d07311e](https://github.com/ReventlessDev/reventless-core/commit/d07311e0cfc368e9b3d51596e775a58b55a2fc0e))
* **core:** resolve each eventMapper before collecting, not after ([12060d8](https://github.com/ReventlessDev/reventless-core/commit/12060d84733e1636255be03c432f959139600dbf))
### Features

* **spec,core,local:** emit capabilities.json from the plugin build ([57a3276](https://github.com/ReventlessDev/reventless-core/commit/57a3276a6b02af93490a8b460e3aa158b7e0e0f8))
* **spec,core:** derive the platform capability list — inference and generation (stage 3) ([8ab4d25](https://github.com/ReventlessDev/reventless-core/commit/8ab4d2504bd717487fbc87a0f5a053024c8258f9))


# 3.0.0-alpha.191 (2026-07-29)

### Bug Fixes

* **plugin:** the field a read model is named by ([c679bb9](https://github.com/ReventlessDev/reventless-core/commit/c679bb9f610be9947417174bc3dfceea38207ba0))
### Features

* **plugin:** why a read model is named by that field ([699ef8e](https://github.com/ReventlessDev/reventless-core/commit/699ef8e72f1b1d82fb04672739e5e4a8db61ae9a))


# 3.0.0-alpha.190 (2026-07-28)

### Features

* **platform:** provision object stores from the fields that declare them ([b5e2a1e](https://github.com/ReventlessDev/reventless-core/commit/b5e2a1ec88099941c113e4963f9c4b346b96b0d6))


# 3.0.0-alpha.189 (2026-07-28)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.188 (2026-07-28)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.187 (2026-07-28)

### Features

* **spec:** one semantic marker every typed semantic marks itself with ([aa18afc](https://github.com/ReventlessDev/reventless-core/commit/aa18afcf04c8edad9afe27e6fa4261d01e184da7))
* **spec:** StorageRef — the first semantic type, declared on the field's type ([44f15c3](https://github.com/ReventlessDev/reventless-core/commit/44f15c37de71261d701d18a9f1ada6f481c4a8dc))


# 3.0.0-alpha.186 (2026-07-27)

### Features

* **api:** event-history query — the Source A read counterpart ([9268b33](https://github.com/ReventlessDev/reventless-core/commit/9268b33a4835d4cd4bc79b38f19bc2b974853fa4))


# 3.0.0-alpha.185 (2026-07-27)

### Bug Fixes

* **api:** don't inject id: ID! into multi-variant DCB slice mutations ([03cfaad](https://github.com/ReventlessDev/reventless-core/commit/03cfaadce3bee3d7010835edc10f57ab45ddfa5b))


# 3.0.0-alpha.184 (2026-07-27)

### Bug Fixes

* **aws:** grant DCB command Lambda write access to InboundTranslationSlice audit tables ([2c445fa](https://github.com/ReventlessDev/reventless-core/commit/2c445faf9692573d0eab2f0d4a456e8c5d723b41))


# 3.0.0-alpha.183 (2026-07-27)

### Bug Fixes

* **aws:** keep InboundTranslationSlice runtime path out of the Pulumi graph ([9166cff](https://github.com/ReventlessDev/reventless-core/commit/9166cff85939012d12e44835e2eb79a88fd1b66a))


# 3.0.0-alpha.182 (2026-07-26)

### Bug Fixes

* **api:** commit regenerated SchemaType output for nullable optional enums ([6d48f53](https://github.com/ReventlessDev/reventless-core/commit/6d48f53c31489b8cb312c4bc63dac3b927145bd4))
* **api:** preserve nullability for optional enum fields in generated GraphQL ([3110a4a](https://github.com/ReventlessDev/reventless-core/commit/3110a4af032440ba2639519f61f221960ac78fba))


# 3.0.0-alpha.181 (2026-07-26)

### Bug Fixes

* **auto-ui:** don't hand a [@no](https://github.com/no)Api command variant a sibling's mutation field ([2640465](https://github.com/ReventlessDev/reventless-core/commit/264046509c5f5fd7f00f5d04ab977bbc2008098c)), closes [#2](https://github.com/ReventlessDev/reventless-core/issues/2)
* **core:** decode the event envelope in OutboundTranslationSlice ([66008a4](https://github.com/ReventlessDev/reventless-core/commit/66008a4dff411c85470f60aac5424e7b3eda6f01))
* **graphql:** give InboundTranslationSlice mutations a resolvable result type ([381b545](https://github.com/ReventlessDev/reventless-core/commit/381b5458c16797404cb8ed95fa853fb1e1ca4199))
### Features

* **auto-ui:** declare command target state via [@target](https://github.com/target)State ([5fc0374](https://github.com/ReventlessDev/reventless-core/commit/5fc03741a8816c57085b86a4ad7d595e3b690193)), closes [#5](https://github.com/ReventlessDev/reventless-core/issues/5)
* **auto-ui:** declare field semantics + dashboard metrics ([@semantic](https://github.com/semantic), [@metric](https://github.com/metric)) ([d74ff77](https://github.com/ReventlessDev/reventless-core/commit/d74ff7721e18e8638a82931a370a549b304dac94)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)
* **dcb:** emit decision-model cache hit/miss + delta metrics ([967fb7f](https://github.com/ReventlessDev/reventless-core/commit/967fb7fb42f00d22b9dd6f6261e2f5308a6e9516))


# 3.0.0-alpha.180 (2026-07-24)

### Features

* **core:** Monitoring seam announces owning plugin/platform to backends ([79dd49a](https://github.com/ReventlessDev/reventless-core/commit/79dd49ae29feb95ed88c836cd8827c8e68978889))


# 3.0.0-alpha.179 (2026-07-23)

### Bug Fixes

* **aws:** round-trip the DynamoDB Scan cursor in full-list connections ([0e21008](https://github.com/ReventlessDev/reventless-core/commit/0e2100860767a153a5c2f50a88fd6b501787c7f4))


# 3.0.0-alpha.178 (2026-07-22)

### Bug Fixes

* **core:** derive the disconnect schedule's rule name in one place ([6324a5b](https://github.com/ReventlessDev/reventless-core/commit/6324a5bc678a375688ec98571423f164b09375ae))


# 3.0.0-alpha.177 (2026-07-22)

* refactor!: retire the stale "Admin" vocabulary for platform-owned resources ([2770bd9](https://github.com/ReventlessDev/reventless-core/commit/2770bd96f309142bdfc65b9f36bd1a3ef60641bd))

### BREAKING CHANGES

* platform-owned resources are renamed Admin* -> Platform*
(PlatformDcbEventLog, PlatformDcbCmdTopic, PlatformEventColl). This replaces
a DynamoDB table, an SQS queue and an SNS topic — wipe and redeploy rather
than migrate. Both alpha AdminDcbEventLog tables held 0 items at the time of
the rename. MCP resource URI templates change from Admin/<field>/{id} to
Platform/<field>/{id}; MCP tool names are unaffected.



# 3.0.0-alpha.176 (2026-07-22)

* refactor!: retire the stale "core" vocabulary for platform things ([34e7480](https://github.com/ReventlessDev/reventless-core/commit/34e7480992bd58906a250b0a1ce6ff2c5ba45260))

### BREAKING CHANGES

* the built-in extension point is renamed Core.Plugin ->
Platform.Plugin. This replaces the CorePluginExtPointCmdTopic SQS queue
with PlatformPluginExtPointCmdTopic (a replacement, not an update) and
breaks every already-deployed plugin's connection until redeployed.
Wipe the alpha stack and redeploy fresh rather than migrating.

Build clean; 1349 tests green (interop 50, core 518, local 501, aws 280).



# 3.0.0-alpha.175 (2026-07-22)

### Features

* **aws:** give deployed resources a complete attribution tag schema ([f931a44](https://github.com/ReventlessDev/reventless-core/commit/f931a44ab311a4aff1cd73939b42e7e5221621c9))
* **aws:** unify the deployed entry-point dispatch boundary; add latency fields ([ad7b3f6](https://github.com/ReventlessDev/reventless-core/commit/ad7b3f60e7b2b2213677732bbf13f486043075ef))
* **core:** annotate event-collector logs with the element's comp ([eda413a](https://github.com/ReventlessDev/reventless-core/commit/eda413ab00eb8bb02b30e029af2d6221e3e9ba75)), closes [#1](https://github.com/ReventlessDev/reventless-core/issues/1)
* **core:** attribute piece resources to the component that owns them ([2ddd91a](https://github.com/ReventlessDev/reventless-core/commit/2ddd91ae1a5394257dec4b9b6e5021d5aa6e7f63))
* **core:** attribute shared substrate to the plugin that owns it ([a440d4f](https://github.com/ReventlessDev/reventless-core/commit/a440d4f827dfab9e2e9a763ffd9fc40240852e09))


# 3.0.0-alpha.174 (2026-07-21)

### Features

* **core:** populate pluginName + route MCP dispatch through shared helper ([06ec4f9](https://github.com/ReventlessDev/reventless-core/commit/06ec4f98b2dc23a8ef547a754d140e48268ee183))


# 3.0.0-alpha.173 (2026-07-20)

### Features

* **core:** annotate comp + causationId at the dispatch boundary ([ef6d56d](https://github.com/ReventlessDev/reventless-core/commit/ef6d56d0104dbdb21b7cfbb8f3b2b1ead9787595))


# 3.0.0-alpha.172 (2026-07-17)

### Bug Fixes

* **plugin:** scale heartbeat disconnect grace and enforce single-source interval ([7ba8fb7](https://github.com/ReventlessDev/reventless-core/commit/7ba8fb7bfbe023aba7b538329d2489f939b7fcea))


# 3.0.0-alpha.171 (2026-07-17)

### Features

* **runtime:** platform-supplied EP/task pod runtime floors ([37544d0](https://github.com/ReventlessDev/reventless-core/commit/37544d029d278bbcae6eeb0f583da07d6ce70f04))


# 3.0.0-alpha.170 (2026-07-16)

### Features

* **aws:** consume per-component runtime hints; fold into shared command Lambdas ([7ba2485](https://github.com/ReventlessDev/reventless-core/commit/7ba248579f2472f2fc847b26033927199353f3e6))
* **core:** honor per-component runtime hints for ExtensionPoints ([72d0218](https://github.com/ReventlessDev/reventless-core/commit/72d0218ec4f73d6a59230640c9ee4a538e6b8688))
* **core:** thread per-component runtime hints from plugin.json (spec/infra/core/local) ([a94f419](https://github.com/ReventlessDev/reventless-core/commit/a94f4199c4ac7eeeb24dd0a71d58fb73c1e514e6))


# 3.0.0-alpha.169 (2026-07-15)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.168 (2026-07-14)

### Bug Fixes

* **aws:** create EC publishToAggregates SendMessage grants — cross-plugin extension→DCB publishes no longer AccessDenied ([c2126df](https://github.com/ReventlessDev/reventless-core/commit/c2126df0b9af4a79a980f2668ffc18a7760ef4c3))
* **aws:** create heartbeat SendMessage grant at top level; document the pulumi.all side-channel gotcha ([6ffa06a](https://github.com/ReventlessDev/reventless-core/commit/6ffa06ac87070af4027ba5753ac7c2cb216a76d0))
* show debug logs on the local platform (both launch paths) ([81837d7](https://github.com/ReventlessDev/reventless-core/commit/81837d7e02abe1065a722b43b195adef2c836794))
### Features

* **core:** thread ~comp through Projection.handleAction for attributed action logging ([fa32d93](https://github.com/ReventlessDev/reventless-core/commit/fa32d93dedabea1b1f655f01a4ea769a5908b143))


# 3.0.0-alpha.167 (2026-07-14)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.166 (2026-07-14)

### Features

* **api:** merge-path codegen — stitchStandalone subgraph SDL + [@canonical](https://github.com/canonical) stamping (Phase 2) ([02ae93b](https://github.com/ReventlessDev/reventless-core/commit/02ae93b1c84a116ae47fb656cab17858a5df2c97))


# 3.0.0-alpha.165 (2026-07-13)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.164 (2026-07-13)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.163 (2026-07-13)

### Bug Fixes

* **admin:** skip over-long Source-C subscriptions on the ApiFragmentRegistry aggregate (deploy [#6](https://github.com/ReventlessDev/reventless-core/issues/6)) ([0977120](https://github.com/ReventlessDev/reventless-core/commit/0977120d5c6cb2331d9384747d136fe99855690e))


# 3.0.0-alpha.162 (2026-07-13)

### Bug Fixes

* **admin:** orphan resolvers on the ApiFragmentRegistry aggregate deploy (deploy [#5](https://github.com/ReventlessDev/reventless-core/issues/5)) ([9572344](https://github.com/ReventlessDev/reventless-core/commit/95723443bad8ae8143ceaea209827ee5bd4d0ae5)), closes [#2](https://github.com/ReventlessDev/reventless-core/issues/2)


# 3.0.0-alpha.161 (2026-07-13)

### Features

* **admin:** ApiFragmentRegistry singleton aggregate + ApiFragments read model (foundation) ([3203512](https://github.com/ReventlessDev/reventless-core/commit/3203512f8b312e7ce6361ffb7a89e6659364dcb8)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)
* **admin:** ApiFragmentRegistry slice→singleton-aggregate + reactive schema-push SideEffect ([cf70903](https://github.com/ReventlessDev/reventless-core/commit/cf709033f0d822248ebbcfe3fe6b4019b3c1e8a0)), closes [#4](https://github.com/ReventlessDev/reventless-core/issues/4)


# 3.0.0-alpha.160 (2026-07-13)

### Bug Fixes

* **api:** dual-auth arg-less IAM fields — extractLeadingName dropped the trailing colon ([ea34da2](https://github.com/ReventlessDev/reventless-core/commit/ea34da229164db63988ad035138c17ba9134ac55))


# 3.0.0-alpha.159 (2026-07-12)

### Bug Fixes

* **admin:** fix admin-DCB-on-AWS deploy — Output-in-option corruption + orphan resolvers ([edde07d](https://github.com/ReventlessDev/reventless-core/commit/edde07d1d7a89a47a7496d46fbf83fbadffa74a9))


# 3.0.0-alpha.158 (2026-07-12)

### Bug Fixes

* **deploy:** gate admin status-query resolvers on the schema push ([2634694](https://github.com/ReventlessDev/reventless-core/commit/2634694b3a122bc1db44d129769f5442e124d9b7))


# 3.0.0-alpha.157 (2026-07-12)

### Features

* **admin:** event-source the API fragment registry as admin DCB slices (Phase 2b) ([3fc40d2](https://github.com/ReventlessDev/reventless-core/commit/3fc40d247c54bf66ed84d625959f08299aa04a98))
* **admin:** event-source the UI fragment registry as admin DCB slices ([711581e](https://github.com/ReventlessDev/reventless-core/commit/711581e77c626e7d0fc35db8ec351f62a70bd8f2))
* **admin:** expose the API fragment registry as system-callable mutations (Phase 2d) ([8b1ec49](https://github.com/ReventlessDev/reventless-core/commit/8b1ec49813e67f303bc86d60470c9b95d2a8408e))
* **admin:** make the API fragment registry per-target (Domain | Platform) ([30491a9](https://github.com/ReventlessDev/reventless-core/commit/30491a9e14b4236c98cc756efb6de68ede1e77d7))
* **admin:** populate the API fragment registry on connect + status query (Phase 2c) ([106d96c](https://github.com/ReventlessDev/reventless-core/commit/106d96c904e135f8360d53e582f395c107db704a))
* **admin:** react to ApiFragment* events with a schema single writer (Phase 2e) ([59f9e46](https://github.com/ReventlessDev/reventless-core/commit/59f9e46c154d8ca2a34537974722014fc279de3e))
* **admin:** retire the Plugin-aggregate UI-fragment path in favour of the registry slices ([1dbc708](https://github.com/ReventlessDev/reventless-core/commit/1dbc708e7439b34ff970cc3d963d7835a8c6fd48))
* **admin:** serve Platform_UIFragments from the new UiFragmentRegistry slices ([7a47533](https://github.com/ReventlessDev/reventless-core/commit/7a47533acc95977fbeeb6375e94449056b655abc))
* **api:** neutralize core-emitted SDL — [@aws](https://github.com/aws)_subscribe moves to the AWS adapter (Phase 2a) ([9b27ec8](https://github.com/ReventlessDev/reventless-core/commit/9b27ec8f6ab2b7453b1c50b9891e89781ec3b31a))


# 3.0.0-alpha.156 (2026-07-11)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.155 (2026-07-11)

### Bug Fixes

* **build:** mark tests as dev-only sources so dependents don't compile them ([28b3b1c](https://github.com/ReventlessDev/reventless-core/commit/28b3b1ccfeaafc1d7050a86ce2362f32e4299187))


# 3.0.0-alpha.154 (2026-07-11)

### Bug Fixes

* **plugin-lifecycle:** heal message decode of definitions persisted before a schema field existed ([6bb3e72](https://github.com/ReventlessDev/reventless-core/commit/6bb3e7259ad606a0f77fb670bcfc680256592003))
### Features

* **monitoring:** deploy-time Monitoring hook seam for provisioned execution units ([30f1c23](https://github.com/ReventlessDev/reventless-core/commit/30f1c23ba118805dae83af9115341f4aff6db92b))


# 3.0.0-alpha.153 (2026-07-10)

### Features

* **plugin-structure:** capture per-component chapter grouping for the deployed graph ([f9c88a9](https://github.com/ReventlessDev/reventless-core/commit/f9c88a9a48d8c032ffe23f9e5277caf12c29e85c))
* **plugin-structure:** carry translation-slice externalSystem into the deployed structure ([80c0cda](https://github.com/ReventlessDev/reventless-core/commit/80c0cda3b6d5fc6625d4b285f41505028f1dd06f))


# 3.0.0-alpha.152 (2026-07-10)

### Features

* **plugin-lifecycle:** expose command/event/consumed-event metadata on plugin hooks for StateChange/StateView slices ([194abf3](https://github.com/ReventlessDev/reventless-core/commit/194abf30460ae0140a7900d8ca67d671b15deb3a))


# 3.0.0-alpha.151 (2026-07-10)

### Bug Fixes

* **plugin-lifecycle:** backfill plugin kind onto existing rows via deploy-time RedetectPlugin ([502dbd6](https://github.com/ReventlessDev/reventless-core/commit/502dbd65d1fdd5b8beae8a7b96df06dcfa32fe3e))
* **plugin-lifecycle:** make read-model kind nullable so kind-less rows don't null the admin Plugins query ([671c4f6](https://github.com/ReventlessDev/reventless-core/commit/671c4f6cbbdde32a8dced7290fc8aa5b0063536f))


# 3.0.0-alpha.150 (2026-07-10)

### Features

* **reventless-ppx:** add [@group](https://github.com/group)By state-field annotation → x-reventless-group-by ([9e7a7b2](https://github.com/ReventlessDev/reventless-core/commit/9e7a7b29e54fb4eda1c6a145c0e7b6dcf26940ee))


# 3.0.0-alpha.149 (2026-07-09)

### Bug Fixes

* **reventless-core:** DCB StateChangeSlice mutations use ${plugin}_${command}, not ${plugin}_${slice}_${command} ([c5874d2](https://github.com/ReventlessDev/reventless-core/commit/c5874d27ad63e6af5c639c8b6c6f8596fd7f682b))


# 3.0.0-alpha.148 (2026-07-09)

### Bug Fixes

* **reventless-core:** DCB StateChangeSlices expose one mutation per command constructor ([136fe93](https://github.com/ReventlessDev/reventless-core/commit/136fe93c56c2e5115eb60d792e9d5e9c07eecc2b))


# 3.0.0-alpha.147 (2026-07-08)

### Bug Fixes

* **reventless-core:** composite DCB slices can read back their own events ([4604a91](https://github.com/ReventlessDev/reventless-core/commit/4604a9159fb8bf59b2191ad69fee6613c7f75cd9))


# 3.0.0-alpha.146 (2026-07-08)

### Features

* **reventless-core:** classify plugins by kind in the lifecycle read model ([64e3f22](https://github.com/ReventlessDev/reventless-core/commit/64e3f22b8114a771886b7c8ec023e95971413c0b))


# 3.0.0-alpha.145 (2026-07-08)

### Bug Fixes

* **reventless-aws:** stop admin-base schema clobber of split-mode DomainApi ([afce85f](https://github.com/ReventlessDev/reventless-core/commit/afce85fa57474735cea3dcb1c2a151c2d8804f0e))


# 3.0.0-alpha.144 (2026-07-07)

### Bug Fixes

* **reventless-aws:** thread inferred DCB scope into the deployed command handler ([4d8327f](https://github.com/ReventlessDev/reventless-core/commit/4d8327fad8659a1cde8c36098c72392737437af1))


# 3.0.0-alpha.143 (2026-07-06)

### Features

* **reventless-aws:** classic EventLog Postgres deploy-time wiring + relay (B1 vertical) ([8235ba4](https://github.com/ReventlessDev/reventless-core/commit/8235ba44e506f7094d17251405c6a05c39789805))


# 3.0.0-alpha.142 (2026-07-05)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.141 (2026-07-05)

### Features

* @[@reventless](https://github.com/reventless).systemCallable slice opt-in for deploy-time system callers ([c5ed537](https://github.com/ReventlessDev/reventless-core/commit/c5ed537309f8e4b7d4a4d4af1ed1ec83d060aea3))


# 3.0.0-alpha.140 (2026-07-05)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.139 (2026-07-05)

### Features

* **postgres:** add reventless-postgres backend + local-platform integration ([6913200](https://github.com/ReventlessDev/reventless-core/commit/69132001f9271e832a5af33416acd5b645feaf47))


# 3.0.0-alpha.138 (2026-07-04)

### Features

* **core:** wire aggregate snapshots into the command callback (aggregate-snapshotting plan, step 5) ([09fda78](https://github.com/ReventlessDev/reventless-core/commit/09fda78a19bb758482111cebedfdb115d0ec7a35))


# 3.0.0-alpha.137 (2026-07-03)

### Features

* **core,local,aws:** EventLog snapshot storage surface, all backends (aggregate-snapshotting plan, steps 3+4) ([b6e50e2](https://github.com/ReventlessDev/reventless-core/commit/b6e50e2e5fe50b7372e54811f883fa91f6758dd1))
* **core:** in-process aggregate replay cache (aggregate-snapshotting plan, phase 1) ([89c75f3](https://github.com/ReventlessDev/reventless-core/commit/89c75f33116e929cb8f4208b33498bab42db45e2))
* **local:** DCB-axis projection checkpoints + startup catch-up (plan B5) ([8f9b11d](https://github.com/ReventlessDev/reventless-core/commit/8f9b11d24627bb6cc105d37af4974745444b80ba))
### Performance Improvements

* **core:** memoize message schemas, lazy projection logs, fail-closed slice cache (plan B6) ([b9e423c](https://github.com/ReventlessDev/reventless-core/commit/b9e423cb27932c4b6b5a123d3ae80d2239341d61))


# 3.0.0-alpha.136 (2026-07-02)

### Bug Fixes

* **core,local:** projection/publisher/bus correctness (plan A5,A7) ([86e27a5](https://github.com/ReventlessDev/reventless-core/commit/86e27a5d68873d7dd9e746f9b4126f4d5bad63c9))


# 3.0.0-alpha.135 (2026-06-29)

### Features

* external-system boxes for translation slices (Event Graph data) ([3f8ad39](https://github.com/ReventlessDev/reventless-core/commit/3f8ad39b78a3cb1182d59a0e1fb203b7dcb7379b))


# 3.0.0-alpha.134 (2026-06-27)

### Bug Fixes

* **dcb:** harden scope inference against real catalog (partitionHint + rule 3) ([acea3f8](https://github.com/ReventlessDev/reventless-core/commit/acea3f8bb0e96a0993d81fd1aa521e9456982a13))
* **dcb:** only infer cross-partition for SCALAR foreign references ([57416bf](https://github.com/ReventlessDev/reventless-core/commit/57416bf150df4c801577a60bf72f69abe9c701a8))
### Features

* **dcb:** add tag-scope inference core + runtime diff logging (Phase 1) ([5e17560](https://github.com/ReventlessDev/reventless-core/commit/5e17560fefc4272deb8b501dcb8ecef11c3a7c23))
* **dcb:** filter written tags per event type — stop the foreign-GSI over-write ([e2c8b2a](https://github.com/ReventlessDev/reventless-core/commit/e2c8b2ae7e4db95232c27c3bbf0cbf31d4315469))
* **dcb:** thread inferred tag scope into the decision-query wiring (Phase 2) ([63445b2](https://github.com/ReventlessDev/reventless-core/commit/63445b239bc368932b043872ca16b6c35f723566))
* **dcb:** validate [@cross](https://github.com/cross)Partition annotations against inferred scope ([acbb387](https://github.com/ReventlessDev/reventless-core/commit/acbb3870d32bbd4ef7e61ed52795800b87660e93))


# 3.0.0-alpha.133 (2026-06-22)

### Bug Fixes

* **domain-graph:** route EP commands only with a real inbound protocol ([647d1fa](https://github.com/ReventlessDev/reventless-core/commit/647d1fa0194189f4d53cf5fca0f2ef4045b983f9))
* **reflection:** surface payload-less commands & events in the event graph ([71819cf](https://github.com/ReventlessDev/reventless-core/commit/71819cf71fc7b0b0e1fc64fb7dce23f84f69b38d))
### Features

* **structure:** mark API-exposed commands for the event-graph badge ([8cd6faa](https://github.com/ReventlessDev/reventless-core/commit/8cd6faa0a66c6cf1b4b5eea26df6f70c540b67a4))


# 3.0.0-alpha.132 (2026-06-21)

### Features

* **dcb:** cross-partition secondary-tag reads (Phase 7) ([9e1f8b3](https://github.com/ReventlessDev/reventless-core/commit/9e1f8b3595004b92148dd053aae380078baa42a3))
* **dcb:** per-slice readConsistency override for StateChangeSlice decision reads ([65516f7](https://github.com/ReventlessDev/reventless-core/commit/65516f7fc62daaad51edef2c668cc7b362506364))


# 3.0.0-alpha.131 (2026-06-21)

### Features

* **dcb:** emit provider-neutral retry/conflict metric signal ([58a7a1e](https://github.com/ReventlessDev/reventless-core/commit/58a7a1efcb85af53784c5013a7f97f161a779a10))
* **dcb:** eventual-first, strong-on-retry decision reads ([b920a66](https://github.com/ReventlessDev/reventless-core/commit/b920a663c1dbb3a13cb8bd27ecbfe0cfd8ec5d65))


# 3.0.0-alpha.130 (2026-06-21)

### Features

* **dcb:** warn on composite reads that silently miss extra-tagged events (Issue 5) ([9e14f68](https://github.com/ReventlessDev/reventless-core/commit/9e14f68c76b0e5acf95878d89693eec26e0e1760))


# 3.0.0-alpha.129 (2026-06-20)

### Features

* **dcb:** in-process decision-model projection cache for StateChangeSlice ([aaf1b62](https://github.com/ReventlessDev/reventless-core/commit/aaf1b62acea35d6caa2923b444a6f52ae77e902e))
* **dcb:** narrow query clauses to types that can carry each tag (Issue 14) ([6bceae6](https://github.com/ReventlessDev/reventless-core/commit/6bceae675b91154b5a1abf73a6aaca56533cbbe8))


# 3.0.0-alpha.128 (2026-06-20)

### Bug Fixes

* **dcb:** scope DynamoDB consistency fences to the partition tag ([2ecbd85](https://github.com/ReventlessDev/reventless-core/commit/2ecbd8599a6466c3a25299f4506dd5c5993367a8))


# 3.0.0-alpha.127 (2026-06-20)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.126 (2026-06-20)

### Features

* **plugin:** expose command/event/target metadata for DCB routing slices on plugin hooks ([5a838fd](https://github.com/ReventlessDev/reventless-core/commit/5a838fd8de975e6bee4220916a374a91e5f77d20))


# 3.0.0-alpha.125 (2026-06-20)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.124 (2026-06-18)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.123 (2026-06-18)

### Features

* **admin:** generate admin read-model query SDL from spec (parity) ([1545f77](https://github.com/ReventlessDev/reventless-core/commit/1545f77beec495cd8564be94a510fcf01903d28b))


# 3.0.0-alpha.122 (2026-06-18)

### Features

* **admin:** expose PluginHistory as a visible admin read model ([8a1d86e](https://github.com/ReventlessDev/reventless-core/commit/8a1d86ee30eddefe9a363eaf041e853c1d4e4af6))


# 3.0.0-alpha.121 (2026-06-18)

### Bug Fixes

* **aws:** reject mutations on Retired plugins in the runtime status gate ([0e9afdd](https://github.com/ReventlessDev/reventless-core/commit/0e9afdd30d15f537b54c9404ddc37a78d2219ee4))
* **core:** derive plugin module specifiers from @[@reventless](https://github.com/reventless).spec moduleUrl ([5bc47cb](https://github.com/ReventlessDev/reventless-core/commit/5bc47cbbcc83b7cb1bb8c2a3812a57c4d05b7fbb))
### Features

* **admin:** name-keyed plugin lifecycle aggregate + current view ([c6720d0](https://github.com/ReventlessDev/reventless-core/commit/c6720d089b71393803183600fde61dfa32d780b5))
* **admin:** PluginHistory lifecycle audit view (core + AWS) ([00402ca](https://github.com/ReventlessDev/reventless-core/commit/00402ca010e3e404928e9df5ed15f6a419924d46))


# 3.0.0-alpha.120 (2026-06-17)

### Bug Fixes

* **admin:** dedup plugin versions in UI manifest queries ([7a21ca3](https://github.com/ReventlessDev/reventless-core/commit/7a21ca30461622287a9d3f42fe54579fbdb75eb2))


# 3.0.0-alpha.119 (2026-06-17)

### Bug Fixes

* **packaging:** executable ppx binaries + promote phantom deps for standalone installs ([9b6bea2](https://github.com/ReventlessDev/reventless-core/commit/9b6bea24570b0b0654c825d560ef781c0295512a))
* feat!: rename Call directive to HandleDirective for naming consistency ([3fdf84a](https://github.com/ReventlessDev/reventless-core/commit/3fdf84a503b8ee9b07d0774e34c911f5d90d45d0))
* feat!: harmonize plugin make() across aggregate/DCB/hybrid; AutoUI default-on ([6f3b95e](https://github.com/ReventlessDev/reventless-core/commit/6f3b95e6aa8a136c6e837346c41a3a4dff0f9405))
### Features

* **core:** carry emitted-event field schemas in pluginStructure (Phase 6.3) ([693d452](https://github.com/ReventlessDev/reventless-core/commit/693d4529ee4c66a2a4a4b0d4d7efb104cf94bcab))

### BREAKING CHANGES

* out-of-tree plugins emitting Call(handler, msg) from
commandAction / eventAction / incomingCommandAction / outgoingCommandAction
must rename to HandleDirective(handler, directive). The callHandler<'msg>
type alias is now directiveHandler<'directive>.

Plan: docs/plans/done/directive-naming-consistency.md
* makeAutoUIManifest signature dropped ~aggregates and
~readModels; replaced with ~pluginStructure. Hand-written Plugin.res files
that pass ~uiBundleUrl to plugin.make must drop the arg and rely on the
generator-emitted env var read.



# 3.0.0-alpha.118 (2026-06-12)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.117 (2026-06-12)

### Features

* **vscode:** jump from event-graph nodes to source + show Internal components in the dev graph ([6a6e5e4](https://github.com/ReventlessDev/reventless-core/commit/6a6e5e466c6ea5c0c7315ccc37a538e0b496c99a))


# 3.0.0-alpha.116 (2026-06-11)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.115 (2026-06-10)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([f36e17c](https://github.com/ReventlessDev/reventless-core/commit/f36e17c407714ab9740393fac96865d6a5c143c9))
### Features

* **core:** richer command/state logging and working LOG_LEVEL control ([514901f](https://github.com/ReventlessDev/reventless-core/commit/514901f4b0324d55a65a8f7c07675238b908b2d4))
* **core:** richer StateChangeSlice command-handler logging ([4ed036b](https://github.com/ReventlessDev/reventless-core/commit/4ed036b7c1b4549d05102f3639eb16f76557140f))
* **logging:** operational hygiene — truncation, ISO time, service field, Insights guide (Tier 3) ([ed9f98e](https://github.com/ReventlessDev/reventless-core/commit/ed9f98e8d015213d04a9a546fe108a70e6bfcee8))
* **logging:** sink-aware ANSI formatting — clean JSON in non-TTY sinks (Tier 1) ([32ae533](https://github.com/ReventlessDev/reventless-core/commit/32ae5337a45ff9cbd26754b5b1c71c5c7070507b))
* **logging:** structured JSON fields + correlationId/requestId tracing (Tier 2) ([7335638](https://github.com/ReventlessDev/reventless-core/commit/7335638c7b7da376e2368dd829c3a26290114d5e))
* **reventless-core:** extension-point source events in pluginStructure ([9c47a0e](https://github.com/ReventlessDev/reventless-core/commit/9c47a0ea9a1643ac12fbe8dc1c43244e580de024))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.114 (2026-06-08)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.113 (2026-06-08)

### Features

* **logging:** operational hygiene — truncation, ISO time, service field, Insights guide (Tier 3) ([42f8d49](https://github.com/ReventlessDev/reventless-core/commit/42f8d49ebdb20beaf0ec20a0d2cc2561b4e11ab0))
* **logging:** sink-aware ANSI formatting — clean JSON in non-TTY sinks (Tier 1) ([7da6256](https://github.com/ReventlessDev/reventless-core/commit/7da62568eaa06c2bedf5d7ad6d10b1ec006a6b75))
* **logging:** structured JSON fields + correlationId/requestId tracing (Tier 2) ([49738c5](https://github.com/ReventlessDev/reventless-core/commit/49738c5e54f0707b4a9c6991c07c61abe41ccf64))


# 3.0.0-alpha.112 (2026-06-08)

### Features

* **reventless-core:** extension-point source events in pluginStructure ([1e1d925](https://github.com/ReventlessDev/reventless-core/commit/1e1d9258b5a228b9fdfa003348a5367281573b3c))


# 3.0.0-alpha.111 (2026-06-07)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.110 (2026-06-06)

* refactor(reventless-local)!: rename reventless-in-memory to reventless-local ([966855f](https://github.com/ReventlessDev/reventless-core/commit/966855fd31e518d56a381bf40204735809cead15))

### BREAKING CHANGES

* @reventlessdev/reventless-in-memory -> @reventlessdev/reventless-local;
namespace ReventlessInMemory -> ReventlessLocal.



# 3.0.0-alpha.109 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.108 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.107 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.106 (2026-06-04)

### Features

* **core:** richer command/state logging and working LOG_LEVEL control ([284e562](https://github.com/ReventlessDev/reventless-core/commit/284e56217b90e29c42421926e507258332f11e11))
* **core:** richer StateChangeSlice command-handler logging ([6fbab5c](https://github.com/ReventlessDev/reventless-core/commit/6fbab5c7a2248d919f656767f5c248811d1a6174))


# 3.0.0-alpha.105 (2026-06-04)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.104 (2026-05-28)

### Bug Fixes

* **framework:** align DCB event tags with query tags and relax fence check when slice observed nothing ([de21635](https://github.com/ReventlessDev/reventless-core/commit/de21635bcb026d73cad0eef5561b6779df81fdc2))
* **framework:** wire user extensions with mapIncomingEvent-only to publish to their Delegate cmd-topic ([fb4644b](https://github.com/ReventlessDev/reventless-core/commit/fb4644be789b6271bebeaa1f5984f0278b45ec14))


# 3.0.0-alpha.103 (2026-05-28)

### Bug Fixes

* **framework:** normalise DcbEventLog meta.service before storage append ([4f6ec77](https://github.com/ReventlessDev/reventless-core/commit/4f6ec77ed0c943cfe83f8707fd926c19e57df3eb))


# 3.0.0-alpha.102 (2026-05-27)

### Bug Fixes

* **framework:** wire plugin ExtensionPoints into EventCollector runtime context ([2ce8dff](https://github.com/ReventlessDev/reventless-core/commit/2ce8dff426b576811a28c012934d77ecba8a33c0))


# 3.0.0-alpha.101 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.100 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.99 (2026-05-27)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.98 (2026-05-26)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.97 (2026-05-26)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.96 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.95 (2026-05-25)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.94 (2026-05-25)

### Features

* **live-updates:** consolidate StateTopic Lambda + admin RMs live-update ([7b158c7](https://github.com/ReventlessDev/reventless-core/commit/7b158c71c97eb114d2453b81a1e8cf46e4f0bdb2))


# 3.0.0-alpha.93 (2026-05-21)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.92 (2026-05-21)

### Bug Fixes

* **admin:** register admin queryFieldNames under read-model Spec.name ([f5c10f8](https://github.com/ReventlessDev/reventless-core/commit/f5c10f80068e45329533547203f5417029ea48b7))


# 3.0.0-alpha.91 (2026-05-21)

### Bug Fixes

* **admin:** close AppSync schema-push vs CreateDataSource race in admin barrier ([46b61f9](https://github.com/ReventlessDev/reventless-core/commit/46b61f9136fcc70c52cf18220a5b5945202631ce))
* feat(admin)!: replace direct DynamoDB retire write with Retire/Retired event flow ([7f5f018](https://github.com/ReventlessDev/reventless-core/commit/7f5f018e714e247331d143c304c0d671c2ac7c84))

### BREAKING CHANGES

* Platform.deployPlugin no longer accepts ~version. Generated
Main.res files are regenerated; any direct caller must drop the arg.



# 3.0.0-alpha.90 (2026-05-20)

### Bug Fixes

* **admin:** name the platform Plugins read model in the plural ([afa11a8](https://github.com/ReventlessDev/reventless-core/commit/afa11a8b7314bad5681006c93aa44196eb7c122f))


# 3.0.0-alpha.89 (2026-05-20)

### Bug Fixes

* **aws:** harden runtime AppSync schema update against transient clobber ([4d768e4](https://github.com/ReventlessDev/reventless-core/commit/4d768e434c28042242463e0341e1c543ddc12c63))


# 3.0.0-alpha.88 (2026-05-20)

### Bug Fixes

* **admin:** make cross-plugin SNS subscriptions actually wire (Phase 3 Step 4) ([8f727df](https://github.com/ReventlessDev/reventless-core/commit/8f727dfb20d137fc7fcc307c80c1007eab802a26))
### Features

* **plugin:** wire dcbEventLog into pluginDefinition for cross-plugin DCB routing (Phase 4) ([07b78f3](https://github.com/ReventlessDev/reventless-core/commit/07b78f359f8f039992ec0ce7922085b165695537))


# 3.0.0-alpha.87 (2026-05-19)

### Bug Fixes

* **aggregate:** preserve conflict detail in CommandRejected.errorDetail ([8ebf696](https://github.com/ReventlessDev/reventless-core/commit/8ebf69621f214c82bf38e91d2bfce2b4edd57ea7))
* **aggregate:** report non-conflict append errors via reportRejected ([b977d67](https://github.com/ReventlessDev/reventless-core/commit/b977d678bc5d963a868b55c444a67a71450a040c))
* **aws:** wrap TransactWriteCommand input via .make() before .send() ([a6d65b5](https://github.com/ReventlessDev/reventless-core/commit/a6d65b50986809fc06e8888b3374019bb28df281))


# 3.0.0-alpha.86 (2026-05-19)

### Bug Fixes

* **admin:** gate admin createResolvers on schema push to eliminate API-lock race ([cfd282a](https://github.com/ReventlessDev/reventless-core/commit/cfd282a65cea981c67d27309808471a4d7bfb5a3))


# 3.0.0-alpha.85 (2026-05-19)

### Bug Fixes

* **aws:** close AppSync resolver gaps for drift, inbound subs, slice query DBs ([8d10126](https://github.com/ReventlessDev/reventless-core/commit/8d10126168eade99e6dad19c8bac3f0dfa2240fa))
### Features

* **api:** batched-by-ids query field for single-key projections ([d5d836d](https://github.com/ReventlessDev/reventless-core/commit/d5d836de52a478fb096965d7c83882d6ef302508))


# 3.0.0-alpha.84 (2026-05-19)

### Bug Fixes

* **api:** align Source C subscription type with CommandResult mutation ([723882d](https://github.com/ReventlessDev/reventless-core/commit/723882df25d8544cf61a9ddb8fd9d423134e5fa1))
* **aws:** emit __typename in CommandResult mutation response ([aa05fb5](https://github.com/ReventlessDev/reventless-core/commit/aa05fb54e25fd7232b46ec9150bdd3a0c93080a8))
* refactor(aws)!: rename DCB Lambdas to <Plugin>StateChanges[Async] ([f2b20ca](https://github.com/ReventlessDev/reventless-core/commit/f2b20ca86c66cfd88d87696d89b745d70c5f156b))
### Features

* **api:** emit CommandResult! for aggregate-derived mutations ([5d0afb2](https://github.com/ReventlessDev/reventless-core/commit/5d0afb2e8c889a3ce20c37d66807f65b7196a6ff))
* **platform:** commandHandlerConfig for per-flavor Lambda tuning ([4154061](https://github.com/ReventlessDev/reventless-core/commit/4154061d9343f90ce61955992d9119d0f7a251e1))

### BREAKING CHANGES

* this is a Pulumi resource rename without `aliases`,
so `pulumi up` will destroy and recreate the DCB Lambda, its SQS
queue(s), the AppSync DataSource and resolvers, and associated IAM.
In-flight FIFO messages on async StateChangeSlices are lost. Plan a
maintenance window for stacks with sustained async DCB traffic.



# 3.0.0-alpha.83 (2026-05-18)

### Bug Fixes

* **dcb:** Dcb_Builder.dcbCommandTopicQueueUrl — drop Option.map wrapper that emitted BS_PRIVATE_NESTED_SOME_NONE into Lambda env vars ([8f058f9](https://github.com/ReventlessDev/reventless-core/commit/8f058f918346e28618b97ce03c7177232d395a1e))


# 3.0.0-alpha.82 (2026-05-18)

### Bug Fixes

* **admin:** give projection files their own moduleUrl so RM lambdas don't load Platform.res ([78ef5ec](https://github.com/ReventlessDev/reventless-core/commit/78ef5ece65575671d7fce877b0cf5adf578dfd05))
* **eventlog:** surface defects in append-failure msg via Cause.pretty ([b237f2a](https://github.com/ReventlessDev/reventless-core/commit/b237f2aac4800c8ac8c8ddc3fa16d4484e2c9c78))
* **plugin:** split Connect mapping out of _Builder so Lambda layer can load it ([937935a](https://github.com/ReventlessDev/reventless-core/commit/937935a2d65e3bc61b2b94623a2f9c5c1b7a46df))
* **spec:** restore payload-less filter in extractVariantNames; route acceptedTags through extractAllVariantNames ([208f644](https://github.com/ReventlessDev/reventless-core/commit/208f644cc0e21cb7c2ad3cf7bf43b5e7a99732f7))
### Features

* **admin:** cross-plugin SNS subscription manager in AdminEventCollector (Phase 3 Step 1) ([8f8544c](https://github.com/ReventlessDev/reventless-core/commit/8f8544c176c065b3cccb42e6eee4cdfd03b40d48))
* **plugin:** unblock admin → plugin Connect via Plugin_Callback at runtime ([4076ddf](https://github.com/ReventlessDev/reventless-core/commit/4076ddf8a5c8d6c323c9ea188774030ff535b8f9))
* **plugin:** wire end-to-end user-extension dispatch through plugin EventCollectors ([f616abe](https://github.com/ReventlessDev/reventless-core/commit/f616abe169289f836f8e538b5419cb82cda886d7))


# 3.0.0-alpha.81 (2026-05-17)

### Bug Fixes

* **aggregate:** surface DynamoDB append-failure cause to logs ([4169748](https://github.com/ReventlessDev/reventless-core/commit/4169748d64c627ea5075ac7a5127273c74a8c177))


# 3.0.0-alpha.80 (2026-05-17)

### Bug Fixes

* **deps:** pin sury-ppx to 11.0.0-alpha.2 to prevent prerelease drift ([c9d05fe](https://github.com/ReventlessDev/reventless-core/commit/c9d05fe5118a9c0442ca3e071f2606b3a139fc81))


# 3.0.0-alpha.79 (2026-05-17)

### Bug Fixes

* **aws:** wire schedulerRoleArn through admin registers; default heartbeat to 5 min ([f9580a2](https://github.com/ReventlessDev/reventless-core/commit/f9580a2fc7f85a67747ccaab87358f303bd90ab9))


# 3.0.0-alpha.78 (2026-05-17)

### Bug Fixes

* **deps:** pin sury to 11.0.0-alpha.4 to unblock Lambda Layer deploys ([643d925](https://github.com/ReventlessDev/reventless-core/commit/643d92527fa9d092da9bef8547591e39a4c609dd))


# 3.0.0-alpha.77 (2026-05-17)

### Bug Fixes

* **aws:** pass pluginId through onHeartbeatEpChannelAvailable so heartbeat Lambda has PLUGIN_ID ([cc983bf](https://github.com/ReventlessDev/reventless-core/commit/cc983bf5b737cf282f1bdeab7e2a3e95531d59ef))
### Features

* **admin:** strip plugin version at GraphQL boundary for UI-facing pluginIds ([a03f028](https://github.com/ReventlessDev/reventless-core/commit/a03f0283c020b38fae26bbef1fb702fa928af95b))


# 3.0.0-alpha.76 (2026-05-17)

### Bug Fixes

* **admin:** invoke resolversMaker for admin read models so Platform_Plugins gets an AppSync resolver ([3307e9b](https://github.com/ReventlessDev/reventless-core/commit/3307e9b59343e691e3930e235c266fb9056959b7))


# 3.0.0-alpha.75 (2026-05-16)

### Bug Fixes

* **admin:** attach AppSync resolvers to Platform_Plugin(s)/PlatformEventGraph(s) ([c2cd069](https://github.com/ReventlessDev/reventless-core/commit/c2cd069880f028296de5bb625984916e9e280fe6))


# 3.0.0-alpha.74 (2026-05-16)

### Bug Fixes

* also filter Internal queryables from pluginStructure ([abdf247](https://github.com/ReventlessDev/reventless-core/commit/abdf2472299e975f7d1aa4b31318ba7e9919a206))
### Features

* **ppx:** add @[@reventless](https://github.com/reventless).visibility to hide components from AutoUI ([bd302cf](https://github.com/ReventlessDev/reventless-core/commit/bd302cfc5bd5d4dfe50c8e1bf8596ab67e36c74e))


# 3.0.0-alpha.73 (2026-05-16)

### Bug Fixes

* **admin:** emit Source C subscription fields for admin Plugin mutations ([36b034e](https://github.com/ReventlessDev/reventless-core/commit/36b034ee5af687895745580427fb3f091a1c76fe))


# 3.0.0-alpha.72 (2026-05-16)

### Bug Fixes

* **api:** match admin command variants by name not position ([8aabea3](https://github.com/ReventlessDev/reventless-core/commit/8aabea3704879b63b69ee184cf8fdd85cf0a1e55))
* **core:** align Plugin RM UIDefinitions schema with SDL for AutoUI ([99dd7c0](https://github.com/ReventlessDev/reventless-core/commit/99dd7c0d9442f8b2ecd5e93989dc3116279bd70c))
* **core:** populate Plugin admin allowedStates + statusField for AutoUI filter ([2a7fe34](https://github.com/ReventlessDev/reventless-core/commit/2a7fe34393e1feece7b2de6bad535e8e0d4e1e91))
* **core:** restore payload-less filter for event-schema extraction ([664d88f](https://github.com/ReventlessDev/reventless-core/commit/664d88f24f19f967f9680694d947f766bd4bc263))
* **ppx:** drop [@allowed](https://github.com/allowed)States witness; spec.status as option<string> ([cc0eed0](https://github.com/ReventlessDev/reventless-core/commit/cc0eed0e499c70009603619dd9f23a6bb2dd35df))
### Features

* add onPluginStatusChange subscription contract + in-memory emit ([1859dae](https://github.com/ReventlessDev/reventless-core/commit/1859daefec3e74ad4e0a87c11cc45b32f99f6962))
* **admin:** expose built-in Platform admin plugin in host shell Auto UI ([e9a8cb2](https://github.com/ReventlessDev/reventless-core/commit/e9a8cb20efb958e582738720ddb5812bdf950876))
* complete plugin status gate on both adapters with tiered error codes ([2a8309b](https://github.com/ReventlessDev/reventless-core/commit/2a8309bbf324b276dbcede1be85a5f90dedd82eb))
* **ppx:** [@status](https://github.com/status) field annotation + [@allowed](https://github.com/allowed)States command annotation ([15f0478](https://github.com/ReventlessDev/reventless-core/commit/15f0478209dbb4e5d385332cf8cf320c694ac1c1))
* **spec:** allowedStates + statusField metadata for AutoUI command filtering ([b5d138b](https://github.com/ReventlessDev/reventless-core/commit/b5d138bb706515f7c6ba5daf7f4ef481cc35d024))
* wire admin Plugin aggregate through standard auto-resolver flow ([73a58d3](https://github.com/ReventlessDev/reventless-core/commit/73a58d3b93922989a51bc15724dd92baa15b7037))


# 3.0.0-alpha.71 (2026-05-14)

### Bug Fixes

* **admin:** drop UIFragments auto-query, keep flat Platform_UIFragments ([b615481](https://github.com/ReventlessDev/reventless-core/commit/b61548148cc998b65c696607022c5fa01935e491))
### Features

* **admin:** add Platform_UIFragments GraphQL query ([cf1ae27](https://github.com/ReventlessDev/reventless-core/commit/cf1ae27d19bf396dfa71c2539fd59874c9118ca0))
* **auth:** enforce per-spec authorization at in-memory resolvers ([32c6552](https://github.com/ReventlessDev/reventless-core/commit/32c65522cf4afb61c7c56f8828a95af8db4a0ad4))
* **auth:** expose payload-less commands to GraphQL + per-constructor authz test ([7a55b27](https://github.com/ReventlessDev/reventless-core/commit/7a55b27ea04e84368909b24fc5ca29f415d108da))
* **auth:** scaffold provider-agnostic auth abstraction ([a273c10](https://github.com/ReventlessDev/reventless-core/commit/a273c10d4598d9d2fdcc7428dde3278818aba9b8))
* **auth:** Stage E2 — lift spec-level Authorization.permission into [@aws](https://github.com/aws)_auth ([5f10fc9](https://github.com/ReventlessDev/reventless-core/commit/5f10fc94f501ad6e6f0d677f754acc3761281ab3))
* **ppx:** inline-spec walk + Spec module types require authorization ([7db9ec0](https://github.com/ReventlessDev/reventless-core/commit/7db9ec0f186578ce0088973dba22da9257be6a61))


# 3.0.0-alpha.70 (2026-05-13)

* feat(spec)!: standardise event/command envelope (StoredEvent, optional meta, position, persisted DCB meta, causation) ([7ef3176](https://github.com/ReventlessDev/reventless-core/commit/7ef3176c6330810c817f43a52b881b5a0efee30e))

### BREAKING CHANGES

* meta.ip / meta.user go from required `string` to optional
record fields (`?: string`). Code that did `meta.user == "unknown"` to
detect system messages must check for field absence. Storage tables built
before this change are not migrated (greenfield — recreate the EventLog /
DcbEventLog tables; DynamoDB range key renamed from `seq` to `position`,
SQLite dcb_event gains meta and recorded_at columns).



# 3.0.0-alpha.69 (2026-05-10)

### Bug Fixes

* **aggregate:** propagate decide-errors as Rejected outcomes ([7eb1d59](https://github.com/ReventlessDev/reventless-core/commit/7eb1d599dd7d02791bffa915c19c40479ce6e9da))


# 3.0.0-alpha.68 (2026-05-05)

### Features

* **dcb:** allow plural *Ids field names with shared singular tag key ([19a5167](https://github.com/ReventlessDev/reventless-core/commit/19a5167ed904c6152c137af738f869ee4d26287e))


# 3.0.0-alpha.67 (2026-05-04)

### Bug Fixes

* **aws:** drop empty Config functor args; thread per-spec metadata as direct params ([17837a3](https://github.com/ReventlessDev/reventless-core/commit/17837a3fde52581a06516c69c80e6a1ea5689d9a))
* **dcb:** derive envelope id from command partition tag in makeGenerateCommand ([bf44d9e](https://github.com/ReventlessDev/reventless-core/commit/bf44d9e2da877200075efb40f35013417f6b6200))


# 3.0.0-alpha.66 (2026-05-03)

### Bug Fixes

* **core:** canonical pluralization for read model query field names ([71312a3](https://github.com/ReventlessDev/reventless-core/commit/71312a3554359057e05abd9881fe2689dc97e73a))
* **core:** exclude *Id / *Ids fields from labelField inference ([01b2944](https://github.com/ReventlessDev/reventless-core/commit/01b29440b2f32de44aa4ce1e63d12c08c0737bd1))


# 3.0.0-alpha.65 (2026-05-03)

### Bug Fixes

* **tests:** drop redundant ReventlessCore prefix in Platform_UIDefinitionsApiTest ([4585564](https://github.com/ReventlessDev/reventless-core/commit/4585564a841642b72bacf72a4192167cb0a34ef9))
### Features

* **aws:** mirror Platform_UIDefinitions GraphQL query — Lambda DataSource backed by Plugin read model ([76e57cc](https://github.com/ReventlessDev/reventless-core/commit/76e57ccc681a66be4909bd94e131145978169c9c))


# 3.0.0-alpha.64 (2026-05-03)

### Bug Fixes

* **api:** wire deriveObjectSchema into Plugin_Structure queryable defs ([1a14ff6](https://github.com/ReventlessDev/reventless-core/commit/1a14ff6ad7652eb733a7197ef3b072fedf514f89))
* **automation-slice:** detach phase 2 from event-subscriber fiber ([ddaebfc](https://github.com/ReventlessDev/reventless-core/commit/ddaebfc2e13c3b0e9b3de1380ca4fa49c1c12630))
* **outbound-translation:** detach phase 2 from event-subscriber fiber ([ed1c10c](https://github.com/ReventlessDev/reventless-core/commit/ed1c10c9f0b42d7e0940274bd77f41da1f7de78d))
* **plugin:** silence false-positive own-DCB-eventlog warning + correct example Delegate.name ([df721b2](https://github.com/ReventlessDev/reventless-core/commit/df721b2ce716fd2952f80177999ca11798a08117))
* feat(ppx)!: add @@reventless.mappings/extension/task; collapse AutomationSlice.Make to 2 args ([c0268ac](https://github.com/ReventlessDev/reventless-core/commit/c0268ac42c1c887fe25467af61b412ab2e27a5a7))
### Features

* **admin:** emit AutomationSlice, InboundTranslation, and broader EventTypeMatch cross-plugin edges ([a3e16a9](https://github.com/ReventlessDev/reventless-core/commit/a3e16a958e76128f53c5e1e434220abc110e9fb7))
* **logger:** prefix plugin-component logs with stable-color [PluginName] bracket ([ed61eaf](https://github.com/ReventlessDev/reventless-core/commit/ed61eaf5cf84d8b8925c148050a2c51ddb65226a))

### BREAKING CHANGES

* Platform.AutomationSlice.Make is now 2-arg (Spec, Automation).
External callers must either rerun generate-plugin or merge their _Mappings
contents into _Automation (or add the same two-line bridge).

Verified: zero warnings, 1174/1175 tests pass — the single failing test
(OrderingE2ETest "after syncing missing product, PlaceOrder succeeds") was
confirmed pre-existing on alpha (the known testPromise concurrency race).



# 3.0.0-alpha.63 (2026-04-28)

### Bug Fixes

* **test:** polyfill globalThis.crypto for uuid v13 in Jest 27 VM context ([5bcdb96](https://github.com/ReventlessDev/reventless-core/commit/5bcdb967a23ae6488f2c89e565c98041880be96f))
### Features

* **api:** auto-derive Filter/OrderBy from state annotations ([320001f](https://github.com/ReventlessDev/reventless-core/commit/320001f69dfc1166974932014dcf85f872aaba62))
* **aws:** server-side filter/sort on connection list resolver ([baa3f4e](https://github.com/ReventlessDev/reventless-core/commit/baa3f4e7937ff14d8e6ad2b309dbae57a242cf47))
* **ppx:** add [@drill](https://github.com/drill)Target and [@collapsed](https://github.com/collapsed) rendering hints ([9de6499](https://github.com/ReventlessDev/reventless-core/commit/9de6499a458a1a29f51f67df03b607bdb46c707c))
* **ppx:** add [@hidden](https://github.com/hidden) and [@summary](https://github.com/summary) visibility annotations ([f26b05c](https://github.com/ReventlessDev/reventless-core/commit/f26b05cd561f1a879ed74135a3446f1faf29ad21))
* **ppx:** add [@scan](https://github.com/scan) and [@scan](https://github.com/scan)Sort opt-in for server-side filter/sort ([534a4bf](https://github.com/ReventlessDev/reventless-core/commit/534a4bf2116ec6f597f87dadc785767c3dc54ace))
* **ppx:** propagate state annotations to JSON Schema as x-reventless-* properties ([5ce39e4](https://github.com/ReventlessDev/reventless-core/commit/5ce39e4d22dca7d5ae3577b6210e40dd81cef4f5))


# 3.0.0-alpha.62 (2026-04-27)

### Bug Fixes

* **in-memory:** resolve extension wirings via Output chain and use firePlatformDeployedHook ([3037fc7](https://github.com/ReventlessDev/reventless-core/commit/3037fc7af05574163873eefdb227b5421118c323))


# 3.0.0-alpha.61 (2026-04-26)

* refactor(automation)!: drop tagSet and toTags from Mapping API ([c9cd7f2](https://github.com/ReventlessDev/reventless-core/commit/c9cd7f2a1c1758990cb3d83a6876348477fe89d6))
* feat!: mixed-source AutomationSlice — Plan 04 ([fae3fbf](https://github.com/ReventlessDev/reventless-core/commit/fae3fbf93b12ecf62d0883fe7335ed73c6f52d67))
### Features

* **core:** convert slice builders to two-arg (Spec, Impl) form — Phase 2 of Spec-First series ([4c994f3](https://github.com/ReventlessDev/reventless-core/commit/4c994f3d62003da26f5fc6a5b2a9fc9264dc241e))
* enable mixed-source ReadModel — Aggregate + DCB projections (Plan 03) ([2a5f9de](https://github.com/ReventlessDev/reventless-core/commit/2a5f9de1df23cac39fc292dbad23cf16ad0aece4))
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



# 3.0.0-alpha.60 (2026-04-24)

**Note:** Version bump only for package @reventlessdev/reventless-core





# 3.0.0-alpha.59 (2026-04-24)

### Bug Fixes

* **dcb:** guard hasDcb on StateChangeSlices only — prevent crash when admin has stateViewSlices but no producers ([198f14a](https://github.com/ReventlessDev/reventless-core/commit/198f14ae4b75a01ac7d10b77cd4d7c3a48f4e7b0))
* **deps:** add uuid as direct dependency of reventless-core ([87bf8cc](https://github.com/ReventlessDev/reventless-core/commit/87bf8cca3b8ee8637a27567f77017ee3103bf445))
### Features

* **admin:** convert PlatformEventGraph from StateViewSlice to ReadModel ([df5746b](https://github.com/ReventlessDev/reventless-core/commit/df5746bbb419833361c2fb47ed607e2ab85ced47))
* **gwt:** extract GWT test DSLs into @reventlessdev/reventless-gwt package ([dd64b4e](https://github.com/ReventlessDev/reventless-core/commit/dd64b4e1fd0bb203821d055b6743a52aec1836fb))
* **gwt:** silence CLI logs by default; add vscode testing guide ([9f124da](https://github.com/ReventlessDev/reventless-core/commit/9f124dac32a408ca88011d9b15e4de6bde624c74))


# 3.0.0-alpha.58 (2026-04-22)

### Bug Fixes

* **core:** correct plugin structure graph and dcb event publishing ([a61a9d0](https://github.com/ReventlessDev/reventless-core/commit/a61a9d024cffdf36faafc6bec8b8c04221ca3db2))
* **core:** suppress Plugin_Callback log for unhandled events ([8df817d](https://github.com/ReventlessDev/reventless-core/commit/8df817d79fa24ea0c0229cfd3c11b0cded9b8280))
* **infra:** harmonize extension and extension-point logging ([ba01793](https://github.com/ReventlessDev/reventless-core/commit/ba0179311c4a5ac66dfa960ed819b1c70492549f))
* preserve ANSI codes in EffectLogger Array message branch ([d1444b6](https://github.com/ReventlessDev/reventless-core/commit/d1444b666595e9bf5f43d75f6fae47434c6ef7b6))
* wire DCB cross-plugin event routing and AutoUI command linking ([8baabad](https://github.com/ReventlessDev/reventless-core/commit/8baabad8bce02ab0954a0eeefffb4cf5f448e1e7))
### Features

* add composite [@display](https://github.com/display)Name annotation with projected displayName column ([115f550](https://github.com/ReventlessDev/reventless-core/commit/115f5506231f635e261d977da0ca32bdabef817f))
* **api:** type *Id/*Ids fields as ID in GraphQL schema by naming convention ([9d5f6c4](https://github.com/ReventlessDev/reventless-core/commit/9d5f6c489a60a4b1108bdc7cb824f8f2d56d644a))
* **build:** migrate from npm to pnpm (hoisted layout) ([1de8b77](https://github.com/ReventlessDev/reventless-core/commit/1de8b7753b8f45c63ea3c8d9f64de2f27febd029))
* expose sourceNames on ReadModel.T for aggregate-to-read-model linking ([379f344](https://github.com/ReventlessDev/reventless-core/commit/379f3445cfd5d18b5d439dd9c6f3bd7d86bdc3d5))
* **logs:** bold event and command names in log output ([3b09f41](https://github.com/ReventlessDev/reventless-core/commit/3b09f41299bc1f851e15cfb7b8c4a8433f499c7d))
* **spec:** add Message.variantNameOfJson helper ([a9efb5f](https://github.com/ReventlessDev/reventless-core/commit/a9efb5f1d3ac6180ea8e04dc3c1c2f183d15a984))
* surface labelField and searchableFields on Platform_UIReadSideDef ([fb7bff8](https://github.com/ReventlessDev/reventless-core/commit/fb7bff8f6fca51c2ed9261adbfedec0f45777d59))


# 3.0.0-alpha.57 (2026-04-20)

### Bug Fixes

* **aws:** Source B push chain end-to-end ([d2b5cef](https://github.com/ReventlessDev/reventless-core/commit/d2b5cef2ff1dde197879461551e71d04e91962ac))
### Features

* add automationSlices, translation slices, and extensions to pluginStructure ([631e2f3](https://github.com/ReventlessDev/reventless-core/commit/631e2f3636f0a422e58712f70106c0df8effc1e9))
* cross-plugin edge assembly for Platform_EventGraph via query-time resolver ([6a2ba2b](https://github.com/ReventlessDev/reventless-core/commit/6a2ba2bccd7207dfccb81aec4b2c90e43c866f4d))
* enrich MCP tool descriptions with linkedViews and consistencyRead from pluginStructure ([221aad4](https://github.com/ReventlessDev/reventless-core/commit/221aad40ae096d01a066d955be397bb29fc18c59))
* Platform_EventGraph StateViewSlice aggregating cross-plugin event graph ([718f0be](https://github.com/ReventlessDev/reventless-core/commit/718f0bed258da62c4ff5f2ab188e2d43b85e91b6))
* **plugin-structure:** add mutationField to commandDef ([80f2c8d](https://github.com/ReventlessDev/reventless-core/commit/80f2c8db6a61a705f8b05cb7429187a4b69ccf37))


# 3.0.0-alpha.56 (2026-04-19)

### Dependency Updates

* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.38`
* **@reventlessdev/reventless-spec** updated to `^3.0.0-alpha.29`


# 3.0.0-alpha.55 (2026-04-18)

### Features

* **core:** AutoUI definition — makeAutoUIDefinition, Platform_UIDefinitions query, generator support ([513ca53](https://github.com/ReventlessDev/reventless-core/commit/513ca5399b0b6e5ae6a982fd15693de2ea208b8d))
* **core:** UI fragment registry — Phases 2–4 (lifecycle events, read model, subscription) ([ad62d0e](https://github.com/ReventlessDev/reventless-core/commit/ad62d0e1ae820f8fe4c2066b59db5363e6ca33a1))
* **core:** uiFragments manifest — Phase 1 implementation with generic types ([1e73f62](https://github.com/ReventlessDev/reventless-core/commit/1e73f623984118081d2b985c48521812e4f8417e))


# 3.0.0-alpha.54 (2026-04-18)

### Bug Fixes

* **subscriptions:** [@aws](https://github.com/aws)_subscribe injected into arg list when command has String! args ([b592b48](https://github.com/ReventlessDev/reventless-core/commit/b592b483d791387cbc73ba4e1779af3095512b25))
* **subscriptions:** limit Source C subscription args to one to stay within AppSync 5-arg cap ([d945548](https://github.com/ReventlessDev/reventless-core/commit/d9455482bca450f79fc719e75c05d5434a3fb8d6))
### Features

* **aws:** enable Source B state-change subscriptions (DynamoDB Stream → AppSync Events) ([960b203](https://github.com/ReventlessDev/reventless-core/commit/960b2035d843c2b97cf2014b05fb1a4f132e9984))


# 3.0.0-alpha.53 (2026-04-16)

### Bug Fixes

* **core:** extract resolver error hook to keep runtime free of Pulumi ([aa82c95](https://github.com/ReventlessDev/reventless-core/commit/aa82c95710a185847d6eef3298dd45d451862d3c))
* **graphql:** emit input types for nested mutation args; pass dataSourceName on subs ([9dc7107](https://github.com/ReventlessDev/reventless-core/commit/9dc7107328327470396cfe6e1e775846fee98992))


# 3.0.0-alpha.52 (2026-04-16)

### Bug Fixes

* **tests:** fix CommandGeneratorCallback test suite and update DCB tag assertion ([539419c](https://github.com/ReventlessDev/reventless-core/commit/539419ca1bd3e9ab12342415e6dd0bd0899b9928))
### Features

* **plugin-hooks:** implement Groups A-E of plugin-hook-metadata-and-schema-extensions ([4e95782](https://github.com/ReventlessDev/reventless-core/commit/4e957824d31666643a357873cba0403d52dd80b4))
* **subscriptions:** implement GraphQL subscriptions across AWS + in-memory ([a25a3b8](https://github.com/ReventlessDev/reventless-core/commit/a25a3b8928a465b7ba8de7b06e44425e206a1fcd))


# 3.0.0-alpha.51 (2026-04-16)

### Bug Fixes

* **graphql:** include subId field as required arg in single-item query schema ([cc1a924](https://github.com/ReventlessDev/reventless-core/commit/cc1a9249deb8d89d24db2d3e05dd0adf5698822c))


# 3.0.0-alpha.50 (2026-04-15)

### Bug Fixes

* **schema:** make pluginDefinition.apiTarget JSON-safe for union variant payloads ([556457f](https://github.com/ReventlessDev/reventless-core/commit/556457fd2f09f3ae572fc18aefb3262d80582524))


# 3.0.0-alpha.49 (2026-04-15)

### Bug Fixes

* **platform:** split-API schema routing for Platform-target plugins ([6b4c58d](https://github.com/ReventlessDev/reventless-core/commit/6b4c58dfed15c40db0e70339f0148ff445eb5c6a))


# 3.0.0-alpha.48 (2026-04-15)

### Bug Fixes

* make onPluginDeployedHook async so Pulumi blocks on hook Promise ([b79def0](https://github.com/ReventlessDev/reventless-core/commit/b79def025dae4542f8c5c63b84e1b68999511ff6))


# 3.0.0-alpha.47 (2026-04-13)

### Bug Fixes

* **aws:** route slice builder resolvers to correct API target ([7485159](https://github.com/ReventlessDev/reventless-core/commit/7485159f415d4720dd4e567d2ffef1335db432e6))
### Features

* **api:** generate By{Index} query fields in SDL for GSI resolvers ([46681b3](https://github.com/ReventlessDev/reventless-core/commit/46681b3ecf2877a1cb6b8459547e014cba0c1f41))


# 3.0.0-alpha.46 (2026-04-12)

### Bug Fixes

* **dcb:** enable id param for StateViewSlice singular queries ([3ed7ca9](https://github.com/ReventlessDev/reventless-core/commit/3ed7ca963e3c2d82ae50598f92a4292a6b2b5eb6))
### Features

* **api:** replace ByIdConnection with Relay-compatible Items query ([1bb7a8d](https://github.com/ReventlessDev/reventless-core/commit/1bb7a8d9e10b2db76714c61f9418cc55fd7ec2ae))
* **commands:** end-to-end CommandResult — synchronous business-rule errors reach the GraphQL client ([c241d74](https://github.com/ReventlessDev/reventless-core/commit/c241d7418205799bdc79472ebbd04f40b392f870))
* **commands:** extend CommandAccepted with entityId and eventCount ([747b85d](https://github.com/ReventlessDev/reventless-core/commit/747b85dc50042124f360627c5489321eea0d26e4))
* **platform:** MakeAsync opt-in for aggregates and DCB slices ([6970d88](https://github.com/ReventlessDev/reventless-core/commit/6970d889fa05e738dbda5d8e450a1dcf927b23b7))
* **platform:** rename admin fields to Platform_ prefix, fix dual-API registration ([95f011a](https://github.com/ReventlessDev/reventless-core/commit/95f011a8617b78d5c876f8e14a3ba5e0595d1cee))


# 3.0.0-alpha.45 (2026-04-11)

### Dependency Updates

* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.30`


# 3.0.0-alpha.44 (2026-04-10)

### Features

* **aws:** implement dual-API architecture (Phases 1–3) ([9e11efc](https://github.com/ReventlessDev/reventless-core/commit/9e11efc21bb012552fbe1c1b510664d372f84b96))


# 3.0.0-alpha.43 (2026-04-09)

### Features

* **platform:** add apiEndpoint to platformDeployedInfo, extract Plugin_BuiltHook ([d53cfc5](https://github.com/ReventlessDev/reventless-core/commit/d53cfc5bd33671d2ca539b4eeb45bbaa7b3979e3))


# 3.0.0-alpha.42 (2026-04-09)

### Bug Fixes

* **inbound-translation:** serialize audit row input as JSON string ([e4d5485](https://github.com/ReventlessDev/reventless-core/commit/e4d5485e8af484617036c981fbebca2d40a96f28))
### Features

* **ppx:** implement [@no](https://github.com/no)Api to exclude commands from GraphQL/MCP exposure ([079b686](https://github.com/ReventlessDev/reventless-core/commit/079b68693976a53f8094f1233ebf8b67a86a65c0))


# 3.0.0-alpha.41 (2026-04-07)

### Dependency Updates

* **@reventlessdev/reventless-infra** updated to `^3.0.0-alpha.28`
* **@reventlessdev/reventless-spec** updated to `^3.0.0-alpha.23`


# 3.0.0-alpha.40 (2026-04-07)

### Features

* **ppx+querydb:** annotation-driven key design and sort key queries ([dee6de8](https://github.com/ReventlessDev/reventless-core/commit/dee6de84c2d2de5431d064f18ac7132bc8c23110))


# 3.0.0-alpha.39 (2026-04-07)

### Bug Fixes

* replace S.reverseConvertToJsonOrThrow with JSON.stringifyAny round-trip ([406acee](https://github.com/ReventlessDev/reventless-core/commit/406acee7bf98eb517419db23791b8ecb3668ada7))


# 3.0.0-alpha.38 (2026-04-06)

### Bug Fixes

* add package-specs to all rescript.json to prevent CJS .js output ([780f1e0](https://github.com/ReventlessDev/reventless-core/commit/780f1e035173b73b17b78466ad01fb69c7cca350))
* **api:** treat sury Undefined as nullable in SDL schema type derivation ([fda88aa](https://github.com/ReventlessDev/reventless-core/commit/fda88aaf6c047d3a3dd0bd20cb85f3f34be6aadc))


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

### Bug Fixes

* create AppSync resolvers for DCB QueryDbs and migrate to APPSYNC_JS runtime ([9fcf4f1](https://github.com/ReventlessDev/reventless-core/commit/9fcf4f10bc6c90d26f27ec309597b0fba9327c5a))
* DCB [@partition](https://github.com/partition)Tag runtime errors, GraphQL Node interface, and ESM config ([dc4c4e1](https://github.com/ReventlessDev/reventless-core/commit/dc4c4e10f1ef09aba840e7b359df453b122c6aa4))
* resolve all compiler warnings ([39803fe](https://github.com/ReventlessDev/reventless-core/commit/39803feb5cc3598c8616f16dbe8344712029b9a6))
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

* map empty Object schemas to Unknown in GraphQL SDL generation ([6fc5c19](https://github.com/ReventlessDev/reventless-core/commit/6fc5c192e7a92ee67634ddbccab7e4bc83caf76a))
* feat!: support multi-command returns in InboundTranslationSlice ([eaac621](https://github.com/ReventlessDev/reventless-core/commit/eaac6213829b876db508b6a98db081ee40dc3e95))

### BREAKING CHANGES

* All `translate` implementations must wrap returns in arrays.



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

* add onPluginBuilt callback hook for deploy-time plugin metadata observation ([fbbb336](https://github.com/ReventlessDev/reventless-core/commit/fbbb336143e4a35d20abf8a8fedb05e8b78fac0b))
* add register/clear API for callback hooks ([b5442a0](https://github.com/ReventlessDev/reventless-core/commit/b5442a0e3faec0f60ffcd3c33870862e5beded88))


# 3.0.0-alpha.29 (2026-03-31)

### Bug Fixes

* include summary prefix in legacy log format functions ([9bb4d4d](https://github.com/ReventlessDev/reventless-core/commit/9bb4d4de82fd2fedd470f5324a884c7d509a8807))
* migrate remaining Console.log calls to unified Logger/EffectLogger ([0216b0d](https://github.com/ReventlessDev/reventless-core/commit/0216b0dde5597b2bc539a960ac86a18071777815))


# 3.0.0-alpha.28 (2026-03-30)

### Features

* add event publish hooks and AWS query interceptor support ([5c4ec59](https://github.com/ReventlessDev/reventless-core/commit/5c4ec598f6cc7115255b4b18c9decf8007630f15))


# [3.0.0-alpha.27](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.26...@reventlessdev/reventless-core@3.0.0-alpha.27) (2026-03-30)

### Features

* unified logging with structured output, colored levels, and CloudWatch detail ([7754cf1](https://github.com/ReventlessDev/reventless-core/commit/7754cf11037b17fce01ab65c2c906d9faf7ac4b6))


# [3.0.0-alpha.26](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.25...@reventlessdev/reventless-core@3.0.0-alpha.26) (2026-03-29)

### Features

* add query interceptor hook to QueryDb pipeline ([40c7f7e](https://github.com/ReventlessDev/reventless-core/commit/40c7f7ea9bc004bfb58be8ab52136ddea9481083))


# [3.0.0-alpha.25](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.23...@reventlessdev/reventless-core@3.0.0-alpha.25) (2026-03-28)

* feat!: flatten DcbSpec module type into direct Plugin.make parameters ([1c0bc57](https://github.com/ReventlessDev/reventless-core/commit/1c0bc576fcd88b92510900c16f5f117e864d9d7f))
### Features

* add identity propagation and interceptor hook to CommandGenerator pipeline ([37494a5](https://github.com/ReventlessDev/reventless-core/commit/37494a50fe70f8db7d6d35fd733a4fc75eade5bc))

### BREAKING CHANGES

* Plugin.make no longer accepts ~dcbSpec=module(DcbSpec).
Pass slice arrays directly instead. Empty arrays can be omitted.



# [3.0.0-alpha.24](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.23...@reventlessdev/reventless-core@3.0.0-alpha.24) (2026-03-27)

* feat!: flatten DcbSpec module type into direct Plugin.make parameters ([1c0bc57](https://github.com/ReventlessDev/reventless-core/commit/1c0bc576fcd88b92510900c16f5f117e864d9d7f))

### BREAKING CHANGES

* Plugin.make no longer accepts ~dcbSpec=module(DcbSpec).
Pass slice arrays directly instead. Empty arrays can be omitted.



# [3.0.0-alpha.23](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.20...@reventlessdev/reventless-core@3.0.0-alpha.23) (2026-03-27)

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



# [3.0.0-alpha.22](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.20...@reventlessdev/reventless-core@3.0.0-alpha.22) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [3.0.0-alpha.21](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.20...@reventlessdev/reventless-core@3.0.0-alpha.21) (2026-03-26)

* feat!: add structured Identity type and expand RequestContext with identity and claims ([a2396d4](https://github.com/ReventlessDev/reventless-core/commit/a2396d4dd350bb07924d45b64b99b3dc969ced89))

### BREAKING CHANGES

* RequestContext.t now requires identity and claims fields.
Use RequestContext.test() for test contexts.



# [3.0.0-alpha.20](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.19...@reventlessdev/reventless-core@3.0.0-alpha.20) (2026-03-23)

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
# [3.0.0-alpha.19](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.17...@reventlessdev/reventless-core@3.0.0-alpha.19) (2026-03-22)

### Bug Fixes

* **rescript-effect:** use deep imports to avoid loading effect barrel ([1823358](https://github.com/ReventlessDev/reventless-core/commit/18233588d3564d8b4d158b949e734cbb92720fcd))
* feat(reventless-aws)!: replace esbuild pipeline with compiled ReScript entry points ([6cb3133](https://github.com/ReventlessDev/reventless-core/commit/6cb313323c73a078d0922fa6b977466f61de74ea))

### BREAKING CHANGES

* esbuild removed from dependencies, `makeBundled` and
`makeBundledFromEntryPoint` removed from RuntimeEnvironment_Lambda,
`BundledEnvironment` module type removed from Runtime.
# [3.0.0-alpha.18](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.17...@reventlessdev/reventless-core@3.0.0-alpha.18) (2026-03-21)

### Bug Fixes

* **rescript-effect:** use deep imports to avoid loading effect barrel ([1823358](https://github.com/ReventlessDev/reventless-core/commit/18233588d3564d8b4d158b949e734cbb92720fcd))
# [3.0.0-alpha.17](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.16...@reventlessdev/reventless-core@3.0.0-alpha.17) (2026-03-20)

### Features

* **aws:** export platform component outputs and build admin Plugin aggregate/read model ([fabc069](https://github.com/ReventlessDev/reventless-core/commit/fabc069233dcf07c4eba8934868117bfe92ad59a))
* **aws:** implement bundled DCB CommandTopic, Heartbeat, and EP fix ([4ae72ec](https://github.com/ReventlessDev/reventless-core/commit/4ae72ec20d7ea1941e9b02dc7f06461c5fff06c4))
* **aws:** implement split API and fix bundled handler issues ([a3dfa79](https://github.com/ReventlessDev/reventless-core/commit/a3dfa79612eca4c4f57fabac7768f7bbda511eae))
* **aws:** replace CallbackFunction with bundled Lambda handlers ([6f6200b](https://github.com/ReventlessDev/reventless-core/commit/6f6200b0796e5f414493f50fd2f13dd6c7871ef4))
* **interop:** add component-level resolved output types and export plugin outputs from deployPlugin ([b502cbf](https://github.com/ReventlessDev/reventless-core/commit/b502cbf189f024f8bb3fd19a75bf5d76c7de2236))
# [3.0.0-alpha.16](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.15...@reventlessdev/reventless-core@3.0.0-alpha.16) (2026-03-17)

### Features

* **reventless-aws:** implement per-plugin deployment with runtime schema stitching ([f16714c](https://github.com/ReventlessDev/reventless-core/commit/f16714c5d2b3ad869863ac30dc55ef3e1570bf4f))
# [3.0.0-alpha.15](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.14...@reventlessdev/reventless-core@3.0.0-alpha.15) (2026-03-16)

* feat!: auto-detect plugin version from package.json via V8 stack trace ([e172673](https://github.com/ReventlessDev/reventless-core/commit/e17267390c197fa34052cef8325c579bb781419f))
* feat!: unify DCB and Aggregate command generation paths ([8c9bbad](https://github.com/ReventlessDev/reventless-core/commit/8c9bbad14082e7b696da35f5abb337520b1c8683))
* feat!: replace Core component with Platform_Admin, rename schema prefix Core_ → Admin_ ([940263d](https://github.com/ReventlessDev/reventless-core/commit/940263d8b39e28f4c874af3b0335ae81444928c4))
### Features

* differentiate ReadModel and StateViewSlice GraphQL query schemas ([62f6130](https://github.com/ReventlessDev/reventless-core/commit/62f6130d2ee34d65fe3eab1395d55c77c0309ddb))
* read version from package.json, make cloner opt-in, log platform version ([d8216a1](https://github.com/ReventlessDev/reventless-core/commit/d8216a1d569064ca14eff6e0c3be86923e5b84ad))

### BREAKING CHANGES

* Plugin.make no longer accepts ~version.

* DCB mutation return value changes from "ok" to a UUID.

* GraphQL/MCP field names change from Core_ to Admin_
prefix (e.g. Core_Plugin → Admin_Plugin). makePlatform no longer accepts
~extensionPoints, ~aggregates, ~readModels, ~dcbSpec parameters.
# [3.0.0-alpha.14](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.13...@reventlessdev/reventless-core@3.0.0-alpha.14) (2026-03-14)

### Bug Fixes

* eliminate Obj.magic from Platform DcbSpec boundaries ([135888b](https://github.com/ReventlessDev/reventless-core/commit/135888b226727d7ed8cc1e364e242b12071e107a))
### Features

* add optional DCB spec support to Core module and consolidate builder helpers ([06a5e6f](https://github.com/ReventlessDev/reventless-core/commit/06a5e6f2eeadbabd20fb7197318d760b91c34925))
* implement hybrid API/MCP schema split (core vs plugins) ([4f84866](https://github.com/ReventlessDev/reventless-core/commit/4f848667c0814533b2f3a294350c4310c61d9fc7))
# [3.0.0-alpha.13](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.12...@reventlessdev/reventless-core@3.0.0-alpha.13) (2026-03-12)

### Features

* capitalize and prefix Core_ on GraphQL/MCP queries and mutations ([769420b](https://github.com/ReventlessDev/reventless-core/commit/769420b47ce35aba46d248d1529f7c72c7df9c0e))
* unify schema generation pipeline across GraphQL and MCP protocols ([84e05ae](https://github.com/ReventlessDev/reventless-core/commit/84e05aeca8c13000040d1230502b07350ab5daeb))
# [3.0.0-alpha.12](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.11...@reventlessdev/reventless-core@3.0.0-alpha.12) (2026-03-12)

### Features

* **deps:** upgrade rescript to 12.2 and migrate Belt usages to stdlib ([eaa96ea](https://github.com/ReventlessDev/reventless-core/commit/eaa96ea61ca40d61573fb5fe2002a1f73d43ce3e))
# [3.0.0-alpha.11](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.9...@reventlessdev/reventless-core@3.0.0-alpha.11) (2026-03-08)

### Bug Fixes

* add aggregate instance ID parameter to MCP and GraphQL mutations ([7a83ca4](https://github.com/ReventlessDev/reventless-core/commit/7a83ca4e3140d7e25e2bf0c75ac515bde864198f))
* **graphql:** register DCB mutation resolvers and fix schema timing ([3e7da8d](https://github.com/ReventlessDev/reventless-core/commit/3e7da8df7efb20a0ff3dc7c82e10a807cb516182))
* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
* support payload-less variant serialization in splitMessage/combineMessage ([507badf](https://github.com/ReventlessDev/reventless-core/commit/507badf2f8755015fdc239b16e875529be734295))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add effect-based handlers with Effect service injection at dispatch ([7ab3b3e](https://github.com/ReventlessDev/reventless-core/commit/7ab3b3e8a48890f2248b113328914755f604c07e))
* add MCP event history resources and fix QueryDb/MCP resource bugs ([3197d4f](https://github.com/ReventlessDev/reventless-core/commit/3197d4fb52a7b20bc68cd3088d9d6fac21a41f6f))
* add MCP server layer for AI-native access to Reventless ([4b288bc](https://github.com/ReventlessDev/reventless-core/commit/4b288bce2fc17c28c32c6778028becb0cde4c544))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* auto-generate GraphQL mutations for InboundTranslationSlice ([7011fd2](https://github.com/ReventlessDev/reventless-core/commit/7011fd29f3029f001aa94fa78eb4f6b34d45451e))
* **examples:** add example-dcb package with self-assembling DCB plugins ([889a072](https://github.com/ReventlessDev/reventless-core/commit/889a072492967439f9d4692ba9b58cf1bcb01c9d))
* fix GraphQL SDL generation — correct naming, typed returns, and aggregate mutations ([ac93318](https://github.com/ReventlessDev/reventless-core/commit/ac933182dcd238b5f02ed98d1ddf03bb52b2c109))
* **graphql:** add GRAPHQL_DEBUG mode, schema inspector, and debugging guide ([61fcbee](https://github.com/ReventlessDev/reventless-core/commit/61fcbee6ee68337e95b5934a14279420e8ab8eca))
* harmonize error handling and retry with Effect across all AWS adapters ([a817bde](https://github.com/ReventlessDev/reventless-core/commit/a817bde2fbbda314ebdbc69aee17de717ee059ed))
* make Logger injectable at Platform level and replace Console.log in runtime builders ([5c5dd5b](https://github.com/ReventlessDev/reventless-core/commit/5c5dd5bc07c14c13a9fc5d857d26387e14d06dd6))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
* replace explicit queryMode with automatic schema-driven DCB query construction ([8df4350](https://github.com/ReventlessDev/reventless-core/commit/8df4350c37f1f15678f4796f229647eaeb3e8222))
* replace timestamp-based sequenceNr with integer sequence numbers and optimistic locking ([50b7d3e](https://github.com/ReventlessDev/reventless-core/commit/50b7d3e9901daafc6dff8c9492a789bc700e9099))
* restructure callbacks into pure Effect pipelines ([357865c](https://github.com/ReventlessDev/reventless-core/commit/357865c0fb46043e616fccbeef0b7c39add8217b))
# [3.0.0-alpha.10](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.9...@reventlessdev/reventless-core@3.0.0-alpha.10) (2026-03-08)

### Bug Fixes

* add aggregate instance ID parameter to MCP and GraphQL mutations ([7a83ca4](https://github.com/ReventlessDev/reventless-core/commit/7a83ca4e3140d7e25e2bf0c75ac515bde864198f))
* **graphql:** register DCB mutation resolvers and fix schema timing ([3e7da8d](https://github.com/ReventlessDev/reventless-core/commit/3e7da8df7efb20a0ff3dc7c82e10a807cb516182))
* remove 26 Obj.magic usages, improve type safety across codebase ([ebb8925](https://github.com/ReventlessDev/reventless-core/commit/ebb8925b760a0f070b1aaf3ef2d4bf3fdc7282a3))
* support payload-less variant serialization in splitMessage/combineMessage ([507badf](https://github.com/ReventlessDev/reventless-core/commit/507badf2f8755015fdc239b16e875529be734295))
### Features

* add AutomationSlice component (TODO list pattern) ([4642688](https://github.com/ReventlessDev/reventless-core/commit/46426884727aff74db33b9289feca9878b0e3ed9))
* add effect-based handlers with Effect service injection at dispatch ([7ab3b3e](https://github.com/ReventlessDev/reventless-core/commit/7ab3b3e8a48890f2248b113328914755f604c07e))
* add MCP event history resources and fix QueryDb/MCP resource bugs ([3197d4f](https://github.com/ReventlessDev/reventless-core/commit/3197d4fb52a7b20bc68cd3088d9d6fac21a41f6f))
* add MCP server layer for AI-native access to Reventless ([4b288bc](https://github.com/ReventlessDev/reventless-core/commit/4b288bce2fc17c28c32c6778028becb0cde4c544))
* add TranslationSlice components with docs and webhook backlog plan ([7362a8f](https://github.com/ReventlessDev/reventless-core/commit/7362a8f26bca2eaad9d99488ec597c426635659d))
* auto-generate GraphQL mutations for InboundTranslationSlice ([7011fd2](https://github.com/ReventlessDev/reventless-core/commit/7011fd29f3029f001aa94fa78eb4f6b34d45451e))
* **examples:** add example-dcb package with self-assembling DCB plugins ([889a072](https://github.com/ReventlessDev/reventless-core/commit/889a072492967439f9d4692ba9b58cf1bcb01c9d))
* fix GraphQL SDL generation — correct naming, typed returns, and aggregate mutations ([ac93318](https://github.com/ReventlessDev/reventless-core/commit/ac933182dcd238b5f02ed98d1ddf03bb52b2c109))
* **graphql:** add GRAPHQL_DEBUG mode, schema inspector, and debugging guide ([61fcbee](https://github.com/ReventlessDev/reventless-core/commit/61fcbee6ee68337e95b5934a14279420e8ab8eca))
* harmonize error handling and retry with Effect across all AWS adapters ([a817bde](https://github.com/ReventlessDev/reventless-core/commit/a817bde2fbbda314ebdbc69aee17de717ee059ed))
* make Logger injectable at Platform level and replace Console.log in runtime builders ([5c5dd5b](https://github.com/ReventlessDev/reventless-core/commit/5c5dd5bc07c14c13a9fc5d857d26387e14d06dd6))
* migrate logging to Effect built-in logger and provide RequestContext ([e9ec682](https://github.com/ReventlessDev/reventless-core/commit/e9ec6822ea924fc1561bfd886e4232cb5e2a8250))
* restructure callbacks into pure Effect pipelines ([357865c](https://github.com/ReventlessDev/reventless-core/commit/357865c0fb46043e616fccbeef0b7c39add8217b))
# [3.0.0-alpha.9](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.8...@reventlessdev/reventless-core@3.0.0-alpha.9) (2026-03-03)

### Features

* **api:** implement Api component with GraphQL fragment generation and schema stitching ([c882d3a](https://github.com/ReventlessDev/reventless-core/commit/c882d3aae8722cf6cbe9b4fbf9518d9f434ce06a))
* **platform:** expose Plugin, Core, makeScheduler, makePlatform via Platform.T ([0df4bf3](https://github.com/ReventlessDev/reventless-core/commit/0df4bf333ea4f9c0e51e96df1ad0da4ab471ffe8))
# [3.0.0-alpha.8](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.7...@reventlessdev/reventless-core@3.0.0-alpha.8) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-core

# [3.0.0-alpha.7](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless-core@3.0.0-alpha.6...@reventlessdev/reventless-core@3.0.0-alpha.7) (2026-03-02)

**Note:** Version bump only for package @reventlessdev/reventless-core

# 3.0.0-alpha.6 (2026-03-01)

* feat(reventless-spec)!: swap namespaces — spec→Reventless, core→ReventlessCore ([0fcf24e](https://github.com/ReventlessDev/reventless-core/commit/0fcf24e3fc1dcc88e9ee741dc99eb7bd726f9fd7))
* feat(reventless-core)!: rename package from @reventlessdev/reventless to @reventlessdev/reventless-core ([5e93146](https://github.com/ReventlessDev/reventless-core/commit/5e9314692b5b5d60beee187564ba94bc9fd46c05))
### Features

* **rescript-effect:** Effect library bindings + stream-based framework handlers ([#30](https://github.com/ReventlessDev/reventless-core/issues/30)) ([f2ca5cf](https://github.com/ReventlessDev/reventless-core/commit/f2ca5cf3d56d66a9f4ab56b543d7bf82e48448dd))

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
# [3.0.0-alpha.5](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless@3.0.0-alpha.4...@reventlessdev/reventless@3.0.0-alpha.5) (2026-02-18)

### Bug Fixes

* **dcb:** update js file and update uuid dependency ([b6e68e7](https://github.com/ReventlessDev/reventless-core/commit/b6e68e7c05d1c763ab2ccee3269e05c5362a82b6))
### Features

* add DCB (Dynamic Consistency Boundary) support ([be648da](https://github.com/ReventlessDev/reventless-core/commit/be648da2d8361285822f96f215bd07a39e41b261))
* **dcb:** add DynamoDB adapter with dynamic GSI generation ([820aa82](https://github.com/ReventlessDev/reventless-core/commit/820aa82e116774c77bf3abdb2228232e67cfa4c3))
* **dcb:** integrate DCB into Plugin component ([f44c2bf](https://github.com/ReventlessDev/reventless-core/commit/f44c2bf21d13a22c64e1b49829d04ebe34aece71))
* **dcb:** shared event log and schema-based command routing per plugin ([2464ae4](https://github.com/ReventlessDev/reventless-core/commit/2464ae41f589cc0a224de2f81e186091700d91ee))
* implement StateViewSlice component ([d9a9a99](https://github.com/ReventlessDev/reventless-core/commit/d9a9a996729405d0e282502571b4e8a148e9980c))
# [3.0.0-alpha.4](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless@3.0.0-alpha.3...@reventlessdev/reventless@3.0.0-alpha.4) (2026-02-14)

**Note:** Version bump only for package @reventlessdev/reventless

# [3.0.0-alpha.3](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless@3.0.0-alpha.2...@reventlessdev/reventless@3.0.0-alpha.3) (2026-02-13)

* refactor!: remove AWS dependencies from reventless core package ([bc2c4af](https://github.com/ReventlessDev/reventless-core/commit/bc2c4aff85af4f83b9d131584845260b060db647))

### BREAKING CHANGES

* Builder functions now require explicit resourceNaming and runtimeOps parameters
# [3.0.0-alpha.2](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless@3.0.0-alpha.1...@reventlessdev/reventless@3.0.0-alpha.2) (2026-02-12)
### Bug Fixes

* remove all ReScript compiler warnings across packages ([a943a21](https://github.com/ReventlessDev/reventless-core/commit/a943a2107aac1a2b27a72ffe3aab9bd15e61b6c0))

# [3.0.0-alpha.1](https://github.com/ReventlessDev/reventless-core/compare/@reventlessdev/reventless@3.0.0-alpha.0...@reventlessdev/reventless@3.0.0-alpha.1) (2026-02-12)
### Bug Fixes

* exclude private packages from versioning and automate doc CHANGELOG updates ([7581d78](https://github.com/ReventlessDev/reventless-core/commit/7581d78e9825fa6d837da8a136b361dee821660f))

# 3.0.0-alpha.0 (2026-02-12)
### Bug Fixes

* **logging:** correct index offsets in logger tag capture ([6d78858](https://github.com/ReventlessDev/reventless-core/commit/6d78858bfd87dc771ac386823448d3ada9a41d36))
* **publish:** add publishConfig to packages for GitHub Package Registry ([987a00a](https://github.com/ReventlessDev/reventless-core/commit/987a00af049fed112aa91fd53d8fad719cd80c94))
### Code Refactoring

* rename Behaviour to Behavior (British to American spelling) ([6575f44](https://github.com/ReventlessDev/reventless-core/commit/6575f4415fa0fb27472f3520038f158dd624da03))
### Reverts

* Revert "reventless: try to avoid race condition" ([0689fdd](https://github.com/ReventlessDev/reventless-core/commit/0689fdd2110d2504c7819304be6d8f0d702fb6a4))
* Revert "reventless: EventLog: try to fix deployment function serialization issue - desperate experiment #1" ([817db0e](https://github.com/ReventlessDev/reventless-core/commit/817db0e7e9e176eefe3a7d0fb889f50040602196)), closes [#1](https://github.com/ReventlessDev/reventless-core/issues/1)
* Revert "reventless & reventless-aws: add lambdas to component resources array (#101)" ([ee1e03f](https://github.com/ReventlessDev/reventless-core/commit/ee1e03fed9c95a055f22814f545e0046fc2fa044)), closes [#101](https://github.com/ReventlessDev/reventless-core/issues/101)
* Revert "reventless: remove Adapter.stackRefResourceToResource to avoid Pulumi import" ([0fb32a3](https://github.com/ReventlessDev/reventless-core/commit/0fb32a32fc64fe926a2100b04e3327acc9c29276))
* Revert "wrap Lambda.CallbackFunction param policies into Pulumi.Input" ([b023c23](https://github.com/ReventlessDev/reventless-core/commit/b023c23ef8f252b00796a062826daabd519f7cac))
* Revert "reventless: add func resource to CommandGenerator, CommandTopic, Counter, EventCollector adapters & add it to resources" ([b674889](https://github.com/ReventlessDev/reventless-core/commit/b6748893ff71df2c544e7d10a31e8f5644d49bf9))
* Revert "reventless: add func to outputs of CommandGenerator, CommandTopic, Counter, EventCollector" ([130da78](https://github.com/ReventlessDev/reventless-core/commit/130da78bf83ee5b95becbb682ba3ea3d61f5b2c4))
* Revert "reventless: CommandGenerator: uncomment setOutputs \" ([f22c886](https://github.com/ReventlessDev/reventless-core/commit/f22c886c95cd03d5ce905a804a115d1242732b27))
### BREAKING CHANGES

* All references to Behaviour module must be updated to Behavior
