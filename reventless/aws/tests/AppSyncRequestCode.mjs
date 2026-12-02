// Runs the `request` half of an AppSync JS resolver's code against a context, as
// AppSync would, so a test reads the payload a function is invoked with.
export function runRequest(code, ctx) {
  const body = code
    .replace(/^import .*$/gm, "")
    .replace(/export function/g, "function");
  const util = { error: (message) => { throw new Error(message); } };
  return new Function("util", "ctx", `${body}\nreturn request(ctx);`)(util, ctx);
}
