$ErrorActionPreference = 'Stop'
function New-CheckpointItem([string]$Class,[string]$Id,[string]$Name,[string]$Children) {
    $code = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "$Id.luau"))
    $source = [Security.SecurityElement]::Escape($code)
    return "<Item class='$Class' referent='RBX$Id'><Properties><string name='Name'>$Name</string><ProtectedString name='Source'>$source</ProtectedString></Properties>$Children</Item>"
}
$modules = foreach ($name in 'Snapshot','Diff','Restore') {
    New-CheckpointItem 'ModuleScript' $name $name ''
}
$main = New-CheckpointItem 'Script' 'Main' 'Agent Checkpoint' ($modules -join "`n")
$model = "<roblox version='4'><External>null</External><External>nil</External>$main</roblox>"
$parsed = [xml]$model
if ($parsed.roblox.Item.Item.Count -ne 3) { throw 'Invalid plugin hierarchy' }
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'Agent Checkpoint.rbxmx'), $model, [Text.UTF8Encoding]::new($false))
