-- Not a real script. Each line that must be reported ends with "expect: <rule>"; every other line must be ignored.
local neck = character.Head.Neck
if neck:IsA("Motor6D") then -- expect: motor-check
end
if neck.ClassName == 'Motor6D' then -- expect: motor-check
end
local m = part:FindFirstChildOfClass("Motor6D") -- expect: motor-check
local w = part:FindFirstChildWhichIsA("Motor6D", true) -- expect: motor-check
neck.C0 = original * CFrame.Angles(0, 1, 0) -- expect: c0-write
neck.C1 *= CFrame.Angles(0, 1, 0) -- expect: c0-write
local original = neck.C0 -- expect: c0-read
if neck.C0 == original then -- expect: c0-read
end
joint.Attachment0.CFrame = pose -- expect: attachment-move
head.NeckRigAttachment.Orientation = Vector3.zero -- expect: attachment-move
local socket = Instance.new("BallSocketConstraint") -- expect: ragdoll
-- neck.C0 = CFrame.new()
--[[ neck:IsA("Motor6D")
neck.C0 = CFrame.new() ]]
print("a -- not a comment") neck.C0 = x -- expect: c0-write
local text = [[
some text]]
joint.Transform = pose * joint.Transform
part.CFrame = joint.Attachment0.WorldCFrame
local frame = joint.Attachment0.CFrame
part.Position = Vector3.zero
if joint:IsA("AnimationConstraint") then
end
if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
end
local C0 = 5
beam.Attachment0 = a
self.C0x = 3
