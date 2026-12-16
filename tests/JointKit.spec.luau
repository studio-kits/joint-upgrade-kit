local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

return function(t, modules, files)
	local expect = t.expect
	local RigPose, JointCheck = modules.RigPose, modules.JointCheck

	t.test("finds exactly the marked lines in the fixture", function()
		local got, want = {}, {}
		for _, finding in JointCheck.scan(files["fixture.luau"]) do
			table.insert(got, finding.line .. " " .. finding.rule)
		end
		for number, line in string.split(files["fixture.luau"], "\n") do
			local rule = line:match("%-%- expect: ([%w%-]+)%s*$")
			if rule then
				table.insert(want, number .. " " .. rule)
			end
		end
		expect.equal(table.concat(got, ", "), table.concat(want, ", "))
	end)

	t.test("every rule has advice", function()
		for _, finding in JointCheck.scan(files["fixture.luau"]) do
			expect.truthy(JointCheck.ADVICE[finding.rule])
		end
	end)

	-- A real avatar, built by Roblox itself
	local function rig()
		local model = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		model.PrimaryPart.Anchored = true
		model.Parent = workspace
		return model
	end
	local function angleOf(cf)
		local _, angle = cf:ToAxisAngle()
		return math.deg(math.abs(angle))
	end

	local model = rig()
	local kind = RigPose.findJoint(model, "Waist").ClassName
	print("testing on " .. kind)

	t.test("finds the R15 joints", function()
		for _, name in { "Neck", "Waist", "Root", "LeftShoulder", "RightElbow", "LeftHip", "RightKnee" } do
			expect.truthy(RigPose.joints(model)[name])
		end
		expect.falsy(RigPose.findJoint(model, "Tail"))
	end)

	t.test("holds the pose without drifting, and really bends the body", function()
		local pose = RigPose.new(model)
		local before = model.UpperTorso.CFrame.LookVector
		expect.equal(pose:set("Waist", CFrame.Angles(math.rad(-30), 0, 0), math.huge), true)
		for _ = 1, 30 do
			RunService.Heartbeat:Wait()
		end
		expect.near(angleOf(RigPose.findJoint(model, "Waist").Transform), 30, 0.5)
		expect.near(math.deg(before:Angle(model.UpperTorso.CFrame.LookVector)), 30, 2)
		pose:destroy()
		expect.near(angleOf(RigPose.findJoint(model, "Waist").Transform), 0, 0.5)
	end)

	t.test("eases in, then eases out and lets go", function()
		local pose = RigPose.new(model)
		pose:set("Neck", CFrame.Angles(0, math.rad(40), 0), 10)
		pose:step(0.05)
		local early = angleOf(RigPose.findJoint(model, "Neck").Transform)
		expect.truthy(early > 5 and early < 39)
		for _ = 1, 40 do
			pose:step(0.05)
		end
		expect.near(angleOf(RigPose.findJoint(model, "Neck").Transform), 40, 0.5)
		pose:clear()
		for _ = 1, 80 do
			pose:step(0.05)
		end
		expect.near(angleOf(RigPose.findJoint(model, "Neck").Transform), 0, 0.5)
		expect.equal(next(pose._entries), nil)
		pose:destroy()
	end)

	t.test("adds to the animated pose instead of replacing it", function()
		local joint = RigPose.findJoint(model, "LeftHip")
		local pose = RigPose.new(model)
		pose:set("LeftHip", CFrame.Angles(math.rad(20), 0, 0), math.huge)
		for _ = 1, 5 do
			joint.Transform = CFrame.Angles(math.rad(10), 0, 0) -- what an animation would do each frame
			pose:step(0.016)
			expect.near(angleOf(joint.Transform), 30, 0.5)
		end
		pose:destroy()
		expect.near(angleOf(joint.Transform), 10, 0.5)
	end)

	t.test("a missing joint returns false", function()
		local pose = RigPose.new(model)
		expect.equal(pose:set("Tail", CFrame.identity), false)
		pose:destroy()
	end)

	t.test("stops by itself when the character is destroyed", function()
		local other = rig()
		local pose = RigPose.new(other)
		pose:set("Neck", CFrame.Angles(0, 1, 0))
		other:Destroy()
		task.wait()
		expect.equal(#pose._connections, 0)
	end)

	t.test("works on an old Motor6D rig", function()
		local old = Instance.new("Model")
		local lower, upper = Instance.new("Part"), Instance.new("Part")
		lower.Name, upper.Name = "LowerTorso", "UpperTorso"
		lower.Anchored = true
		lower.Position = Vector3.new(0, 300, 0)
		local motor = Instance.new("Motor6D")
		motor.Name, motor.Part0, motor.Part1 = "Waist", lower, upper
		motor.Parent = upper
		lower.Parent, upper.Parent, old.Parent = old, old, workspace
		local pose = RigPose.new(old)
		expect.equal(pose:set("Waist", CFrame.Angles(0, math.rad(45), 0), math.huge), true)
		for _ = 1, 10 do
			RunService.Heartbeat:Wait()
		end
		expect.near(angleOf(motor.Transform), 45, 0.5)
		pose:destroy()
		expect.near(angleOf(motor.Transform), 0, 0.5)
		old:Destroy()
	end)

	model:Destroy()
end
