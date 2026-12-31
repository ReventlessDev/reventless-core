// `buildSliceHandler` over the DcbUnfitCommandSlice fixture and the event log a
// test hands it.
import {
  buildSliceHandler,
  deriveScope,
} from "@reventlessdev/reventless-aws/src/adapter/Runtime/DcbCommandTopicEntryPoint_Ops.res.mjs";
import * as slice from "./DcbUnfitCommandSlice.res.mjs";

export function sliceHandler(dcbEventLog) {
  return buildSliceHandler(slice, slice.Decision, deriveScope([slice]), dcbEventLog);
}
