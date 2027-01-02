// A queue URL kept in a function's environment without the start it shares with the
// function's own queue, and completed from it at cold start.

open JestGlobals

let own = "https://sqs.eu-west-1.amazonaws.com/123456789012/CatalogPluginEventColl-1a2b3c4"
let sibling = "https://sqs.eu-west-1.amazonaws.com/123456789012/AddProduct-5d6e7f8.fifo"
let roundTrip = url => url->Util_QueueUrl.shorten(~own)->Util_QueueUrl.complete(~own)

describe("Util_QueueUrl", () => {
  testSync("a queue of the same account and region is stored by its name", () => {
    expect(sibling->Util_QueueUrl.shorten(~own))->toBe("AddProduct-5d6e7f8.fifo")
    expect(roundTrip(sibling))->toBe(sibling)
  })

  testSync("a queue of another account or region is stored whole", () =>
    [
      "https://sqs.eu-west-1.amazonaws.com/another-account/AddProduct.fifo",
      "https://sqs.us-east-1.amazonaws.com/123456789012/AddProduct.fifo",
    ]->Array.forEach(
      url => {
        expect(url->Util_QueueUrl.shorten(~own))->toBe(url)
        expect(roundTrip(url))->toBe(url)
      },
    )
  )

  testSync("no queue stays no queue", () => expect(roundTrip(""))->toBe(""))

  testSync("an own queue that is no URL shortens nothing", () =>
    expect(sibling->Util_QueueUrl.shorten(~own="NOT_AVAILABLE"))->toBe(sibling)
  )
})
