// A function's queue URLs all start alike (`https://sqs.<region>.amazonaws.com/<account>/`),
// and AWS limits its whole environment to 4 KB. A URL that starts like the function's own
// queue's is stored as the queue name alone, and completed from that URL at cold start.
// Imported by entry points: no Pulumi here.

let start = (url: string): string =>
  url->String.slice(~start=0, ~end=url->String.lastIndexOf("/") + 1)

/** What the environment stores for `url`: the name, or the URL itself where it is in
    another account or region. */
let shorten = (url: string, ~own: string): string => {
  let shared = own->start
  shared->String.includes("://") && url->String.startsWith(shared)
    ? url->String.slice(~start=shared->String.length, ~end=url->String.length)
    : url
}

/** The URL `shorten` was given. An empty value stays empty: no queue. */
let complete = (stored: string, ~own: string): string =>
  stored == "" || stored->String.includes("://") ? stored : own->start ++ stored
