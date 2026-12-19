# Current home Codex profile

This report supersedes the older baseline in inventory.md. It records the active Windows host after reading its current config.toml, hooks.json, installed skills, and command versions.

## Installed tools

| Tool | Version |
|---|---|
| Git | 2.56.1.windows.2 |
| GitHub CLI | 2.106.1 |
| Node.js / npm | 26.15.0 / 11.21.3 |
| Python | 3.12.14 |
| PowerShell | 7.6.9 |
| Codex CLI | 0.179.0-alpha.5.1 |
| RTK | 1.3.0 |

## Active Codex settings

The configured model is `gpt-6-luna` with `low` reasoning. Approval policy is `on-request`. The `work` permission profile disables network access and Windows sandbox mode is `elevated`. Memories are enabled. Remote control is set to keep the computer awake while plugged in.

MCP servers enabled are node_repl, Context7, and Context Mode. Enabled plugins include Documents, PDF, Spreadsheets, Codex app tools, browser, unified computer use, visualization, computer use, Ponytail 5.4.0, Context Mode 2.2.22, Unslop 1.0.3, and Plan 0.45.2. Presentations, Template Creator, and Chrome are disabled.

The current custom hooks file contains one PreToolUse group. Ponytail and Context Mode also register plugin lifecycle hooks. Local hook trust records stay on each device.

There are 39 user skill directories and 7 system skill directories under the current profile. The exact names are in current-profile.json.

## Restore boundaries

This repository holds a sanitized manifest. The prior Windows bundle is not in this repository. It was local-only and was not updated by this audit. Current skill trees, binary plugin caches, local MCP dependencies and their runtime paths are not copied from this manifest.

Do not copy the full config.toml or hooks.json to another computer. They contain machine paths and local execution/security state. Use the bootstrap's reviewed, portable allowlist and configure paths and permissions locally. Review the elevated sandbox profile on the destination before reproducing it. Codex-managed plugin builds can differ by app version.

Credentials, session transcripts, database files, local trust/approval state and machine identifiers are intentionally omitted.
