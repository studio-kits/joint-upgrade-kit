"""Builds dist/TestPlace.rbxlx with the modules and their tests inside. Standard library only.

    python scripts/make_test_place.py

Open the file in Studio and press Run. Results appear in the Output window.
"""
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent

RUNNER = r'''
local folder = script.Parent
local modules, files = {}, {}
for _, child in folder.Modules:GetChildren() do
	modules[child.Name] = require(child)
end
for _, child in folder.Files:GetChildren() do
	files[child.Name] = child.Value
end

local expect = {}
function expect.equal(got, want)
	if got ~= want then
		error(string.format("expected %s, got %s", tostring(want), tostring(got)), 2)
	end
end
function expect.truthy(value)
	if not value then
		error("expected a true value, got " .. tostring(value), 2)
	end
end
function expect.falsy(value)
	if value then
		error("expected nil or false, got " .. tostring(value), 2)
	end
end
function expect.near(got, want, tolerance)
	if type(got) ~= "number" or math.abs(got - want) > (tolerance or 1e-3) then
		error(string.format("expected about %s, got %s", tostring(want), tostring(got)), 2)
	end
end
function expect.throws(fn)
	local ok, err = pcall(fn)
	if ok then
		error("expected an error", 2)
	end
	return tostring(err)
end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
function expect.deepEqual(got, want)
	if not same(got, want) then
		error("the tables are different", 2)
	end
end

local passed, failed = 0, 0
local t = { expect = expect }
function t.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("[PASS] " .. name)
	else
		failed += 1
		warn("[FAIL] " .. name .. ": " .. tostring(err))
	end
end
for _, spec in folder.Specs:GetChildren() do
	local ok, err = pcall(function()
		require(spec)(t, modules, files)
	end)
	if not ok then
		failed += 1
		warn("[FAIL] " .. spec.Name .. " stopped: " .. tostring(err))
	end
end
print(string.format("[SUMMARY] %d passed, %d failed", passed, failed))
'''

count = 0


def item(class_name, name, properties="", children=""):
    global count
    count += 1
    return (f'<Item class="{class_name}" referent="R{count}"><Properties><string name="Name">{escape(name)}</string>'
            f"{properties}</Properties>{children}</Item>")


def module(path, name):
    source = escape(path.read_text(encoding="utf-8"))
    return item("ModuleScript", name, f'<ProtectedString name="Source">{source}</ProtectedString>')


def build():
    modules = "".join(module(p, p.stem) for p in sorted((ROOT / "src").glob("*.luau")) if not p.stem.endswith(".server"))
    specs = "".join(module(p, p.stem) for p in sorted((ROOT / "tests").glob("*.spec.luau")))
    files = "".join(
        item("StringValue", p.name, f'<string name="Value">{escape(p.read_text(encoding="utf-8"))}</string>')
        for p in sorted((ROOT / "tests").glob("*.luau")) if not p.name.endswith(".spec.luau"))
    tests = (item("Folder", "Modules", children=modules) + item("Folder", "Specs", children=specs)
             + item("Folder", "Files", children=files)
             + item("Script", "RunTests", f'<ProtectedString name="Source">{escape(RUNNER)}</ProtectedString>'))
    return ('<roblox version="4">' + item("ServerScriptService", "ServerScriptService", children=item("Folder", "Tests", children=tests))
            + "</roblox>\n")


if __name__ == "__main__":
    out = ROOT / "dist" / "TestPlace.rbxlx"
    out.parent.mkdir(exist_ok=True)
    out.write_text(build(), encoding="utf-8", newline="\n")
    print(f"Built {out}")
