# Joint Upgrade Kit

On 18 February 2027 every R15 game switches to new avatar joints, and code that uses `Motor6D` or `C0` stops working. Joint Upgrade Kit finds those lines in your place and shows how to fix them.

![joint-upgrade-kit demo](images/demo.svg)

Real output in Studio, on a small test script.

R15 avatars are switching from `Motor6D` joints to `AnimationConstraint` joints. Code that looks for a `Motor6D`, or writes `C0` to turn a head or bend an arm, stops working on them. Roblox says every R15 game gets the new joints from **18 February 2027** ([docs](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint)).

| Tool | What it does |
| --- | --- |
| **Check scripts** (Studio plugin) | Lists the script lines in your place that are likely to break |
| `cli/joint_check.py` | Does the same for a folder of `.lua` and `.luau` files |
| `src/RigPose.luau` | Leans, crouches, aims and turns heads on top of any animation, on both kinds of joint |

## Check your place

1. Download `JointCheck.rbxmx` from the Releases page, or build it with `python scripts/build_plugin.py`.
2. In Studio, open the **Plugins** tab, click **Plugins Folder**, put the file there and restart Studio.
3. Click **Check scripts** and read the Output window.

It only reads scripts and never changes them. For files on disk:

```
python cli/joint_check.py src/
```

This exits with code 1 if there is anything to look at, so it can run in CI.

| Rule | Found when | What to do |
| --- | --- | --- |
| `motor-check` | Code looks for a `Motor6D` | Accept `AnimationConstraint` too |
| `c0-write` | Code sets `C0` or `C1` | Set `Transform`, or use RigPose |
| `c0-read` | Code reads `C0` or `C1` | Use `Attachment0.CFrame` or `Attachment1.CFrame` |
| `attachment-move` | Code moves a rig attachment | Set `Transform`, or use RigPose |
| `ragdoll` | A ragdoll script swaps joints for ball sockets | Rewrite it, avatars already have ball sockets |

The check reads one line at a time and can't know what a variable holds. Welds and your own `Motor6D` rigs still use `C0`, so some results will be fine as they are. It also misses code that hides the joint in an unusual way, so test your game as well.

## Pose a character

Copy `src/RigPose.luau` into a ModuleScript in ReplicatedStorage. Use it from a LocalScript:

```lua
local RigPose = require(game.ReplicatedStorage.RigPose)

local rig = RigPose.new(character)
rig:set("Waist", CFrame.Angles(math.rad(-20), 0, 0)) -- lean, added to the current animation
rig:set("Neck", CFrame.Angles(0, math.rad(30), 0), 20) -- the last number is how fast it gets there
rig:clear("Waist") -- ease back
rig:destroy() -- back to normal at once
```

| Function | Notes |
| --- | --- |
| `RigPose.new(character)` | Stops by itself when the character is destroyed |
| `rig:set(joint, offset, speed?)` | Returns `false` if there is no such joint. `math.huge` speed is instant |
| `rig:clear(joint?, speed?)` | Eases one joint, or all of them, back to the animation |
| `rig:destroy()` | Removes every pose |
| `RigPose.joints(character)` | Every joint by name, such as `Neck`, `Waist`, `LeftShoulder`, `RightKnee` |

Poses don't replicate. To let everyone see a crouch, set an attribute on the character from the server and have every client pose that character.

Make one `RigPose` per character. Two on the same joint will fight.

## Tests

```
python -m unittest discover tests
python scripts/make_test_place.py
```

The second command builds `dist/TestPlace.rbxlx`. Open it in Studio, press Run and read the Output window.

## Help out

The most useful thing you can send is a line the check missed, or one it flagged wrongly. See [CONTRIBUTING.md](CONTRIBUTING.md).

Built with help from AI coding tools. Not made by or connected to Roblox. [MIT licence](LICENSE).
