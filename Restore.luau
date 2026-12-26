-- Only called by the panel after the developer confirms a specific review.
local History = game:GetService("ChangeHistoryService")
local Editor = game:GetService("ScriptEditorService")
return function(Snap,old,review,changes,target,step,report)
	local failures,rebuilt = 0,0
	local function fail(reason)
		failures += 1
		report("Undo changes",tostring(reason))
	end
	local function attempt(fn)
		local ok,err = pcall(fn)
		if not ok then fail(err) end
		return ok
	end
	local function wanted(o) return target==nil or target==o end
	local mapping,created,changed,queue = {},{},{},{}
	local function resolve(o) return mapping[o] or o end
	local function write(o,section,k,v)
		attempt(function()
			if section=="attrs" then o:SetAttribute(k,v)
			elseif section=="tags" then
				if v then o:AddTag(k) else o:RemoveTag(k) end
			elseif k=="Source" then
				Editor:UpdateSourceAsync(o,function(current)
					if review.items[o] and review.items[o].props.Source~=current then
						error("Script was edited during undo. Review it again.")
					end
					return v
				end)
			else
				o[k] = resolve(v)
			end
		end)
	end
	for _,it in changes.Changed do changed[it.object]=it.fields end
	for _,g in Snap.groups do
		for _,it in changes[g] do
			local o=it.object
			if wanted(o) and old.items[o] then queue[o]=old.items[o] end
		end
	end
	if target and not old.items[target] and #target:GetChildren()>0 then
		error("This addition has children. Undo its children first or review Undo all.")
	end
	local record = History:TryBeginRecording("AgentCheckpointRestore","Undo checkpoint changes")
	assert(record,"Studio is busy. No edits made. Try again.")
	local ok,err=pcall(function()
		local count=0
		local function tickStep()
			count+=1
			step(count,"Restoring items")
		end
		-- Create missing parents and descendants first so references can be resolved.
		for o,r in queue do
			if not review.items[o] then
				if o:IsDescendantOf(game) then
					queue[o]=nil
					fail(r.name.." is outside the tracked locations. Move it back first.")
				elseif not review.items[r.parent] and not queue[r.parent] then
					queue[o]=nil
					fail("Restore the parent of "..r.name.." first.")
				else
					local made=attempt(function()
						local clone=Instance.new(r.class)
						clone.Name=r.name
						mapping[o]=clone
						created[o]=true
						rebuilt+=1
					end)
					if not made then queue[o]=nil end
				end
			end
			tickStep()
		end
		for o,r in queue do
			local dest=resolve(o)
			if created[o] or review.items[o].parent~=r.parent then
				attempt(function()
					local parent=resolve(r.parent)
					assert(parent==game or review.items[parent] or mapping[r.parent],"Missing parent for "..r.name)
					dest.Parent=parent
				end)
			end
			if dest.Name~=r.name then write(dest,"props","Name",r.name) end
			tickStep()
		end
		for o,r in queue do
			local dest=resolve(o)
			if created[o] then
				for _,section in {"props","attrs","tags"} do
					for k,v in r[section] do write(dest,section,k,v) end
				end
			else
				for _,f in changed[o] or {} do write(dest,f.section,f.key,f.before) end
			end
			tickStep()
		end
		-- Only detach additions whose full remaining subtree was reviewed as added.
		local added={}
		for _,it in changes.Added do added[it.object]=true end
		for _,it in changes.Added do
			local o=it.object
			if wanted(o) and (target or not added[o.Parent]) then
				attempt(function()
					assert(o.Parent==review.items[o].parent,"Hierarchy changed. Please rescan.")
					for _,d in o:GetDescendants() do
						assert(added[d] and not target,"Contains an untracked or existing item. Skipped "..o.Name)
					end
					o.Parent=nil
				end)
			end
			tickStep()
		end
	end)
	local finished,why=pcall(function()
		History:FinishRecording(record,Enum.FinishRecordingOperation.Commit)
	end)
	if not finished then fail("Studio could not finish the undo recording: "..tostring(why)) end
	if not ok then fail(err) end
	-- Keep the checkpoint keyed to the newly created instances for the next scan.
	if rebuilt>0 then
		for source,dest in mapping do
			if dest:IsDescendantOf(game) then
				old.items[dest]=old.items[source]
				old.items[source]=nil
			else
				mapping[source]=nil
				fail("Could not put "..dest.Name.." back in the place.")
			end
		end
		local n=0
		for _,r in old.items do
			r.parent=resolve(r.parent)
			for k,v in r.props do
				if typeof(v)=="Instance" then r.props[k]=resolve(v) end
			end
			n+=1
			step(n,"Checking references")
		end
	end
	return failures,rebuilt,resolve(target)
end
