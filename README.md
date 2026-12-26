<p align="center"><img src="Icon-512.png" width="88" height="88" alt="Agent Checkpoint"></p>

# Agent Checkpoint for Roblox Studio

See what changed after an AI agent edited your place. Save a checkpoint, review the differences in Studio, then undo one item or all tracked changes. You can also use it for your own edits without an agent.

**[Open in the Roblox Creator Store](https://create.roblox.com/store/asset/121893919036652)** · [Download the plugin](https://github.com/averagegoober/agent-checkpoint/raw/refs/heads/main/Agent%20Checkpoint.rbxmx) · [Agent instructions](AGENTS.md) · [MIT license](LICENSE)

## Try it in a minute

1. Install the plugin from the Creator Store, or put the downloaded `Agent Checkpoint.rbxmx` in Studio’s local Plugins folder and restart Studio. Use one copy to avoid duplicate panels.
2. In Edit mode, open **Plugins → Agent Checkpoint** and click **Save checkpoint**.
3. Move a part, edit a script, or let an agent make a change. Click **See changes**.
4. Select a row to locate the item in Studio and inspect the old and new values. Script edits show removed and added lines with line numbers.
5. Choose **Undo this item** or **Undo all changes** and review the confirmation. Use Studio’s own Undo to reverse a recorded restore.

**Save your place separately first.** A checkpoint lives in memory for one Studio session. Reloading the plugin, closing Studio or replacing the checkpoint discards it.

## When is it useful?

| Situation | What to look for |
| --- | --- |
| An AI assistant refactors a combat system | Read the changed Luau lines and check whether it also touched unrelated modules. |
| A build tool moves several parts called `Part` | Compare their old and new X, Y, Z coordinates and select the right one in Studio. |
| A UI redesign breaks a menu | Inspect changes to size, anchors, visibility and the parent hierarchy. Undo the affected object while keeping other edits. |
| You run a batch rename | Check the renamed and moved groups before accepting the result. |

The count is per object. One object can appear in several groups. **Undo this item** reverts its tracked edits together, including renames and parent changes. If the place has changed again, the plugin refreshes the review before applying an undo.

## Use with Roblox Studio MCP

Give your agent the [AGENTS.md snippet](AGENTS.md) or copy it into your project’s `CLAUDE.md`. Run each block through Studio MCP’s `execute_luau` in the **Edit** data model of the same open place.

**Before editing**, wait for a reply starting with `OK`.

```luau
local panel = game:GetService("PluginGuiService").AgentCheckpointPanel
return panel.AgentCheckpoint:Invoke("save")
```

**After editing**, request a short review.

```luau
local panel = game:GetService("PluginGuiService").AgentCheckpointPanel
return panel.AgentCheckpoint:Invoke("changes")
```

Example response for a script edit and a new folder

```text
OK · 2 changed items since 14:05:20 (all editors)
Added (1)
- ReplicatedStorage / Events
Changed (1)
- ServerScriptService / RoundManager [props.Source]
```

The bridge returns up to ten entries. It can include object paths, positions and field names. It omits script contents and Studio error logs. A matching checkpoint can be reused. If changes are pending, the agent must stop and let the developer review them.

Only `save` and `changes` are supported. The plugin exposes restore through its confirmation UI. Agents with independent Studio editing permissions can still modify your place directly. Grant access only to agents you trust.

## Coverage and limits

- **Locations** — Workspace, ReplicatedStorage, ServerScriptService, ServerStorage, StarterGui and StarterPlayer.
- **Tracked data** — hierarchy, names, classes, script source, attributes, tags and [selected properties by class](Snapshot.luau). Scans run on demand and yield during large jobs.
- **Attribution** — the comparison includes everyone’s edits. It cannot tell which changes came from a specific person or agent. Pause simultaneous editing while scanning or restoring.
- **Exclusions** — Terrain, cameras, their descendants, other services and properties outside the tracked list. Replacing an object with an identical copy can appear as a removal and an addition.
- **Restore limits** — recreated objects have new identities. Geometry, untracked properties, links from other objects and protected fields may be missing. Undo child additions before their parent or review the full set. Check the remaining changes and error panel after any partial restore.
- **Privacy** — the plugin stores the checkpoint in memory and does not send snapshots to an external service. Its local error panel can show unrelated Studio Output errors. Review paths, code, coordinates and logs before sharing them.

## Build and test

The plugin uses Luau and built-in Studio services. No package manager or API key is needed.

```powershell
pwsh -File ./build.ps1
```

The script packages [Main.luau](Main.luau), [Snapshot.luau](Snapshot.luau), [Diff.luau](Diff.luau) and [Restore.luau](Restore.luau) into `Agent Checkpoint.rbxmx`. The optional Windows script `Icon.ps1` renders the PNGs from [Icon.svg](Icon.svg).

To run the smoke test, create a temporary folder called `CheckpointTests` in ServerStorage in a blank test place. Add three ModuleScripts named `Snapshot`, `Diff` and `Smoke` with their matching Luau files. In the Studio command bar run:

```luau
print(require(game.ServerStorage.CheckpointTests.Smoke))
```

Expect `pass`. See [CONTRIBUTING.md](CONTRIBUTING.md) for the manual restore checks and reporting guidelines.

## License

Released under the [MIT License](LICENSE). You can use, modify and redistribute this project with the license notice.
