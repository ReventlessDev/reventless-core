// A sale's id: the partition its announcement is decided in.
include Reventless.Id.Make({
  let key = "saleId"
})
