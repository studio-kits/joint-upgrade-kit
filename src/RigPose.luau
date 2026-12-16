--!strict
-- RigPose: bend R15 joints from a script, on top of whatever animation is playing. Works the same on the new
-- AnimationConstraint avatars and on old Motor6D rigs.
--
--   local rig = RigPose.new(character)
--   rig:set("Waist", CFrame.Angles(math.rad(-20), 0, 0))   -- lean
--   rig:clear("Waist")                                     -- ease back
--   rig:destroy()
--
-- Run it on the client. Joint.Transform does not replicate, so each client poses every character it wants to see
-- posed; replicate the reason (an attribute such as "Crouching"), not the joints.

local RunService = game:GetService("RunService")

local RigPose = {}
RigPose.__index = RigPose

export type Joint = Motor6D | AnimationConstraint

type Entry = {
	joint: any,
	current: CFrame,
	target: CFrame,
	speed: number,
	clearing: boolean,
	base: CFrame,
	written: CFrame?,
}

local DEFAULT_SPEED = 12

local function isJoint(inst: Instance): boolean
	return inst:IsA("Motor6D") or inst:IsA("AnimationConstraint")
end

-- Every avatar joint by name: Neck, Waist, Root, LeftShoulder, RightKnee, ...
function RigPose.joints(character: Instance): { [string]: Joint }
	local found: { [string]: Joint } = {}
	for _, inst in character:GetDescendants() do
		if isJoint(inst) and not found[inst.Name] then
			found[inst.Name] = inst :: any
		end
	end
	return found
end

function RigPose.findJoint(character: Instance, name: string): Joint?
	for _, inst in character:GetDescendants() do
		if inst.Name == name and isJoint(inst) then
			return inst :: any
		end
	end
	return nil
end

function RigPose.new(character: Model)
	local self = setmetatable({
		character = character,
		_entries = {} :: { [string]: Entry },
		_connections = {} :: { RBXScriptConnection },
	}, RigPose)
	-- PreSimulation runs after animations are evaluated and before they are shown.
	table.insert(self._connections, RunService.PreSimulation:Connect(function(dt)
		self:step(dt)
	end))
	table.insert(self._connections, character.Destroying:Connect(function()
		self:destroy()
	end))
	return self
end

-- offset turns the joint relative to its animated pose. speed is how quickly it eases there (math.huge = at once).
-- Returns false if the character has no such joint (yet).
function RigPose.set(self: any, name: string, offset: CFrame, speed: number?): boolean
	local entry = self._entries[name]
	if not entry or not entry.joint:IsDescendantOf(self.character) then
		local joint: any = RigPose.findJoint(self.character, name)
		if not joint then
			return false
		end
		entry = {
			joint = joint,
			current = CFrame.identity,
			target = offset,
			speed = DEFAULT_SPEED,
			clearing = false,
			base = joint.Transform,
			written = nil,
		}
		self._entries[name] = entry
	end
	entry.target = offset
	entry.speed = speed or DEFAULT_SPEED
	entry.clearing = false
	return true
end

-- Eases one joint, or every joint if no name is given, back to the plain animation.
function RigPose.clear(self: any, name: string?, speed: number?)
	for key, entry in self._entries do
		if name == nil or key == name then
			entry.target = CFrame.identity
			entry.speed = speed or entry.speed
			entry.clearing = true
		end
	end
end

-- If nothing has changed Transform since we wrote it, the animator did not run this frame (it is throttled, or no
-- animation is playing). Building on our own result would spin the joint a little further every frame.
local function animatedPose(entry: Entry): CFrame
	if entry.written == nil or entry.joint.Transform ~= entry.written then
		entry.base = entry.joint.Transform
	end
	return entry.base
end

-- Called for you every frame. Only call it yourself in tests.
function RigPose.step(self: any, dt: number)
	for name, entry in self._entries do
		local alpha = if entry.speed == math.huge then 1 else 1 - math.exp(-entry.speed * dt)
		entry.current = entry.current:Lerp(entry.target, alpha)
		local base = animatedPose(entry)
		local _, angle = entry.current:ToAxisAngle()
		if entry.clearing and math.abs(angle) < 0.002 and entry.current.Position.Magnitude < 0.002 then
			entry.joint.Transform = base
			self._entries[name] = nil
		else
			entry.joint.Transform = entry.current * base
			entry.written = entry.joint.Transform
		end
	end
end

function RigPose.destroy(self: any)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	for _, entry in self._entries do
		entry.joint.Transform = animatedPose(entry)
	end
	table.clear(self._entries)
end

return RigPose
