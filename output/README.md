<div align="center">

# DBX

> Fork of [dariogriffo/dbx-debian](https://github.com/dariogriffo/dbx-debian) (MIT); the original packaging is by Dario Griffo. Served at [deb.gaofn.xyz](https://deb.gaofn.xyz) for Debian 12 (bookworm) and 13 (trixie).

**A lightweight database client for 100+ databases.**

![GitHub Release](https://img.shields.io/github/v/release/t8y2/dbx?display_name=tag&color=%23a6a)
![GitHub License](https://img.shields.io/github/license/t8y2/dbx)

</div>

## About

DBX is an open source desktop database client for MySQL, PostgreSQL, SQLite,
Redis, MongoDB, DuckDB, SQL Server, Oracle, Elasticsearch, Kafka and many
more: SQL editor with completion, data grid editing, schema diff, data
compare, import/export and ER diagrams. Its AI assistant works with the
provider and API key you configure.

**The command is `dbx`.** Launch it from your desktop's application menu or
run `dbx` from a terminal. This is the desktop app: DBX's terminal CLI and
its MCP server are separate downloads from upstream and are not included.

Updates come through apt. The in-app updater installs upstream's own package
of the same name; apt returns to the deb.gaofn.xyz build with a later release.

**[Read the documentation](https://dbxio.com)**
