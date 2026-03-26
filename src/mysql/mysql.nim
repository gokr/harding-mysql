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

  debug("Found MysqlConnection class, registering primitives")

  # Mark as Nim proxy
  connCls.isNimProxy = true
  connCls.hardingType = "MysqlConnection"

  # Register primitive selectors used by declarative <primitive ...> methods.
  let newMethod = createCoreMethod("primitiveMysqlConnectionNew")
  newMethod.setNativeImpl(mysqlConnectionNewImpl)
  newMethod.hasInterpreterParam = true
  connCls.classMethods["primitiveMysqlConnectionNew"] = newMethod
  connCls.allClassMethods["primitiveMysqlConnectionNew"] = newMethod

  # Also bind the public selectors directly so normal sends can bypass
  # declarative primitive dispatch for external library classes.
  let publicNewMethod = createCoreMethod("new")
  publicNewMethod.setNativeImpl(mysqlConnectionNewImpl)
  publicNewMethod.hasInterpreterParam = true
  connCls.classMethods["new"] = publicNewMethod
  connCls.allClassMethods["new"] = publicNewMethod

  # Register connect: primitive variants - use full primitive names
  let connectMethod = createCoreMethod("primitiveMysqlConnectionConnect:")
  connectMethod.setNativeImpl(mysqlConnectionConnectImpl)
  connectMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionConnect:"] = connectMethod
  connCls.allMethods["primitiveMysqlConnectionConnect:"] = connectMethod

  let publicConnectMethod = createCoreMethod("connect:")
  publicConnectMethod.setNativeImpl(mysqlConnectionConnectImpl)
  publicConnectMethod.hasInterpreterParam = true
  connCls.methods["connect:"] = publicConnectMethod
  connCls.allMethods["connect:"] = publicConnectMethod

  let connectUserMethod = createCoreMethod("primitiveMysqlConnectionConnect:user:")
  connectUserMethod.setNativeImpl(mysqlConnectionConnectImpl)
  connectUserMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionConnect:user:"] = connectUserMethod
  connCls.allMethods["primitiveMysqlConnectionConnect:user:"] = connectUserMethod

  let publicConnectUserMethod = createCoreMethod("connect:user:")
  publicConnectUserMethod.setNativeImpl(mysqlConnectionConnectImpl)
  publicConnectUserMethod.hasInterpreterParam = true
  connCls.methods["connect:user:"] = publicConnectUserMethod
  connCls.allMethods["connect:user:"] = publicConnectUserMethod

  let connectUserPassMethod = createCoreMethod("primitiveMysqlConnectionConnect:user:password:")
  connectUserPassMethod.setNativeImpl(mysqlConnectionConnectImpl)
  connectUserPassMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionConnect:user:password:"] = connectUserPassMethod
  connCls.allMethods["primitiveMysqlConnectionConnect:user:password:"] = connectUserPassMethod

  let publicConnectUserPassMethod = createCoreMethod("connect:user:password:")
  publicConnectUserPassMethod.setNativeImpl(mysqlConnectionConnectImpl)
  publicConnectUserPassMethod.hasInterpreterParam = true
  connCls.methods["connect:user:password:"] = publicConnectUserPassMethod
  connCls.allMethods["connect:user:password:"] = publicConnectUserPassMethod

  # Register query: primitive
  let queryMethod = createCoreMethod("primitiveMysqlConnectionQuery:")
  queryMethod.setNativeImpl(mysqlConnectionQueryImpl)
  queryMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionQuery:"] = queryMethod
  connCls.allMethods["primitiveMysqlConnectionQuery:"] = queryMethod

  let publicQueryMethod = createCoreMethod("query:")
  publicQueryMethod.setNativeImpl(mysqlConnectionQueryImpl)
  publicQueryMethod.hasInterpreterParam = true
  connCls.methods["query:"] = publicQueryMethod
  connCls.allMethods["query:"] = publicQueryMethod

  # Register execute: primitive
  let executeMethod = createCoreMethod("primitiveMysqlConnectionExecute:")
  executeMethod.setNativeImpl(mysqlConnectionExecuteImpl)
  executeMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionExecute:"] = executeMethod
  connCls.allMethods["primitiveMysqlConnectionExecute:"] = executeMethod

  let publicExecuteMethod = createCoreMethod("execute:")
  publicExecuteMethod.setNativeImpl(mysqlConnectionExecuteImpl)
  publicExecuteMethod.hasInterpreterParam = true
  connCls.methods["execute:"] = publicExecuteMethod
  connCls.allMethods["execute:"] = publicExecuteMethod

  # Register close primitive
  let closeMethod = createCoreMethod("primitiveMysqlConnectionClose")
  closeMethod.setNativeImpl(mysqlConnectionCloseImpl)
  closeMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionClose"] = closeMethod
  connCls.allMethods["primitiveMysqlConnectionClose"] = closeMethod

  let publicCloseMethod = createCoreMethod("close")
  publicCloseMethod.setNativeImpl(mysqlConnectionCloseImpl)
  publicCloseMethod.hasInterpreterParam = true
  connCls.methods["close"] = publicCloseMethod
  connCls.allMethods["close"] = publicCloseMethod

  # Register isConnected primitive
  let isConnectedMethod = createCoreMethod("primitiveMysqlConnectionIsConnected")
  isConnectedMethod.setNativeImpl(mysqlConnectionIsConnectedImpl)
  isConnectedMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionIsConnected"] = isConnectedMethod
  connCls.allMethods["primitiveMysqlConnectionIsConnected"] = isConnectedMethod

  let publicIsConnectedMethod = createCoreMethod("isConnected")
  publicIsConnectedMethod.setNativeImpl(mysqlConnectionIsConnectedImpl)
  publicIsConnectedMethod.hasInterpreterParam = true
  connCls.methods["isConnected"] = publicIsConnectedMethod
  connCls.allMethods["isConnected"] = publicIsConnectedMethod

  # Register getLastError primitive
  let lastErrorMethod = createCoreMethod("primitiveMysqlConnectionGetLastError")
  lastErrorMethod.setNativeImpl(mysqlConnectionGetLastErrorImpl)
  lastErrorMethod.hasInterpreterParam = true
  connCls.methods["primitiveMysqlConnectionGetLastError"] = lastErrorMethod
  connCls.allMethods["primitiveMysqlConnectionGetLastError"] = lastErrorMethod

  let publicLastErrorMethod = createCoreMethod("getLastError")
  publicLastErrorMethod.setNativeImpl(mysqlConnectionGetLastErrorImpl)
  publicLastErrorMethod.hasInterpreterParam = true
  connCls.methods["getLastError"] = publicLastErrorMethod
  connCls.allMethods["getLastError"] = publicLastErrorMethod

  debug("Registered MysqlConnection primitives")
  
  # Force rebuild of method tables to include new primitives
  connCls.methodsDirty = true
  connCls.version += 1
  invalidateSubclasses(connCls)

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

  # Register primitive selectors used by declarative <primitive ...> methods.
  let nextMethod = createCoreMethod("primitiveMysqlResultNext")
  nextMethod.setNativeImpl(mysqlResultNextImpl)
  nextMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultNext"] = nextMethod
  resultCls.allMethods["primitiveMysqlResultNext"] = nextMethod

  let publicNextMethod = createCoreMethod("next")
  publicNextMethod.setNativeImpl(mysqlResultNextImpl)
  publicNextMethod.hasInterpreterParam = true
  resultCls.methods["next"] = publicNextMethod
  resultCls.allMethods["next"] = publicNextMethod

  # Register fields primitive
  let fieldsMethod = createCoreMethod("primitiveMysqlResultFields")
  fieldsMethod.setNativeImpl(mysqlResultFieldsImpl)
  fieldsMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultFields"] = fieldsMethod
  resultCls.allMethods["primitiveMysqlResultFields"] = fieldsMethod

  let publicFieldsMethod = createCoreMethod("fields")
  publicFieldsMethod.setNativeImpl(mysqlResultFieldsImpl)
  publicFieldsMethod.hasInterpreterParam = true
  resultCls.methods["fields"] = publicFieldsMethod
  resultCls.allMethods["fields"] = publicFieldsMethod

  # Register rowCount primitive
  let rowCountMethod = createCoreMethod("primitiveMysqlResultRowCount")
  rowCountMethod.setNativeImpl(mysqlResultRowCountImpl)
  rowCountMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultRowCount"] = rowCountMethod
  resultCls.allMethods["primitiveMysqlResultRowCount"] = rowCountMethod

  let publicRowCountMethod = createCoreMethod("rowCount")
  publicRowCountMethod.setNativeImpl(mysqlResultRowCountImpl)
  publicRowCountMethod.hasInterpreterParam = true
  resultCls.methods["rowCount"] = publicRowCountMethod
  resultCls.allMethods["rowCount"] = publicRowCountMethod

  # Register columnCount primitive
  let colCountMethod = createCoreMethod("primitiveMysqlResultColumnCount")
  colCountMethod.setNativeImpl(mysqlResultColumnCountImpl)
  colCountMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultColumnCount"] = colCountMethod
  resultCls.allMethods["primitiveMysqlResultColumnCount"] = colCountMethod

  let publicColCountMethod = createCoreMethod("columnCount")
  publicColCountMethod.setNativeImpl(mysqlResultColumnCountImpl)
  publicColCountMethod.hasInterpreterParam = true
  resultCls.methods["columnCount"] = publicColCountMethod
  resultCls.allMethods["columnCount"] = publicColCountMethod

  # Register close primitive
  let closeMethod = createCoreMethod("primitiveMysqlResultClose")
  closeMethod.setNativeImpl(mysqlResultCloseImpl)
  closeMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultClose"] = closeMethod
  resultCls.allMethods["primitiveMysqlResultClose"] = closeMethod

  let publicCloseMethod = createCoreMethod("close")
  publicCloseMethod.setNativeImpl(mysqlResultCloseImpl)
  publicCloseMethod.hasInterpreterParam = true
  resultCls.methods["close"] = publicCloseMethod
  resultCls.allMethods["close"] = publicCloseMethod

  # Register at: primitive
  let atMethod = createCoreMethod("primitiveMysqlResultAt:")
  atMethod.setNativeImpl(mysqlResultAtImpl)
  atMethod.hasInterpreterParam = true
  resultCls.methods["primitiveMysqlResultAt:"] = atMethod
  resultCls.allMethods["primitiveMysqlResultAt:"] = atMethod

  let publicAtMethod = createCoreMethod("at:")
  publicAtMethod.setNativeImpl(mysqlResultAtImpl)
  publicAtMethod.hasInterpreterParam = true
  resultCls.methods["at:"] = publicAtMethod
  resultCls.allMethods["at:"] = publicAtMethod

  debug("Registered MysqlResult primitives")
  
  # Force rebuild of method tables to include new primitives
  resultCls.methodsDirty = true
  resultCls.version += 1
  invalidateSubclasses(resultCls)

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
