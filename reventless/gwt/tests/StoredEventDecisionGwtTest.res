// A scenario gives a stored event of an old version as raw JSON, and the slice reads it
// through the plugin's versions, as it does at run time.

@@reventless.gwt

module RenameCategorySlice = {
  let name = "RenameCategory"

  @schema
  type consumedEvent = CategoryAdded({categoryId: string, title: string})

  @schema
  type command =
    RenameCategory({categoryId: @s.matches(Reventless.DcbTag.string) string, title: string})

  @schema
  type error = SameTitle

  @schema
  type event =
    CategoryRenamed({categoryId: @s.matches(Reventless.DcbTag.string) string, title: string})
}

module RenameCategorySliceDecision = {
  module Spec = RenameCategorySlice
  open RenameCategorySlice

  type state = option<string>
  let initialState: state = None

  let evolve = (_: state, event: consumedEvent): state =>
    switch event {
    | CategoryAdded({title}) => Some(title)
    }

  let decide = (state: state, command: command): result<array<event>, error> =>
    switch command {
    | RenameCategory({title}) if state == Some(title) => Error(SameTitle)
    | RenameCategory({categoryId, title}) => Ok([CategoryRenamed({categoryId, title})])
    }
}

// `CategoryAdded` once said `name`.
module CategoryAddedV1 = {
  @schema
  type event = CategoryAdded({categoryId: string, name: string})
  let version = 1
  module Next = {
    type event = RenameCategorySlice.consumedEvent
    let eventSchema = RenameCategorySlice.consumedEventSchema
  }
  let upcast = (CategoryAdded({categoryId, name})): Next.event => CategoryAdded({
    categoryId,
    title: name,
  })
}

// Under an aggregate's name too: a scenario of a part that reads an aggregate's events.
module ArchivedV1 = {
  @schema
  type event = Archived
  let version = 1
  module Next = {
    @schema
    type event = Archived({reason: string})
  }
  let upcast = (Archived): Next.event => Archived({reason: "unknown"})
}

let () = Reventless.EventVersions.register(
  ~aggregates=["Category"],
  [
    Reventless.EventVersions.make(
      ~source=Slices,
      ~eventType="CategoryAdded",
      [module(CategoryAddedV1: Reventless.EventVersions.Version)],
    ),
    Reventless.EventVersions.make(
      ~source=Aggregate("Category"),
      ~eventType="Archived",
      [module(ArchivedV1: Reventless.EventVersions.Version)],
    ),
  ],
)

describe("a stored event of an old version", () => {
  test("is read through the plugin's versions by a slice's decision", () =>
    givenEvents([
      storedEvent(~version=1, `{"TAG":"CategoryAdded","categoryId":"c1","name":"Lamps"}`),
    ])
    ->whenCmd(RenameCategory({categoryId: "c1", title: "Lamps"}))
    ->thenError(SameTitle)
  )

  test("is read at its current version as it is", () =>
    givenEvents([
      storedEvent(~version=2, `{"TAG":"CategoryAdded","categoryId":"c1","title":"Lamps"}`),
    ])
    ->whenCmd(RenameCategory({categoryId: "c1", title: "Lights"}))
    ->thenEvent(CategoryRenamed({categoryId: "c1", title: "Lights"}))
  )

  test("is read through an aggregate's versions under the aggregate's name", () =>
    switch Stored_GWT.event(
      ArchivedV1.Next.eventSchema,
      ~source=Aggregate("Category"),
      ~version=1,
      `"Archived"`,
    ) {
    | Archived({reason: "unknown"}) => Outcome.pass
    | _ => Outcome.fail(Throw({error: "not upcast", stack: ""}))
    }
  )
})
