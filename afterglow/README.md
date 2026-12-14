# Afterglow: First day in Port Azure

Open `Afterglow-First-Day.rbxl` in Roblox Studio and choose **Play (F5)**. Run mode does not create a player. The artwork uses native parts. Players do not need Blender or any new uploaded meshes.

**First visit.** Choose Guided delivery to find the orange bag, return to your car, drive to Needle & Grove, and collect the master. The timer starts at pickup and only affects a bonus. The first drive eases off the throttle in turns and near the shop. Skip tips to use standard controls right away.

**Finding your way back.** Before pickup, Back to start brings you and your car to the garage. After pickup, Get car brings the car to the road. Use the mission card to reopen the choices by the kite, toggle tips during the lesson, or resume your story from Free Mode. Finish or cancel any active job and leave upper floors before resuming.

**Film delivery.** Follow the mint driving route. Park by the numbered movie camera, then follow the gold arrows inside to the counter. The first and last stops share the garage. The last path turns around the bench to the edit suite. Your wallet briefly shows the elapsed time to each checkpoint after you collect the bag. On repeat deliveries, negative times mean you beat your best arrival at that stop this session. Free Mode and the wait for a respawn both pause the delivery clock.

**Kite club.** Choose Kite practice for three slower gates that do not affect records or unlock colors. For a full run, switch flights at the cabinet or choose Manta Run near the kite after skipping tips or while between jobs in Free Mode. Your character stays at the cabinet. Aim for the mint centers of 12 gold rings. Nine hits unlock sunset colors. Scores and colors last for the current session.

| Action | Keyboard | Controller | Touch |
| --- | --- | --- | --- |
| Guided delivery, Free Mode, or Kite practice | 1 / 2 / 3 | A / X / Y | Tap a choice |
| Skip tips | Q | B | Skip tips |
| Starting options, tips, or resume | K | RT | Tap the mission card |
| Collect an item | E | Y | Tap the action |
| Enter or leave the car | F | X | Drive or Exit car |
| Back to start or Get car | R | D-pad up | Tap the reminder |
| Open the cabinet | E | Y | Manta Run |
| Launch or retry | E | A | Launch or Fly again |
| Switch between practice and the full flight | P | RB | Practice or Full flight |
| Steer | A/D or left/right | Left stick | Hold the arrows |
| Exit | F | B | Exit or Back |
| Filter the Free Mode map | M, then C | D-pad left, then Y | Tap the map, then a category |

## Build a new copy

Start in this directory with the original **Afterglow Skyline Promenade Enhanced** binary place. It is not in the repository. The builder checks the script anchors for this edition and refuses to overwrite the input.

Use Go 1.22 or later and Python 3.13 with Blender's `bpy` module. These commands generate the animated Blender file, an intermediate part list, and a new Roblox place under `out/`.

```sh
python3 -m venv /tmp/afterglow-venv
. /tmp/afterglow-venv/bin/activate
pip install bpy==5.3.1
python art/make.py out --preview
go run . -input '/path/to/Afterglow-Skyline-Promenade-Enhanced (1).rbxl'
```

`out/Afterglow-Art.blend` has three scenes. First delivery shows the new satchel trim on a replica of the bag. The exporter applies just the trim to the original bag on the bench and the one the player carries. The film beacon loops over frames 1–120, and the manta over frames 1–60. Edit the model generators in `art/` to rebuild it, or edit the Blender objects and re-export at frame 1 from Blender's Python console. Keep assembly names, hinge origins, material properties, and wing tip names. Select the matching scene before each export.

```python
import bpy, sys
sys.path.insert(0, '/absolute/path/to/afterglow/art')
from native import export
bpy.context.window.scene = bpy.data.scenes['Port Azure  /  First delivery']
export([bpy.data.objects['Courier trim']], '/absolute/path/to/afterglow/out/satchel.json')
bpy.context.window.scene = bpy.data.scenes['Port Azure  /  Film trail']
export([bpy.data.objects['Film beacon']], '/absolute/path/to/afterglow/out/beacon.json')
bpy.context.window.scene = bpy.data.scenes['Port Azure  /  Manta Run']
export([bpy.data.objects[k] for k in ('Launch', 'Keel', 'Port', 'Starboard', 'Streamer')], '/absolute/path/to/afterglow/out/kit.json')
```

Run the Go command again with the original place. The exporter reads the low-poly sail meshes and the transforms of tagged unit primitives. It does not import arbitrary mesh objects or the Blender studio lights.

## Verify the place

Use [Lune](https://lune-org.github.io/docs/) 0.11.2 for the Luau checks.

```sh
export AFTERGLOW_SOURCE='/path/to/Afterglow-Skyline-Promenade-Enhanced (1).rbxl'
export AFTERGLOW_RESULT=out/Afterglow-First-Day.rbxl
go test -count=1 -v ./...
lune run tests/course "$AFTERGLOW_RESULT"
lune run tests/flight "$AFTERGLOW_RESULT"
lune run tests/story "$AFTERGLOW_RESULT"
lune run tests/starter "$AFTERGLOW_RESULT"
```

The Go check compares the original hierarchy, properties, and references. The Luau checks use the scripts from the built place with simulated input, GUI, sound, and pivot updates. In Studio, try each welcome option with a real player. Rotate a phone, exit practice, switch into and out of Free Mode, and reset your character mid-delivery. Check that controls return, the lesson does not restart, and a second player can progress independently.
