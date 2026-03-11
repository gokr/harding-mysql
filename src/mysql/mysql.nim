## ============================================================================
## Harding MySQL Library
## Provides MySQL database connectivity for Harding
## ============================================================================

import std/[strutils, tables]
import harding/core/types
import harding/interpreter/objects
import harding/interpreter/vm
import harding/packages/package_api

import ./connection
import ./result
import ./error

const
  BootstrapHrd = staticRead("../../lib/mysql/Bootstrap.hrd")
  ConnectionHrd = staticRead("../../lib/mysql/Connection.hrd")
  ResultHrd = staticRead("../../lib/mysql/Result.hrd")
  ErrorHrd = staticRead("../../lib/mysql/Error.hrd")

## ============================================================================
## Primitive Registration
## ============================================================================

proc registerConnectionPrimitives(interp: var Interpreter) =
  ## Register MySQLConnection primitives

  let connCls = if interp.globals[].hasKey("MysqlConnection"):
                  let val = interp.globals[]["MysqlConnection"]
                  if val.kind == vkClass: val.classVal else: nil
                else:
                  nil

  if connCls == nil:
    warn("MysqlConnection class not found")
    return

  # Mark as Nim proxy
  connCls.isNimProxy = true
  connCls.hardingType = "MysqlConnection"

  # Register new: primitive (class method)
  let newMethod = createCoreMethod("new")
  newMethod.nativeImpl = cast[pointer](mysqlConnectionNewImpl)
  newMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "new", newMethod, isClassMethod = true)

  # Register connect: primitive variants
  let connectMethod = createCoreMethod("connect:")
  connectMethod.nativeImpl = cast[pointer](mysqlConnectionConnectImpl)
  connectMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "connect:", connectMethod)

  let connectUserMethod = createCoreMethod("connect:user:")
  connectUserMethod.nativeImpl = cast[pointer](mysqlConnectionConnectImpl)
  connectUserMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "connect:user:", connectUserMethod)

  let connectUserPassMethod = createCoreMethod("connect:user:password:")
  connectUserPassMethod.nativeImpl = cast[pointer](mysqlConnectionConnectImpl)
  connectUserPassMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "connect:user:password:", connectUserPassMethod)

  # Register query: primitive
  let queryMethod = createCoreMethod("query:")
  queryMethod.nativeImpl = cast[pointer](mysqlConnectionQueryImpl)
  queryMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "query:", queryMethod)

  # Register execute: primitive
  let executeMethod = createCoreMethod("execute:")
  executeMethod.nativeImpl = cast[pointer](mysqlConnectionExecuteImpl)
  executeMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "execute:", executeMethod)

  # Register close primitive
  let closeMethod = createCoreMethod("close")
  closeMethod.nativeImpl = cast[pointer](mysqlConnectionCloseImpl)
  closeMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "close", closeMethod)

  # Register isConnected primitive
  let isConnectedMethod = createCoreMethod("isConnected")
  isConnectedMethod.nativeImpl = cast[pointer](mysqlConnectionIsConnectedImpl)
  isConnectedMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "isConnected", isConnectedMethod)

  # Register getLastError primitive
  let lastErrorMethod = createCoreMethod("getLastError")
  lastErrorMethod.nativeImpl = cast[pointer](mysqlConnectionGetLastErrorImpl)
  lastErrorMethod.hasInterpreterParam = true
  addMethodToClass(connCls, "getLastError", lastErrorMethod)

  debug("Registered MysqlConnection primitives")

proc registerResultPrimitives(interp: var Interpreter) =
  ## Register MySQLResult primitives

  let resultCls = if interp.globals[].hasKey("MysqlResult"):
                    let val = interp.globals[]["MysqlResult"]
                    if val.kind == vkClass: val.classVal else: nil
                  else:
                    nil

  if resultCls == nil:
    warn("MysqlResult class not found")
    return

  # Mark as Nim proxy
  resultCls.isNimProxy = true
  resultCls.hardingType = "MysqlResult"

  # Register next primitive
  let nextMethod = createCoreMethod("next")
  nextMethod.nativeImpl = cast[pointer](mysqlResultNextImpl)
  nextMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "next", nextMethod)

  # Register fields primitive
  let fieldsMethod = createCoreMethod("fields")
  fieldsMethod.nativeImpl = cast[pointer](mysqlResultFieldsImpl)
  fieldsMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "fields", fieldsMethod)

  # Register rowCount primitive
  let rowCountMethod = createCoreMethod("rowCount")
  rowCountMethod.nativeImpl = cast[pointer](mysqlResultRowCountImpl)
  rowCountMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "rowCount", rowCountMethod)

  # Register columnCount primitive
  let colCountMethod = createCoreMethod("columnCount")
  colCountMethod.nativeImpl = cast[pointer](mysqlResultColumnCountImpl)
  colCountMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "columnCount", colCountMethod)

  # Register close primitive
  let closeMethod = createCoreMethod("close")
  closeMethod.nativeImpl = cast[pointer](mysqlResultCloseImpl)
  closeMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "close", closeMethod)

  # Register at: primitive
  let atMethod = createCoreMethod("at:")
  atMethod.nativeImpl = cast[pointer](mysqlResultAtImpl)
  atMethod.hasInterpreterParam = true
  addMethodToClass(resultCls, "at:", atMethod)

  debug("Registered MysqlResult primitives")

proc registerErrorPrimitives(interp: var Interpreter) =
  ## Register MySQLError primitives

  let errorCls = if interp.globals[].hasKey("MysqlError"):
                   let val = interp.globals[]["MysqlError"]
                   if val.kind == vkClass: val.classVal else: nil
                 else:
                   nil

  if errorCls == nil:
    warn("MysqlError class not found")
    return

  errorCls.isNimProxy = true
  errorCls.hardingType = "MysqlError"

  debug("Registered MysqlError primitives")

proc registerMySQLPrimitives(interp: var Interpreter) {.nimcall.} =
  ## Register all MySQL primitives with Harding
  registerConnectionPrimitives(interp)
  registerResultPrimitives(interp)
  registerErrorPrimitives(interp)

## ============================================================================
## Package Installation
## ============================================================================

proc installMysql*(interp: var Interpreter) =
  ## Install the MySQL package into Harding

  let spec = HardingPackageSpec(
    name: "MySQL",
    version: "1.0.0",
    bootstrapPath: "lib/mysql/Bootstrap.hrd",
    sources: @[
      (path: "lib/mysql/Bootstrap.hrd", source: BootstrapHrd),
      (path: "lib/mysql/Connection.hrd", source: ConnectionHrd),
      (path: "lib/mysql/Result.hrd", source: ResultHrd),
      (path: "lib/mysql/Error.hrd", source: ErrorHrd)
    ],
    registerPrimitives: registerMySQLPrimitives
  )

  discard installPackage(interp, spec)
  debug("MySQL package installed")
