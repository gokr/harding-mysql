# Harding MySQL

MySQL-compatible database access for Harding.

This library packages both:
- native Nim bindings using `db_connector/db_mysql`
- Harding classes under `lib/mysql/`

It works with MySQL-compatible servers such as MySQL, MariaDB, and TiDB.

## Install In Harding

From a Harding checkout:

```bash
./harding lib install mysql
nimble harding
```

If you cloned this library manually into `external/mysql`, regenerate imports first:

```bash
nimble discover
nimble harding
```

## Local TiDB Quick Start

Install TiUP:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://tiup-mirrors.pingcap.com/install.sh | sh
```

Start a local playground:

```bash
tiup playground
```

This starts a local TiDB instance. The default SQL endpoint is typically:

- host: `127.0.0.1`
- port: `4000`
- user: `root`
- password: empty

## Demo

Load the demo schema:

```bash
mysql --protocol=tcp -h127.0.0.1 -P4000 -uroot < external/mysql/examples/setup.sql
```

Run the Harding smoke test:

```bash
./harding external/mysql/examples/smoke.hrd
```

Expected output is similar to:

```text
Connected to MySQL-compatible server
Grace => "1337"
Ada => "1200"
Linus => "950"
```

## Library Layout

```text
mysql/
├── mysql.nimble
├── README.md
├── examples/
│   ├── setup.sql
│   └── smoke.hrd
├── lib/
│   └── mysql/
│       ├── Bootstrap.hrd
│       ├── Connection.hrd
│       ├── Error.hrd
│       └── Result.hrd
└── src/
    └── mysql/
        ├── connection.nim
        ├── error.nim
        ├── mysql.nim
        └── result.nim
```

## Harding Example

```smalltalk
conn := MysqlConnection open: "127.0.0.1:4000/harding_mysql_demo" user: "root" password: "".

conn isConnected ifTrue: [
    | result row |
    result := conn query: "SELECT name, score FROM players ORDER BY score DESC".
    [row := result next. row notNil] whileTrue: [
        ((row at: 0) , " => " , ((row at: 1) printString)) println.
    ].
    result close.
    conn close.
].
```
