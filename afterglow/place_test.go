package main

import (
	"math"
	"os"
	"reflect"
	"testing"

	rbx "github.com/robloxapi/rbxfile"
)

// Compare the complete source tree, including instance-valued properties.
// Binary referent numbers are file-local and may be reassigned by the encoder.
func TestPlace(t *testing.T) {
	src, dest := os.Getenv("AFTERGLOW_SOURCE"), os.Getenv("AFTERGLOW_RESULT")
	if src == "" || dest == "" {
		t.Skip("set AFTERGLOW_SOURCE and AFTERGLOW_RESULT to check a build")
	}
	before, after := load(src), load(dest)
	if !reflect.DeepEqual(before.Metadata, after.Metadata) {
		t.Fatal("metadata changed")
	}
	pairs := map[*rbx.Instance]*rbx.Instance{nil: nil}
	growth := map[*rbx.Instance]int{find(before.Instances, "Workspace"): 2, find(before.Instances, "ReplicatedStorage"): 10}
	for _, item := range bags(before) {
		growth[item] = 56
	}
	edited := map[*rbx.Instance]bool{
		find(before.Instances, "ReplicatedStorage", "Life"):                          true,
		find(before.Instances, "ServerScriptService", "Director"):                    true,
		find(before.Instances, "ReplicatedStorage", "Coast"):                         true,
		find(before.Instances, "ReplicatedStorage", "RoutePicker"):                   true,
		find(before.Instances, "ReplicatedStorage", "Interface"):                     true,
		find(before.Instances, "ServerStorage", "Frame Studies", "000 - Start here"): true,
		find(before.Instances, "StarterPlayer", "StarterPlayerScripts", "Afterglow"): true,
	}
	var match func(*rbx.Instance, []*rbx.Instance, []*rbx.Instance)
	match = func(parent *rbx.Instance, a, b []*rbx.Instance) {
		if len(b) != len(a)+growth[parent] {
			t.Fatalf("child count %d -> %d", len(a), len(b))
		}
		for i, x := range a {
			y := b[i]
			if x.ClassName != y.ClassName || x.IsService != y.IsService || len(x.Properties) != len(y.Properties) {
				t.Fatalf("changed %s", x.Properties["Name"])
			}
			pairs[x] = y
			match(x, x.Children, y.Children)
		}
	}
	match(nil, before.Instances, after.Instances)
	for x, y := range pairs {
		if x == nil {
			continue
		}
		for key, a := range x.Properties {
			b, ok := y.Properties[key]
			if !ok {
				t.Fatalf("lost %s.%s", x.Properties["Name"], key)
			}
			if r, ok := a.(rbx.ValueReference); ok {
				if pairs[r.Instance] != b.(rbx.ValueReference).Instance {
					t.Fatalf("moved reference on %s.%s", x.Properties["Name"], key)
				}
			} else if key == "Source" && edited[x] {
				if a.String() == b.String() {
					t.Fatalf("missing integration in %s", x.Properties["Name"])
				}
			} else if !reflect.DeepEqual(a, b) {
				t.Fatalf("changed %s.%s", x.Properties["Name"], key)
			}
		}
	}
	storage := find(after.Instances, "ReplicatedStorage")
	for _, m := range []string{"CityFilters", "FilmRoute", "FilmTrail", "MantaDeck", "MantaRig", "MantaRun", "MantaTrack", "StarterGuide", "StarterRules", "WelcomeView"} {
		f, err := sources.ReadFile("game/" + m + ".luau")
		if err != nil {
			t.Fatal(err)
		}
		mod := find(storage.Children, m)
		if mod.ClassName != "ModuleScript" || mod.Properties["Source"].String() != string(f) {
			t.Fatalf("mismatched %s", m)
		}
	}
	kit := find(after.Instances, "Workspace", "Manta Run")
	if len(kit.Children) != 5 {
		t.Fatal("expected five assemblies")
	}
	signs := find(after.Instances, "Workspace", "Film Trail")
	if len(signs.Children) != len(doors) {
		t.Fatal("missing signs")
	}
	var count int
	objects := append(kit.Children, signs.Children...)
	for _, satchel := range bags(after) {
		if child(satchel.Children, "Film spool") == nil {
			t.Fatal("missing courier emblem")
		}
		for _, p := range satchel.Children[10:] {
			if !p.Properties["Anchored"].(rbx.ValueBool) || p.Properties["CanCollide"].(rbx.ValueBool) || p.Properties["CanTouch"].(rbx.ValueBool) {
				t.Fatal("bag art affects physics")
			}
			count++
		}
	}
	for _, m := range objects {
		if m.Properties["PrimaryPart"].(rbx.ValueReference).Instance != find(m.Children, "Hinge") {
			t.Fatal("missing hinge")
		}
		for _, p := range m.Children {
			count++
			if !p.Properties["Anchored"].(rbx.ValueBool) || p.Properties["CanCollide"].(rbx.ValueBool) || p.Properties["CanQuery"].(rbx.ValueBool) || p.Properties["CanTouch"].(rbx.ValueBool) {
				t.Fatal("art affected physics")
			}
			cf := p.Properties["CFrame"].(rbx.ValueCFrame)
			size := p.Properties["size"].(rbx.ValueVector3)
			if size.X < .001 || size.Y < .001 || size.Z < .001 {
				t.Fatal("degenerate part")
			}
			r := cf.Rotation
			det := r[0]*(r[4]*r[8]-r[5]*r[7]) - r[1]*(r[3]*r[8]-r[5]*r[6]) + r[2]*(r[3]*r[7]-r[4]*r[6])
			if !(math.Abs(float64(det-1)) < .0001) {
				t.Fatal("invalid frame")
			}
		}
	}
	t.Logf("checked %d source instances, %d new parts", len(pairs)-1, count)
}
