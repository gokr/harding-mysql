## ============================================================================
## MySQL Result Primitives
## Native implementation for MysqlResult class
## ============================================================================

import std/[tables]
import harding/core/types
import harding/interpreter/objects

type
  ResultData* = object
    rows*: seq[seq[string]]
    columns*: seq[string]
    currentRow*: int

proc makeArrayValue(interp: var Interpreter, values: seq[NodeValue]): NodeValue =
  discard interp
  NodeValue(kind: vkArray, arrayVal: values)

proc nodeValueToIndex(value: NodeValue): int =
  case value.kind
  of vkInt:
    value.intVal
  of vkFloat:
    int(value.floatVal)
  else:
    -1

proc mysqlResultNextImpl*(interp: var Interpreter, self: Instance,
                          args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard args
  if not self.isNimProxy or self.nimValue == nil:
    return nilValue()

  let dataPtr = cast[ptr ResultData](self.nimValue)
  if dataPtr.currentRow >= dataPtr.rows.len:
    return nilValue()

  let row = dataPtr.rows[dataPtr.currentRow]
  inc dataPtr.currentRow

  var values: seq[NodeValue] = @[]
  for col in row:
    values.add(col.toValue())
  return makeArrayValue(interp, values)

proc mysqlResultFieldsImpl*(interp: var Interpreter, self: Instance,
                            args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard args
  if not self.isNimProxy or self.nimValue == nil:
    return nilValue()

  let dataPtr = cast[ptr ResultData](self.nimValue)
  var values: seq[NodeValue] = @[]
  for col in dataPtr.columns:
    values.add(col.toValue())
  return makeArrayValue(interp, values)

proc mysqlResultRowCountImpl*(interp: var Interpreter, self: Instance,
                              args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard interp
  discard args
  if not self.isNimProxy or self.nimValue == nil:
    return 0.toValue()

  let dataPtr = cast[ptr ResultData](self.nimValue)
  return dataPtr.rows.len.toValue()

proc mysqlResultColumnCountImpl*(interp: var Interpreter, self: Instance,
                                 args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard interp
  discard args
  if not self.isNimProxy or self.nimValue == nil:
    return 0.toValue()

  let dataPtr = cast[ptr ResultData](self.nimValue)
  if dataPtr.columns.len > 0:
    return dataPtr.columns.len.toValue()
  if dataPtr.rows.len > 0:
    return dataPtr.rows[0].len.toValue()
  return 0.toValue()

proc mysqlResultCloseImpl*(interp: var Interpreter, self: Instance,
                           args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard interp
  discard args
  self.nimValue = nil
  return self.toValue()

proc mysqlResultAtImpl*(interp: var Interpreter, self: Instance,
                        args: seq[NodeValue]): NodeValue {.nimcall.} =
  discard interp
  if not self.isNimProxy or self.nimValue == nil or args.len == 0:
    return nilValue()

  let dataPtr = cast[ptr ResultData](self.nimValue)
  if dataPtr.currentRow == 0 or dataPtr.currentRow > dataPtr.rows.len:
    return nilValue()

  let idx = nodeValueToIndex(args[0])
  let row = dataPtr.rows[dataPtr.currentRow - 1]
  if idx < 0 or idx >= row.len:
    return nilValue()
  return row[idx].toValue()
