# Afterglow: Film Trail and Manta Run

Open `Afterglow-Film-Trail.rbxl` in Roblox Studio and choose **Play (F5)**. Run mode does not create a player. The kite and cabinet are native parts, so players do not need Blender or an uploaded mesh.

**Film delivery.** Follow the mint driving route. Park by the numbered movie camera, then follow the gold arrows inside to the counter. The first and last stops share the garage. The last path turns around the bench to the edit suite. Your wallet briefly shows the elapsed time to each checkpoint after you collect the bag. On repeat deliveries, negative times mean you beat your best arrival at that stop this session. Free Mode pauses the clock.

**Kite club.** At Undertow Motors, choose **Manta Run** near the kite before taking the film bag, or return in Free Mode between jobs. Your character stays at the cabinet. Aim for the mint centers of 12 gold rings. Nine hits unlock sunset colors. Scores and colors last for the current session.

| Action | Keyboard | Controller | Touch |
| --- | --- | --- | --- |
| Open the cabinet | E | Y | Manta Run |
| Launch or retry | E | A | Launch or Fly again |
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

`out/Afterglow-Art.blend` has two scenes. The film beacon loops over frames 1–120, and the manta over frames 1–60. Edit the model generators in `art/` to rebuild it, or edit the Blender objects and re-export at frame 1 from Blender's Python console. Keep assembly names, hinge origins, material properties, and wing tip names. Select the matching scene before each export.

```python
import bpy, sys
sys.path.insert(0, '/absolute/path/to/afterglow/art')
from native import export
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
export AFTERGLOW_RESULT=out/Afterglow-Film-Trail.rbxl
go test -count=1 -v ./...
lune run tests/course "$AFTERGLOW_RESULT"
lune run tests/flight "$AFTERGLOW_RESULT"
lune run tests/story "$AFTERGLOW_RESULT"
```

The Go check compares the original hierarchy, properties, and references. The Luau checks use the scripts from the built place with simulated input, GUI, sound, and pivot updates. In Studio, also check two players on different stops, the small-screen layout, and returning to the film delivery after exiting a flight.
