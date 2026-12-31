/** @pulumi/aws/dynamodb/tableitem
  see: https://www.pulumi.com/registry/packages/aws/api-docs/dynamodb/tableitem
*/
type t = {
  id: Pulumi.Output.t<string>,
  tableName: Pulumi.Output.t<string>,
}

type args = {
  tableName: Pulumi.Input.t<string>,
  hashKey: Pulumi.Input.t<string>,
  rangeKey?: Pulumi.Input.t<string>,
  /** The item in DynamoDB's attribute-value JSON: `{"key": {"S": "value"}}`. */
  item: Pulumi.Input.t<string>,
}

@module("@pulumi/aws") @scope("dynamodb") @new
external make: (~name: string, ~args: args, ~opts: Pulumi.CustomResourceOptions.t=?) => t =
  "TableItem"
