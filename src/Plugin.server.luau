-- Joint Check: Studio plugin with one button. It reads scripts and reports; it never changes them.
if not game:GetService("RunService"):IsEdit() then
	return
end

local JointCheck = require(script.JointCheck)

-- CoreGui and similar services can't be read, so only look where a game keeps its scripts.
local PLACES = {
	"Workspace", "ReplicatedFirst", "ReplicatedStorage", "ServerScriptService", "ServerStorage",
	"StarterGui", "StarterPack", "StarterPlayer",
}

local toolbar = plugin:CreateToolbar("Joint Upgrade Kit")
local button = toolbar:CreateButton(
	"Check scripts",
	"Find scripts the avatar joint upgrade may break",
	"rbxasset://textures/StudioSharedUI/search.png"
)
button.ClickableWhenViewportHidden = true

button.Click:Connect(function()
	button:SetActive(false)
	local scanned, affected, total, seenRules = 0, 0, 0, {}
	for _, name in PLACES do
		for _, inst in game:GetService(name):GetDescendants() do
			if inst:IsA("LuaSourceContainer") then
				scanned += 1
				local findings = JointCheck.scan((inst :: any).Source)
				if #findings > 0 then
					affected += 1
					total += #findings
					print("[Joint Check] " .. inst:GetFullName())
					for _, finding in findings do
						seenRules[finding.rule] = true
						print(string.format("    line %d  %s  %s", finding.line, finding.rule, finding.text:sub(1, 120)))
					end
				end
				if scanned % 100 == 0 then
					task.wait()
				end
			end
		end
	end
	for rule in seenRules do
		print("[Joint Check] " .. rule .. ": " .. JointCheck.ADVICE[rule])
	end
	print(string.format("[Joint Check] %d line(s) to look at in %d of %d scripts", total, affected, scanned))
end)
