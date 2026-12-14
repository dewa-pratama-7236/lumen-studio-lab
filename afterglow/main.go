// Extend a Skyline Promenade place with Manta Run, film stops and map filters.
package main

import (
	"embed"
	"flag"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strings"

	rbx "github.com/robloxapi/rbxfile"
	"github.com/robloxapi/rbxfile/rbxl"
)

//go:embed game/*.luau
var sources embed.FS

func check(err error) {
	if err != nil {
		log.Fatal(err)
	}
}

func load(path string) *rbx.Root {
	f, err := os.Open(path)
	check(err)
	defer f.Close()
	root, warn, err := (rbxl.Decoder{NoXML: true}).Decode(f)
	check(err)
	check(warn)
	return root
}

func node(class, name string) *rbx.Instance {
	n := rbx.NewInstance(class)
	n.Properties["Name"] = rbx.ValueString(name)
	return n
}

func child(list []*rbx.Instance, name string) *rbx.Instance {
	for _, n := range list {
		if n.Properties["Name"].String() == name {
			return n
		}
	}
	return nil
}

func find(list []*rbx.Instance, path ...string) *rbx.Instance {
	var n *rbx.Instance
	for _, key := range path {
		n = child(list, key)
		if n == nil {
			log.Fatalf("expected %s in source place", strings.Join(path, "/"))
		}
		list = n.Children
	}
	return n
}

// Only edit exact, unique anchors. Refuse other editions instead of inserting
// code into the wrong handler or publishing a partial expansion.
func patch(script *rbx.Instance, before, after string) {
	src := script.Properties["Source"].String()
	if strings.Count(src, before) != 1 {
		log.Fatalf("unexpected version of %s: missing or ambiguous %q", script.Properties["Name"], before)
	}
	script.Properties["Source"] = rbx.ValueString(strings.Replace(src, before, after, 1))
}

