## ============================================================================
## MySQL Connection Primitives
## Native implementation for MysqlConnection class
## ============================================================================

import std/[strutils, tables]
import db_connector/db_mysql
import harding/core/types
import harding/interpreter/objects
import ./result

type
  MySQLConnectionData = object
    conn: DbConn
    host: string
    port: int
    database: string
    user: string
    password: string
    connected: bool
    lastError: string

proc mysqlConnectionNewImpl*(interp: var Interpreter, self: Instance,
                              args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Create a new MySQL connection instance
  ## MysqlConnection class>>new

  # Create a new instance
  let objectCls = interp.globals[]["Object"]
  if objectCls.kind != vkClass:
    return nilValue()

  let connClsVal = interp.globals[]["MysqlConnection"]
  if connClsVal.kind != vkClass:
    return nilValue()

  let connCls = connClsVal.classVal
  let instance = newInstance(connCls)

  # Initialize connection data (but don't connect yet)
  var connData = MySQLConnectionData(
    host: "localhost",
    port: 3306,
    database: "",
    user: "",
    password: "",
    connected: false,
    lastError: ""
  )

  # Store in nimValue as raw pointer
  var dataPtr = create(MySQLConnectionData)
  dataPtr[] = connData
  instance.nimValue = cast[pointer](dataPtr)
  instance.isNimProxy = true

  return instance.toValue()

proc parseConnectionString(connStr: string): tuple[host: string, port: int, database: string] =
  ## Parse connection string like "localhost:3306/mydb" or "localhost/mydb"
  result.host = "localhost"
  result.port = 3306
  result.database = ""

  var remaining = connStr

  # Check for host:port format
  if ":" in remaining:
    let parts = remaining.split(":", 1)
    result.host = parts[0]
    remaining = parts[1]

    # Extract port
    if "/" in remaining:
      let portDbParts = remaining.split("/", 1)
      try:
        result.port = parseInt(portDbParts[0])
      except:
        result.port = 3306
      result.database = portDbParts[1]
    else:
      try:
        result.port = parseInt(remaining)
      except:
        result.port = 3306
  elif "/" in remaining:
    # Just host/database
    let parts = remaining.split("/", 1)
    result.host = parts[0]
    result.database = parts[1]
  else:
    # Just host
    result.host = remaining

proc mysqlConnectionConnectImpl*(interp: var Interpreter, self: Instance,
                                  args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Connect to MySQL database
  ## connection connect: "host:port/database" user: "user" password: "pass"

  if not self.isNimProxy or self.nimValue == nil:
    return falseValue

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  # Parse connection string from first arg
  if args.len < 1:
    dataPtr.lastError = "Connection string required"
    return falseValue

  let connStr = args[0].toString()
  let (host, port, database) = parseConnectionString(connStr)
  dataPtr.host = host
  dataPtr.port = port
  dataPtr.database = database

  # Get user and password from additional args if provided
  if args.len >= 2:
    dataPtr.user = args[1].toString()
  if args.len >= 3:
    dataPtr.password = args[2].toString()

  try:
    let hostPort = if dataPtr.port > 0: dataPtr.host & ":" & $dataPtr.port else: dataPtr.host
    dataPtr.conn = open(hostPort, dataPtr.user, dataPtr.password, dataPtr.database)
    dataPtr.connected = true
    dataPtr.lastError = ""

    return trueValue
  except DbError as e:
    dataPtr.connected = false
    dataPtr.lastError = e.msg
    return falseValue
  except:
    dataPtr.connected = false
    dataPtr.lastError = "Unknown connection error"
    return falseValue

proc mysqlConnectionQueryImpl*(interp: var Interpreter, self: Instance,
                                args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Execute a SELECT query and return result
  ## connection query: "SELECT * FROM table"

  if not self.isNimProxy or self.nimValue == nil:
    return nilValue()

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  if not dataPtr.connected:
    return nilValue()

  if args.len < 1:
    return nilValue()

  let query = args[0].toString()

  try:
    # Execute query and get results
    let rows = dataPtr.conn.getAllRows(sql(query))

    var columns: seq[string] = @[]

    # Create MySQLResult instance
    let resultClsVal = interp.globals[]["MysqlResult"]
    if resultClsVal.kind != vkClass:
      return nilValue()

    let resultCls = resultClsVal.classVal
    let resultInstance = newInstance(resultCls)

    var resultData = ResultData(
      rows: rows,
      columns: columns,
      currentRow: 0
    )

    var resultDataPtr = create(ResultData)
    resultDataPtr[] = resultData
    resultInstance.nimValue = cast[pointer](resultDataPtr)
    resultInstance.isNimProxy = true

    return resultInstance.toValue()

  except DbError as e:
    dataPtr.lastError = e.msg
    return nilValue()
  except:
    dataPtr.lastError = "Query execution error"
    return nilValue()

proc mysqlConnectionExecuteImpl*(interp: var Interpreter, self: Instance,
                                  args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Execute a non-SELECT query (INSERT, UPDATE, DELETE, etc.)
  ## connection execute: "INSERT INTO table VALUES (...)"

  if not self.isNimProxy or self.nimValue == nil:
    return falseValue

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  if not dataPtr.connected:
    return falseValue

  if args.len < 1:
    return falseValue

  let query = args[0].toString()

  try:
    dataPtr.conn.exec(sql(query))
    return trueValue
  except DbError as e:
    dataPtr.lastError = e.msg
    return falseValue
  except:
    dataPtr.lastError = "Query execution error"
    return falseValue

proc mysqlConnectionCloseImpl*(interp: var Interpreter, self: Instance,
                                args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Close the MySQL connection
  ## connection close

  if not self.isNimProxy or self.nimValue == nil:
    return falseValue

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  if dataPtr.connected:
    try:
      close(dataPtr.conn)
      dataPtr.connected = false
      return trueValue
    except:
      return falseValue

  return trueValue

proc mysqlConnectionIsConnectedImpl*(interp: var Interpreter, self: Instance,
                                      args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Check if connection is active
  ## connection isConnected

  if not self.isNimProxy or self.nimValue == nil:
    return falseValue

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  if dataPtr.connected:
    return trueValue
  else:
    return falseValue

proc mysqlConnectionGetLastErrorImpl*(interp: var Interpreter, self: Instance,
                                       args: seq[NodeValue]): NodeValue {.nimcall.} =
  ## Get the last error message
  ## connection getLastError

  if not self.isNimProxy or self.nimValue == nil:
    return nilValue()

  let dataPtr = cast[ptr MySQLConnectionData](self.nimValue)

  if dataPtr.lastError.len > 0:
    return dataPtr.lastError.toValue()
  else:
    return nilValue()
