package main

import (
	"fmt"
	"log"

	rbx "github.com/robloxapi/rbxfile"
)

// World X/Z and outward normal. The lens points to the right as seen from
// the street. The garage is visited twice; it gets one sign, not two.
type pavement struct{ x, z, nx, nz float32 }

var doors = []struct {
	stop int
	spot pavement
}{
	{1, pavement{-235, 370, -1, 0}},
	{2, pavement{-387, -35.75, 0, 1}},
	{3, pavement{107.9, -30.5, 0, 1}}, // keep clear of the planter and barista
	{4, pavement{234.5, -144, 1, 0}},
	{5, pavement{419, 311.5, 0, -1}},
	{6, pavement{377, -593.5, 0, 1}},
	{9, pavement{-119, -305.5, 0, 1}},
}

func (s pavement) place(t transform) transform {
	p, r := t.Position, t.Rotation
	t.Position = [3]float32{s.x + s.nz*p[0] + s.nx*p[2], .32 + p[1], s.z - s.nx*p[0] + s.nz*p[2]}
	for i := 0; i < 3; i++ {
		t.Rotation[i] = s.nz*r[i] + s.nx*r[i+6]
		t.Rotation[i+6] = s.nz*r[i+6] - s.nx*r[i]
	}
	return t
}

func streetSigns(beacon model) *rbx.Instance {
	folder := node("Folder", "Film Trail")
	for _, d := range doors {
		marker := beacon
		marker.Name = fmt.Sprint(d.stop)
		marker.Parts = append([]piece(nil), beacon.Parts...)
		text := fmt.Sprintf("STOP %02d", d.stop)
		if d.stop == 1 {
			text = "01 / 10"
		}
		for i, p := range marker.Parts {
			if p.Name == "Slate" {
				marker.Parts[i].Label = text
			}
		}
		m := assembly(marker, d.spot)
		if child(m.Children, "Slate") == nil {
			log.Fatal("missing film sign lettering")
		}
		folder.Children = append(folder.Children, m)
	}
	return folder
}

func installTrail(coast, ui, client *rbx.Instance) {
	// Sample the existing server clock at the interaction, not at receipt of
	// the network update. Free Mode already adjusts started when it resumes.
	patch(coast, `phase=1,cash=0,free=false`, `phase=1,cash=0,filmSplit=0,free=false`)
	patch(coast, `local function complete(s,now)`, `local function complete(s,now)
 s.filmSplit=s.phase>1 and math.max(0,now-s.started) or 0`)
	patch(ui, `local api={};api.map=flip`, `local api={};api.map=flip
 api.film=require(game:GetService('ReplicatedStorage'):WaitForChild('FilmTrail')).new(C)`)
	patch(ui, `phaseId=s.phase;lastMode=s.mode`, `api.film.sync(s,phaseId,os.clock())
  phaseId=s.phase;lastMode=s.mode`)
	patch(ui, `title.Text=area;taskName.Text=action`, `api.film.clock(roll,s,now)
  title.Text=area;taskName.Text=action`)
	patch(client, `local goal,title,taskName,tip=L.target(s,at)`, `local goal,title,taskName,tip=L.target(s,at)
 goal,tip=ui.film.update(s,at,goal,tip,now,ui.starter.followCar())`)
	patch(ui, `if car then visuals.route(pts,info) end`, `if car then visuals.route(pts,info) end
  if api.film.line then pts=api.film.line end`)
	patch(ui, `local function draw(state,p,bearing,target,road,path,expanded,zone,info,pad)`, `local function draw(state,p,bearing,target,road,path,expanded,zone,info,pad,foot)`)
	patch(ui, `for i,o in slots do local a,b=path[i],path[i+1];`, `for i,o in slots do local a,b=path[i],path[i+1];o.BackgroundColor3=foot and gold or mint;`)
	patch(ui, `pts,expanded,loc,info,gamepad)`, `pts,expanded,loc,info,gamepad,api.film.line~=nil)`)
	patch(ui, `legend.Text=expanded and (rail`, `if expanded and foot then explain.Text='Gold arrows   /   Walk to the counter     •     Pink reels' end
  legend.Text=expanded and (rail`)
}