func install(root *rbx.Root, models []model, beacon, trim model) {
	world := find(root.Instances, "Workspace")
	storage := find(root.Instances, "ReplicatedStorage")
	ui := find(storage.Children, "Interface")
	filterMap(find(storage.Children, "RoutePicker"), ui)
	client := find(root.Instances, "StarterPlayer", "StarterPlayerScripts", "Afterglow")
	if child(world.Children, "Manta Run") != nil {
		log.Fatal("this place already contains Manta Run")
	}
	exhibit := buildKit(models)
	world.Children = append(world.Children, exhibit, streetSigns(beacon))
	entries, err := sources.ReadDir("game")
	check(err)
	for _, f := range entries {
		body, err := sources.ReadFile("game/" + f.Name())
		check(err)
		name := strings.TrimSuffix(f.Name(), ".luau")
		if child(storage.Children, name) != nil {
			log.Fatalf("module %s already exists", name)
		}
		script := node("ModuleScript", name)
		script.Properties["Source"] = rbx.ValueString(body)
		storage.Children = append(storage.Children, script)
	}

	patch(ui, `local api={};api.map=flip`, `local api={};api.map=flip
 local factory=require(game:GetService('ReplicatedStorage'):WaitForChild('MantaRun'))
 api.manta=factory.new(root,{rect=rect,round=round,label=label,outline=outline,button=button})`)
	patch(ui, `api.open=function()return state and`, `api.open=function()return api.starter.open() or api.manta.active() or state and`)
	patch(ui, `function api.key(code)`, `function api.key(code)
  if api.manta.key(code) or api.starter.key(code) then return true end`)
	patch(ui, `function api.guard(action)`, `function api.guard(action)
  if api.manta.active() or api.starter.guard(action) then return true end
  if action=='Act' and not api.open() and api.manta.board(state) then return true end`)
	patch(ui, `local actText=L.prompt(s,p)`, `local actText=L.prompt(s,p)
  actText,rideText=api.starter.prompts(s,p,actText,rideText)`)
	patch(client, `if not avatar or not cam then visuals.reset()`, `if not avatar or not cam then ui.manta.stop();visuals.reset()`)
	patch(client, `if not root or not hum or hum.Health<=0 then visuals.reset()`, `if not root or not hum or hum.Health<=0 then ui.manta.stop();visuals.reset()`)
	patch(client, `local now=os.clock();local walk=s.mode=='Walk'`, `if ui.manta.step(dt,s,cam,root,hum,gamepad,stick.X,controls) then return end
 local now=os.clock();local walk=s.mode=='Walk'`)

	installTrail(find(storage.Children, "Coast"), ui, client)
	installStarter(root, ui, client, storage, trim)
	notes := find(root.Instances, "ServerStorage", "Frame Studies", "000 - Start here")
	patch(notes, `CHARACTER AND ACTIONS`, `FIRST VISIT    /    PORT AZURE

Choose Guided delivery for a four-step lesson and gentler first drive,
Free Mode to explore, or Kite practice for three slower gates. Skip tips
keeps the standard controls. Use the mission card, K or RT to change your
choice at spawn, toggle tips on your first drive, or resume a paused story.
In the guided start, R or D-pad up takes you back to the garage before
you pick up the bag. A respawn keeps your progress and pauses the clock.

FILM TRAIL    /    STORY MODE

Drive along the mint line. At a street stop, get out near the numbered movie
camera and follow the gold arrows inside. At the last stop, turn around
the bench toward ARCHIVE. The wallet briefly shows your elapsed time at
each timed stop. On repeat runs, a negative split beats your best time to
that stop in this session. Free Mode pauses the delivery clock.

MANTA RUN    /    UNDERTOW MOTORS

Choose Kite practice on arrival, or choose Skip tips and use E or Y by the
blue kite at the garage. You can also tap Manta Run in Free Mode. Launch with E, A, or the button. Steer with A/D, the left
stick, or the on-screen arrows. Aim for the mint center of each gold ring.
Clear nine of twelve to unlock sunset colors for the rest of your visit.
F, B on a controller, or Exit returns to the pavement. You can play before
picking up the film bag or in Free Mode between jobs. This is a remote kite:
your character stays at the console and scores are local to this session.

In Free Mode, open the map between jobs and select Play to find the garage.
Tap any category or use C (Y on a controller) to switch groups. Browse with
Q/E or the bumpers, then use Set route. All brings every address back.

CHARACTER AND ACTIONS`)
}

func main() {
	input := flag.String("input", "", "original .rbxl")
	kit := flag.String("kit", "out/kit.json", "Blender export")
	output := flag.String("output", "out/Afterglow-First-Day.rbxl", "new .rbxl")
	flag.Parse()
	if *input == "" {
		flag.Usage()
		os.Exit(2)
	}
	src, err := os.Stat(*input)
	check(err)
	if dest, err := os.Stat(*output); err == nil && os.SameFile(src, dest) {
		log.Fatal("choose a separate output file")
	}
	place := load(*input)
	models := readKit(*kit)
	beacons := readKit(filepath.Join(filepath.Dir(*kit), "beacon.json"))
	if len(beacons) != 1 || beacons[0].Name != "Film beacon" {
		log.Fatal("expected one Film beacon model")
	}
	satchel := readKit(filepath.Join(filepath.Dir(*kit), "satchel.json"))
	if len(satchel) != 1 || satchel[0].Name != "Courier trim" {
		log.Fatal("expected one Courier trim model")
	}
	install(place, models, beacons[0], satchel[0])
	dir := filepath.Dir(*output)
	check(os.MkdirAll(dir, 0755))
	file, err := os.CreateTemp(dir, "manta-*.rbxl")
	check(err)
	warn, err := (rbxl.Encoder{}).Encode(file, place)
	check(err)
	check(warn)
	check(file.Close())
	check(os.Rename(file.Name(), *output))
	fmt.Printf("Saved %s (%d Blender assemblies).\n", *output, len(models)+len(doors)+2)
}
