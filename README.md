![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/dbx-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/dbx-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/dbx-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/dbx-debian)

<h1>
   <p align="center">
     <a href="https://dbxio.com"><img src="https://github.com/dariogriffo/dbx-debian/blob/main/dbx-logo.png" alt="DBX Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/dbx-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>DBX for Debian
   </p>
</h1>
<p align="center">
 A lightweight database client for 100+ databases.
</p>

# DBX for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [DBX](https://github.com/t8y2/dbx)
hosted at [deb.griffo.io](https://deb.griffo.io)

DBX is an open source desktop database client (Tauri) for MySQL, PostgreSQL,
SQLite, Redis, MongoDB, DuckDB, SQL Server, Oracle, Elasticsearch, Kafka and
many more: SQL editor with completion, data grid editing, schema diff, data
compare, import/export and ER diagrams. Its AI assistant works with the
provider and API key you configure; nothing is sent to an AI service until
you set one up.

**The package is `dbx` and the command is `dbx`.** The package keeps the name
upstream's own .deb uses, so if you installed upstream's .deb before,
installing from deb.griffo.io replaces it (from the next upstream release on,
see Updates). Launch it from the application menu, or run `dbx`. This is the
desktop app only: DBX's terminal CLI (`@dbx-app/cli`, also a command called
`dbx`) and its MCP server (`@dbx-app/mcp-server`) are separate downloads from
upstream and are not part of this package.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions
- arm64 (aarch64) - All distributions

Upstream only publishes Linux .debs for these two architectures (glibc 2.34
on both), so there are no i386, armhf or riscv64 packages. The Kylin OS
variant (`dbx-kylin`) and upstream's beta builds are not packaged.

One package per architecture is built and shared by every suite
(`dbx_<version>-<build>~griffo_<arch>.deb`). It repackages upstream's own
.deb: the `dbx` binary, the desktop entry and the icons. The dependencies are
declared so they resolve on every supported suite (WebKitGTK 4.1, libsoup 3,
GTK 3, the tray library and the t64 library renames). The only change to
upstream's files is adding `Database` to the launcher's menu categories.

**Every download is verified first.** Upstream signs its updater artifacts
with its Tauri updater key (minisign, key id `914F2317BBB6C7DF`, from
upstream's `src-tauri/tauri.conf.json`); the signatures are in each release's
`latest.json`. Both the binary build and the source package check upstream's
`.deb` against that pinned key and refuse to package anything that doesn't
verify.

### Updates

Updates come through apt (`sudo apt update && sudo apt upgrade`). DBX also
has a built-in updater: it checks upstream's `latest.json` at startup and
every hour, downloads the newer upstream .deb in the background (unless
automatic updates are off in its settings), and installs it with `pkexec
dpkg -i` only when you click to install. Upstream's packages are versioned
like `0.6.86-beta.20261230.1`, which dpkg sorts above this repository's
`0.6.86-1~griffo`, so after an in-app update apt keeps upstream's package
until the next release reaches the mirror. To leave updates to apt, turn off
automatic updates in DBX's settings, or hide the update button from the
toolbar, which also stops the background checks. The updater can't be removed
without rebuilding DBX from source, since its update URL is compiled in.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the DBX source code, see
[DBX](https://github.com/t8y2/dbx).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-dbx-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-dbx-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/dbx-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y dbx
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/dbx-debian/releases) page.
2. Install it with apt, so the dependencies are pulled in.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

The build needs `minisign` and `jq` (to verify upstream's signature) and Docker.

### Build for single architecture
```sh
./build.sh <dbx_version> <build_version> <architecture>
# Example: ./build.sh 0.6.85 1 arm64
```

### Build for all architectures
```sh
./build.sh <dbx_version> <build_version> all
# Example: ./build.sh 0.6.85 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to DBX. This repo is only for _unofficial_ Debian packaging.
