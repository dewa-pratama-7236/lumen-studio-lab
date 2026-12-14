package main

import (
	"encoding/hex"
	"encoding/json"
	"log"
	"os"

	rbx "github.com/robloxapi/rbxfile"
)

// Values are already in Roblox axes, relative to each model’s pavement origin.
type transform struct {
	Position [3]float32
	Rotation [9]float32
}
type piece struct {
	transform
	Name, Kind, Color, Label string
	Material                 uint32
	Size                     [3]float32
}
type model struct {
	transform
	Name  string
	Parts []piece
}

func readKit(path string) []model {
	data, err := os.ReadFile(path)
	check(err)
	var kit []model
	check(json.Unmarshal(data, &kit))
	return kit
}

func (t transform) frame() rbx.ValueCFrame {
	p := t.Position
	return rbx.ValueCFrame{Position: rbx.ValueVector3{X: p[0], Y: p[1], Z: p[2]}, Rotation: t.Rotation}
}

func part(p piece) *rbx.Instance {
	shapes := map[string]uint32{"Ball": 0, "Block": 1, "Cylinder": 2, "Wedge": 3}
	kind, ok := shapes[p.Kind]
	if !ok {
		log.Fatalf("unknown native shape: %s", p.Kind)
	}
	class := "Part"
	if p.Kind == "Wedge" {
		class = "WedgePart"
	}
	n := node(class, p.Name)
	props := n.Properties
	if class == "Part" {
		props["shape"] = rbx.ValueToken(kind)
		props["Reflectance"] = rbx.ValueFloat(0)
	}
	rgb, err := hex.DecodeString(p.Color)
	check(err)
	if len(rgb) != 3 {
		log.Fatalf("invalid color: %s", p.Color)
	}
	props["Color3uint8"] = rbx.ValueColor3uint8{R: rgb[0], G: rgb[1], B: rgb[2]}
	props["Material"] = rbx.ValueToken(p.Material)
	props["size"] = rbx.ValueVector3{X: p.Size[0], Y: p.Size[1], Z: p.Size[2]}
	props["CFrame"] = p.frame()
	props["Anchored"] = rbx.ValueBool(true)
	for _, k := range []string{"CanCollide", "CanTouch", "CanQuery", "CastShadow"} {
		props[k] = rbx.ValueBool(false)
	}
	props["TopSurface"], props["BottomSurface"] = rbx.ValueToken(0), rbx.ValueToken(0)
	props["Transparency"] = rbx.ValueFloat(0)
	props["AttributesSerialize"] = rbx.ValueString("")
	if p.Label != "" {
		marquee(n, p.Label)
	}
	return n
}

func marquee(n *rbx.Instance, text string) {
	sign := node("SurfaceGui", "Lettering")
	s := sign.Properties
	s["Face"], s["SizingMode"] = rbx.ValueToken(2), rbx.ValueToken(0)
	s["Brightness"], s["LightInfluence"] = rbx.ValueFloat(1.22), rbx.ValueFloat(.16)
	s["AlwaysOnTop"], s["MaxDistance"] = rbx.ValueBool(false), rbx.ValueFloat(155)
	size := n.Properties["size"].(rbx.ValueVector3)
	s["CanvasSize"] = rbx.ValueVector2{X: 664, Y: 664 * size.Y / size.X}
	label := node("TextLabel", "Title")
	q := label.Properties
	q["BackgroundTransparency"], q["TextStrokeTransparency"] = rbx.ValueFloat(1), rbx.ValueFloat(1)
	q["BackgroundColor3"] = rbx.ValueColor3{}
	q["BorderSizePixel"], q["ZIndex"] = rbx.ValueInt(0), rbx.ValueInt(2)
	q["FontFace"] = rbx.ValueFont{Family: rbx.ValueContent("rbxasset://fonts/families/GothamSSm.json"), Weight: 700}
	q["Text"], q["TextScaled"], q["TextWrapped"] = rbx.ValueString(text), rbx.ValueBool(true), rbx.ValueBool(false)
	q["TextColor3"] = rbx.ValueColor3{R: 1, G: .94, B: .78}
	q["Position"] = rbx.ValueUDim2{X: rbx.ValueUDim{Scale: .04}, Y: rbx.ValueUDim{Scale: .1}}
	q["Size"] = rbx.ValueUDim2{X: rbx.ValueUDim{Scale: .92}, Y: rbx.ValueUDim{Scale: .8}}
	sign.Children = append(sign.Children, label)
	light := node("PointLight", "Cabinet glow")
	l := light.Properties
	l["Color"], l["Range"] = rbx.ValueColor3{R: 1, G: .67, B: .32}, rbx.ValueFloat(8)
	l["Shadows"], l["Brightness"] = rbx.ValueBool(false), rbx.ValueFloat(.56)
	n.Children = append(n.Children, sign, light)
}

func assembly(m model, site pavement) *rbx.Instance {
	item := node("Model", m.Name)
	anchor := part(piece{transform: site.place(m.transform), Name: "Hinge", Kind: "Block", Color: "183242", Material: 272, Size: [3]float32{.1, .1, .1}})
	anchor.Properties["Transparency"] = rbx.ValueFloat(1)
	item.Properties["PrimaryPart"] = rbx.ValueReference{Instance: anchor}
	item.Children = append(item.Children, anchor)
	for _, p := range m.Parts {
		p.transform = site.place(p.transform)
		item.Children = append(item.Children, part(p))
	}
	return item
}

func buildKit(kit []model) *rbx.Instance {
	exhibit := node("Folder", "Manta Run")
	for _, m := range kit {
		exhibit.Children = append(exhibit.Children, assembly(m, pavement{-241, 389.35, 0, 1}))
	}
	for _, k := range []string{"Launch", "Keel", "Port", "Starboard", "Streamer"} {
		model := find(exhibit.Children, k)
		if k == "Port" || k == "Starboard" {
			find(model.Children, "Wing tip")
		}
	}
	return exhibit
}
