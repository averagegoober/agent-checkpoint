-- Place this ModuleScript beside Snapshot and Diff in a temporary Studio test folder.
local Snap = require(script.Parent.Snapshot)
local diff = require(script.Parent.Diff)
local root = Instance.new("Folder")
local sub = Instance.new("Folder",root)
local p = Instance.new("Part",root)
local gone = Instance.new("Part",root)
local s = Instance.new("ModuleScript",root)
s.Source = "local x = 1\nreturn x"
local function step() end
local a=Snap.capture({root},step)
p.Name="New"
p.Parent=sub
p.Anchored=true
p:AddTag("ABC")
p:SetAttribute("test",10)
gone:Destroy()
Instance.new("Folder",root)
s.Source="local x = 2\nreturn x\n-- added"
local b=Snap.capture({root},step)
local res=Snap.compare(a,b,step)
assert(res.count==4)
for _,g in Snap.groups do assert(#res[g]==(g=="Changed" and 2 or 1),g) end
for _,v in res.Changed do
 if v.object==p then assert(#v.fields==3) else assert(v.fields[1].key=="Source") end
end
local lines=diff(a.items[s].props.Source,b.items[s].props.Source,step)
assert(#lines==3 and lines[1].op=="-" and lines[2].op=="+" and lines[3].number==3)
root:Destroy()
return "pass"

