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

The configured model is `gpt-6-luna` with `high` reasoning. Approval policy is `on-request`. The `work` permission profile disables network access and Windows sandbox mode is `elevated`. Memories are enabled. Remote control is set to keep the computer awake while plugged in.

MCP servers enabled are node_repl, Context7, and Context Mode. Enabled plugins include Documents, PDF, Spreadsheets, Codex app tools, browser, unified computer use, visualization, computer use, Ponytail 5.4.0, Context Mode 2.2.22, Unslop 1.0.3, and Plan 0.45.2. Presentations, Template Creator, and Chrome are disabled.

The current custom hooks file contains one PreToolUse group. Ponytail and Context Mode also register plugin lifecycle hooks. Local hook trust records stay on each device.

There are 46 user skill directories and 7 system skill directories under the current profile. The exact names are in current-profile.json. New additions are recorded in the source manifests and use copies under `~/.agents/skills`.

## Restore boundaries

This repository holds a sanitized manifest. The prior Windows bundle is not in this repository. It was local-only and was not updated by this audit. Current skill trees, binary plugin caches, local MCP dependencies and their runtime paths are not copied from this manifest.

Do not copy the full config.toml or hooks.json to another computer. They contain machine paths and local execution/security state. Use the bootstrap's reviewed, portable allowlist and configure paths and permissions locally. Review the elevated sandbox profile on the destination before reproducing it. Codex-managed plugin builds can differ by app version.

Credentials, session transcripts, database files, local trust/approval state and machine identifiers are intentionally omitted.

## Skills added on 2026-12-19

- **Archify 3.4.0:** installed globally as `archify` and `archify-pr` from the official `https://archify.si` source. The upstream Codex doctor passed on Node.js 26.15.0. Restore uses the pinned official repository commit `1330e73a2bb94e3255491f2e0320873558ba6289`; the installed well-known artifact digests are recorded in `manifests/skill-sources.json`.
- **Matt Pocock Skills 1.3.2:** installed five selected skills from commit `6634aff3416b6cd9cc6ac825ab68349096ff35eb`: `grill-me`, `grill-with-docs`, `grilling`, `domain-modeling`, and `setup-matt-pocock-skills`. The full package was not installed. The setup skill is present but has not been run for any project. The upstream package license is MIT.

The install added user-level skills and updated the local source lock. It did not change `config.toml`, hooks, or project files. Start a new Codex session to refresh skill discovery. The remaining user skills are not source-pinned and are not installed automatically by the restore script.

## Unresolved profile mismatch

The Context Mode plugin is enabled at 2.2.22, while the configured MCP server points to a 2.2.21 cache path that is absent. Plugin availability does not verify that this MCP server starts; check the MCP entry separately.
