open JestGlobals
open CommandTopicCallbackFixtures

let _ = beforeEach(() => reset())

describe("CommandTopic_Callback.handleJsonCommands:", () => {
  describe("valid command JSON", () => {
    testPromise(
      "decoded command passed to commandsHandler",
      async () => {
        let item = makeTopicItem("agg-1", TestSpec.CreateItem({itemId: "item-1"}))
        let _ = await TestHandler.handleJsonCommands(Stream.fromIterable([item]))->Effect.runPromise
        expect(capturedItems.contents->Array.length)->toBe(1)
        let captured = capturedItems.contents->Array.getUnsafe(0)
        expect(captured.reference)->toBe("agg-1")
        expect(captured.command)->toEqual(TestSpec.CreateItem({itemId: "item-1"}))
      },
    )
  })

  describe("results returned from commandsHandler", () => {
    testPromise(
      "handler results propagated as return value",
      async () => {
        commandHandlerResults := [Ok("agg-1"), Error("agg-2")]
        let item = makeTopicItem("agg-1", TestSpec.CreateItem({itemId: "item-1"}))
        let results = await TestHandler.handleJsonCommands(
          Stream.fromIterable([item]),
        )->Effect.runPromise
        expect(results)->toEqual([Ok("agg-1"), Error("agg-2")])
      },
    )
  })

  describe("malformed command JSON", () => {
    testPromise(
      "skipped gracefully — commandsHandler called with empty array",
      async () => {
        let invalidItem: CommandTopic.topicItem<JSON.t> = {
          reference: "ref-1",
          command: JSON.Encode.string("not-a-command-object"),
        }
        let _ = await TestHandler.handleJsonCommands(
          Stream.fromIterable([invalidItem]),
        )->Effect.runPromise
        // Decode fails — commandsHandler called with empty list, returns default [Ok("ref-1")]
        expect(capturedItems.contents->Array.length)->toBe(0)
      },
    )
  })

  describe("multiple commands in batch", () => {
    testPromise(
      "all decodable commands reach commandsHandler",
      async () => {
        let items = [
          makeTopicItem("agg-1", TestSpec.CreateItem({itemId: "item-1"})),
          makeTopicItem("agg-2", TestSpec.DeleteItem({itemId: "item-2"})),
          makeTopicItem("agg-3", TestSpec.CreateItem({itemId: "item-3"})),
        ]
        let _ = await TestHandler.handleJsonCommands(Stream.fromIterable(items))->Effect.runPromise
        expect(capturedItems.contents->Array.length)->toBe(3)
      },
    )
  })

  describe("mixed valid and invalid commands", () => {
    testPromise(
      "only valid commands reach commandsHandler",
      async () => {
        let validItem = makeTopicItem("agg-1", TestSpec.CreateItem({itemId: "item-1"}))
        let invalidItem: CommandTopic.topicItem<JSON.t> = {
          reference: "ref-bad",
          command: JSON.Encode.null,
        }
        let _ = await TestHandler.handleJsonCommands(
          Stream.fromIterable([validItem, invalidItem]),
        )->Effect.runPromise
        expect(capturedItems.contents->Array.length)->toBe(1)
        expect((capturedItems.contents->Array.getUnsafe(0)).reference)->toBe("agg-1")
      },
    )
  })

  // A command of an older shape: nothing is invented for it, nothing unknown is dropped.
  describe("a command that does not fit", () => {
    let older = (fields): CommandTopic.topicItem<JSON.t> => {
      reference: "ref-old",
      command: JSON.Object(
        dict{
          "id": JSON.String("agg-1"),
          "meta": testMeta->Reventless.Util_Sury.toJson(Message.metaSchema),
          "command": JSON.Object(fields),
        },
      ),
    }
    let refusals = async item => {
      let heard = []
      let stop = CommandTopic_Helpers.registerCommandOutcome(r => heard->Array.push(r))
      let results = await TestHandler.handleJsonCommands(
        Stream.fromIterable([item]),
      )->Effect.runPromise
      stop()
      (results, heard)
    }
    let refusedAsVersion = (heard: array<CommandTopic_Helpers.commandOutcomeReport>) =>
      heard->Array.map(
        r =>
          switch r.outcome {
          | OutcomeRejected({errorCode, cause: VersionMismatch}) => errorCode
          | _ => "other"
          },
      )

    testPromise(
      "a required field missing is refused, naming the command",
      async () => {
        commandHandlerResults := []
        let (results, heard) = await refusals(older(dict{"TAG": JSON.String("CreateItem")}))
        expect(capturedItems.contents)->toEqual([])
        expect(results)->toEqual([Error("ref-old")])
        expect(heard->refusedAsVersion)->toEqual(["UnfitCommand"])
      },
    )

    testPromise(
      "a field this code does not know is refused",
      async () => {
        commandHandlerResults := []
        let (results, heard) = await refusals(
          older(
            dict{
              "TAG": JSON.String("CreateItem"),
              "itemId": JSON.String("item-1"),
              "label": JSON.String("Lamp"),
            },
          ),
        )
        expect(capturedItems.contents)->toEqual([])
        expect(results)->toEqual([Error("ref-old")])
        let detail = switch heard->Array.get(0)->Option.map(r => r.outcome) {
        | Some(OutcomeRejected({errorDetail})) => errorDetail
        | _ => ""
        }
        expect(detail->String.includes("label"))->toBe(true)
        expect(detail->String.includes("Lamp"))->toBe(false)
      },
    )
  })
})
