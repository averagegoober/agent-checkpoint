# Contributing

Use a blank local place and synthetic objects. Keep real projects, private script source, account details, credentials and unredacted Output logs out of issues and pull requests.

## Report a bug

Describe the steps, expected outcome, actual outcome and Studio version. Include a minimal example with made-up names. Mention whether it happened during a scan, a script comparison, an agent request or an undo.

## Before opening a pull request

1. Edit the Luau source files and rebuild the plugin with `pwsh -File ./build.ps1`. Include the updated package when the plugin changes.
2. Run the [smoke test](README.md#build-and-test).
3. In a disposable place, checkpoint a folder, a part and a script. Move and rename the part, change tags and attributes, edit the script, and add and remove objects.
4. Check the five change groups and the script line numbers. Cancel an undo and verify that nothing changes. Confirm a single-item undo, then undo the remaining changes. Check Studio Undo after each recording.
5. Change an item between review and confirmation. Verify that the plugin requests a fresh review. Check that incomplete scans or failed writes are visible.
6. Test `save` and `changes` in Edit mode. Verify that pending edits survive a second save request and that the bridge rejects `restore`.

Keep the agent interface read-only with respect to place contents. Never add a restore command to the agent bridge.
