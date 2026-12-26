local Editor = game:GetService("ScriptEditorService")
local Snapshot = {}
Snapshot.groups = {"Added", "Removed", "Renamed", "Moved", "Changed"}

-- Read through explicit class lists. Never interpret a child with a matching name as a property.
local fields = {
	Instance = "Archivable",
	Workspace = "Gravity FallenPartsDestroyHeight GlobalWind",
	StarterPlayer = "CharacterWalkSpeed CharacterJumpPower CharacterJumpHeight CameraMode CameraMaxZoomDistance CameraMinZoomDistance",
	BasePart = "CFrame Size Color Material MaterialVariant Transparency Reflectance Anchored CanCollide CanQuery CanTouch CastShadow CollisionGroup Massless Locked PivotOffset CustomPhysicalProperties",
	Part = "Shape",
	MeshPart = "MeshId TextureID DoubleSided",
	SpecialMesh = "MeshType MeshId TextureId Scale Offset VertexColor",
	Model = "PrimaryPart",
	BaseScript = "Enabled",
	Script = "RunContext",
	ValueBase = "Value",
	GuiObject = "Position Size AnchorPoint Rotation BackgroundColor3 BackgroundTransparency BorderSizePixel BorderColor3 LayoutOrder Visible ZIndex AutomaticSize ClipsDescendants Active",
	ScreenGui = "Enabled DisplayOrder ResetOnSpawn IgnoreGuiInset",
	ScrollingFrame = "CanvasSize AutomaticCanvasSize ScrollBarThickness",
	TextLabel = "Text TextSize TextColor3 TextTransparency TextScaled TextWrapped TextXAlignment TextYAlignment FontFace RichText",
	ImageLabel = "Image ImageColor3 ImageTransparency ScaleType ImageRectOffset ImageRectSize",
	UIStroke = "Color Thickness Transparency Enabled",
	UICorner = "CornerRadius",
	UIPadding = "PaddingTop PaddingBottom PaddingLeft PaddingRight",
	UIListLayout = "Padding FillDirection SortOrder HorizontalAlignment VerticalAlignment",
	Light = "Brightness Color Enabled Shadows",
	PointLight = "Range",
	Decal = "Color3 Texture Transparency Face",
	Sound = "SoundId Volume PlaybackSpeed Looped",
	Attachment = "CFrame",
	Constraint = "Attachment0 Attachment1 Enabled",
	WeldConstraint = "Part0 Part1 Enabled",
	JointInstance = "Part0 Part1 C0 C1",
	ParticleEmitter = "Enabled Rate Lifetime Speed Texture Color Size Transparency",
}
fields.TextButton = fields.TextLabel
fields.TextBox = fields.TextLabel .. " PlaceholderText ClearTextOnFocus"
fields.ImageButton = fields.ImageLabel
local cache = {}
local function keys(obj)
	local class = obj.ClassName
	if not cache[class] then
		local list = {}
		for base, names in fields do
			if obj:IsA(base) then
				for key in names:gmatch("%S+") do table.insert(list, key) end
			end
		end
		cache[class] = list
	end
	return cache[class]
end

local function read(o, k) return o[k] end
function Snapshot.capture(roots, step, onIssue)
	local snap = {items = {}, count = 0, issues = 0}
	local stack = table.clone(roots)
	while #stack > 0 do
		local o = table.remove(stack)
		if o:IsA("Terrain") or o:IsA("Camera") then continue end
		assert(not snap.items[o], "The hierarchy changed during the scan. Try again.")
		local row = {name=o.Name, class=o.ClassName, parent=o.Parent, props={}, attrs=o:GetAttributes(), tags={}, missing={}}
		snap.items[o] = row
		snap.count += 1
		for _, tag in o:GetTags() do row.tags[tag] = true end
		local function missed(key,reason)
			row.missing[key] = true
			snap.issues += 1
			local location = o:GetFullName() .. " · " .. key
			snap.first = snap.first or location
			if onIssue then onIssue("Unreadable field",location.." — "..tostring(reason)) end
		end
		for _, key in keys(o) do
			local ok, value = pcall(read, o, key)
			if ok then row.props[key] = value else missed(key,value) end
		end
		if o:IsA("LuaSourceContainer") then
			local ok, src = pcall(Editor.GetEditorSource, Editor, o)
			if ok then row.props.Source = src else missed("Source",src) end
		end
		for i, child in o:GetChildren() do
			table.insert(stack, child)
			if i % 256 == 0 then step(snap.count) end
		end
		step(snap.count)
	end
	return snap
end

function Snapshot.path(snap, object)
	local parts = {}
	while object and snap.items[object] do
		local r = snap.items[object]
		table.insert(parts, r.name)
		object = r.parent
		if #parts > snap.count then return "Hierarchy changed during scan" end
	end
	local result = {}
	for i = #parts, 1, -1 do table.insert(result, parts[i]) end
	return table.concat(result, " / ")
end

local function compareFields(a,b,section,changes)
	local function compare(k,v,w)
		if section == "props" and (a.missing[k] or b.missing[k]) then return end
		if v ~= w then
			table.insert(changes, {section=section, key=k, before=v, after=w})
		end
	end
	for k,v in a[section] do compare(k,v,b[section][k]) end
	for k,w in b[section] do
		if a[section][k] == nil then compare(k,nil,w) end
	end
end

function Snapshot.compare(old,new,step)
	local result = {count=0}
	for _, group in Snapshot.groups do result[group] = {} end
	local function add(group,obj,changes)
		table.insert(result[group], {object=obj, fields=changes})
	end
	local n = 0
	for obj,b in new.items do
		local a = old.items[obj]
		if not a then
			add("Added",obj)
			result.count += 1
		else
			local changes = {}
			for _, section in {"props","attrs","tags"} do compareFields(a,b,section,changes) end
			if a.name ~= b.name then add("Renamed",obj) end
			if a.parent ~= b.parent then add("Moved",obj) end
			if #changes > 0 then add("Changed",obj,changes) end
			if #changes > 0 or a.name ~= b.name or a.parent ~= b.parent then result.count += 1 end
		end
		n += 1
		step(n)
	end
	for obj in old.items do
		if not new.items[obj] then
			add("Removed",obj)
			result.count += 1
		end
		n += 1
		step(n)
	end
	return result
end
return Snapshot
