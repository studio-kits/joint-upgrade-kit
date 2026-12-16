--!strict
-- JointCheck: finds script lines that are likely to break when R15 avatars switch from Motor6D to
-- AnimationConstraint joints. Keep the rules in step with cli/joint_check.py (both are tested on tests/fixture.luau).

local JointCheck = {}

export type Finding = { line: number, rule: string, text: string }

JointCheck.ADVICE = {
	["motor-check"] = 'New avatar joints are not Motor6Ds. Also accept AnimationConstraint, for example joint:IsA("AnimationConstraint").',
	["c0-write"] = "Writing C0 or C1 errors on an AnimationConstraint. Set joint.Transform instead (see RigPose). Fine if this is a Weld or your own Motor6D.",
	["c0-read"] = "AnimationConstraint has no C0 or C1. Use joint.Attachment0.CFrame or joint.Attachment1.CFrame. Fine if this is a Weld or your own Motor6D.",
	["attachment-move"] = "Moving a rig attachment makes Roblox rebuild the rig. Set joint.Transform instead (see RigPose).",
	["ragdoll"] = "Avatars already have BallSocketConstraints. A ragdoll that swaps Motor6Ds for them needs rewriting.",
} :: { [string]: string }

-- Blanks out comments but keeps strings and line numbers.
local function withoutComments(source: string): string
	local out, i = {}, 1
	while i <= #source do
		local comment = source:match("^%-%-%[(=*)%[", i)
		local long = if comment then nil else source:match("^%[(=*)%[", i)
		local char = source:sub(i, i)
		if comment or long then
			local _, finish = source:find("]" .. (comment or long) .. "]", i, true)
			local block = source:sub(i, finish or #source)
			table.insert(out, if comment then (block:gsub("[^\n]", " ")) else block)
			i += #block
		elseif source:sub(i, i + 1) == "--" then
			i = source:find("\n", i, true) or #source + 1
		elseif char == '"' or char == "'" or char == "`" then
			local j = i + 1
			while j <= #source and source:sub(j, j) ~= char and source:sub(j, j) ~= "\n" do
				j += if source:sub(j, j) == "\\" then 2 else 1
			end
			table.insert(out, source:sub(i, j))
			i = j + 1
		else
			table.insert(out, char)
			i += 1
		end
	end
	return table.concat(out)
end

local function assigns(line: string, property: string): boolean
	for rest in line:gmatch(property .. "%s*([^%w_].*)") do
		if rest:match("^=[^=]") or rest:match("^=$") or rest:match("^[%*%+%-/]=") then
			return true
		end
	end
	return false
end

local function ruleFor(line: string): string?
	for _, property in { "%.CFrame", "%.Position", "%.Orientation" } do
		if assigns(line, "Attachment[01]" .. property) or assigns(line, "RigAttachment.-" .. property) then
			return "attachment-move"
		end
	end
	if assigns(line, "%.C[01]") then
		return "c0-write"
	end
	if line:find("%.C[01]%f[^%w_]") then
		return "c0-read"
	end
	-- A line that also names AnimationConstraint already handles both kinds.
	if line:find("AnimationConstraint", 1, true) then
		return nil
	end
	if line:find("IsA%s*%(?%s*[\"']Motor6D[\"']")
		or line:find("OfClass%s*%(?%s*[\"']Motor6D[\"']")
		or line:find("WhichIsA%s*%(?%s*[\"']Motor6D[\"']")
		or line:find("ClassName%s*[=~]=%s*[\"']Motor6D[\"']") then
		return "motor-check"
	end
	return nil
end

function JointCheck.scan(source: string): { Finding }
	local findings: { Finding } = {}
	local clean = withoutComments(source:gsub("\r\n", "\n"))
	local lines = string.split(clean, "\n")
	for number, line in lines do
		local rule = ruleFor(line)
		if rule then
			table.insert(findings, { line = number, rule = rule, text = (line:match("^%s*(.-)%s*$")) :: string })
		end
	end
	if clean:find("Motor6D", 1, true) then
		for number, line in lines do
			if line:find("Instance%.new%s*%(?%s*[\"']BallSocketConstraint[\"']") then
				table.insert(findings, { line = number, rule = "ragdoll", text = (line:match("^%s*(.-)%s*$")) :: string })
			end
		end
	end
	table.sort(findings, function(a, b)
		return a.line < b.line
	end)
	return findings
end

return JointCheck
