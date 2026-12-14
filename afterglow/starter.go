package main

import (
	rbx "github.com/robloxapi/rbxfile"
)

func bags(place *rbx.Root) []*rbx.Instance {
	return []*rbx.Instance{
		find(place.Instances, "ReplicatedStorage", "Fleet", "Satchel"),
		find(place.Instances, "Workspace", "Port Azure", "04   /   Undertow Motors", "Undertow Motors", "Dispatch bag"),
	}
}

// Use the existing pivot for both the carried and counter versions. Do not
// replace their canvas, style behavior, original handles, or animation anchors.
func addTrim(bag *rbx.Instance, trim model) {
	pivot := bag.Properties["PrimaryPart"].(rbx.ValueReference).Instance
	frame := pivot.Properties["CFrame"].(rbx.ValueCFrame)
	for _, p := range trim.Parts {
		pos, rot := p.Position, p.Rotation
		p.Position = [3]float32{frame.Position.X, frame.Position.Y, frame.Position.Z}
		p.Rotation = [9]float32{}
		for i := 0; i < 3; i++ {
			for j := 0; j < 3; j++ {
				v := frame.Rotation[i*3+j]
				p.Position[i] += v * pos[j]
				for k := 0; k < 3; k++ {
					p.Rotation[3*i+k] += v * rot[3*j+k]
				}
			}
		}
		bag.Children = append(bag.Children, part(p))
	}
}

func installStarter(place *rbx.Root, ui, client, storage *rbx.Instance, trim model) {
	for _, bag := range bags(place) {
		addTrim(bag, trim)
	}
	life := find(storage.Children, "Life")
	director := find(place.Instances, "ServerScriptService", "Director")
	patch(life, `L.commands={HangPrint=true`, `local StarterRules=require(RS:WaitForChild('StarterRules'))
L.commands={FirstStop=true,HangPrint=true`)
	patch(life, `local function command(s,cmd,p,now,x,y)`, `local function command(s,cmd,p,now,x,y)
 if cmd=='FirstStop' then return StarterRules.backToStart(s,C) end`)
	patch(director, `local sessions={}`, `local StarterRules=require(RS:WaitForChild('StarterRules'))
local sessions={}`)
	patch(director, `d.root=root;d.hum=hum;d.char=char`, `d.root=root;d.hum=hum;d.char=char
 StarterRules.onReturn(d,workspace:GetServerTimeNow())
 hum.Died:Connect(function()
  if d.char==char and sessions[d.player]==d then StarterRules.onLoss(d,workspace:GetServerTimeNow()) end
 end)`)
	patch(director, `player.CharacterAdded:Connect(function(char) onCharacter(d,char) end)`, `player.CharacterRemoving:Connect(function(char)
  if d.char==char and sessions[player]==d then StarterRules.onLoss(d,workspace:GetServerTimeNow()) end
 end)
 player.CharacterAdded:Connect(function(char) onCharacter(d,char) end)`)
	patch(director, `d.ready=true;d.lastSync=now;sync(d)`, `d.ready=true;d.lastSync=now;if live(d) then sync(d) end`)

	patch(client, `local player=Players.LocalPlayer`, `local player=Players.LocalPlayer
local welcome=require(RS:WaitForChild('WelcomeView')).new(player:WaitForChild('PlayerGui'))`)
	patch(client, `local visuals=require(RS:WaitForChild('Pictures')).new()`, `welcome.stage('Preparing the waterfront…')
local visuals=require(RS:WaitForChild('Pictures')).new()
welcome.stage('Finding your character…')`)
	patch(client, `local gamepad=false`, `local gamepad=input:GetLastInputType()==Enum.UserInputType.Gamepad1`)
	patch(client, `ui=require(RS:WaitForChild('Interface')).new(send,visuals)`, `ui=require(RS:WaitForChild('Interface')).new(send,visuals,welcome)`)
	patch(client, `if ui.manta.step(dt,s,cam,root,hum,gamepad,stick.X,controls) then return end`, `if ui.starter.frame(s,root,hum,controls,gamepad,cam.ViewportSize,os.clock()) then return end
 if ui.manta.step(dt,s,cam,root,hum,gamepad,stick.X,controls) then return end`)
	patch(client, `road.step(s,dt,cruise.pedals(s,dt,workspace:GetServerTimeNow(),flow,wet,x,y,brake))`, `road.step(s,dt,ui.starter.pedals(s,cruise.pedals(s,dt,workspace:GetServerTimeNow(),flow,wet,x,y,brake)))`)
	patch(ui, `local function InterfaceFactory(send,visuals)`, `local function InterfaceFactory(send,visuals,welcome)`)
	patch(ui, `state=s;changed=true;guide.sync(s,cue)`, `msg=api.starter.sync(s,phaseId,msg)
  state=s;changed=true;guide.sync(s,cue)`)
	patch(ui, `reset.Position=xy(w-142,top+73);modeButton.Position=xy(w-129,top+121)`, `local tapHeight=U.TouchEnabled and math.ceil(44/k) or 0
  local resetHeight=max(39,tapHeight)
  reset.Position=xy(w-142,top+73);reset.Size=xy(125,resetHeight)
  modeButton.Position=xy(w-129,top+82+resetHeight);modeButton.Size=xy(112,max(45,tapHeight))`)
	patch(ui, `if compact and not U.TouchEnabled then prompt.Position=`, `api.starter.draw(p,gamepad,expanded or guide.open() or stage.Visible,k)
  if compact and not U.TouchEnabled then prompt.Position=`)
	patch(ui, ` return api
end
return {new=InterfaceFactory}`, ` local tap=new('TextButton',mission,{Name='Starter shortcut',BackgroundTransparency=1,Text='',Visible=false,Selectable=false,Size=UDim2.fromScale(1,1),ZIndex=9})
 local badge=label(mission,'Starter hint',0,6,93,21,'',12,gold,bold,right,8);badge.Visible=false
 root.Visible=false
 api.starter=require(game:GetService('ReplicatedStorage'):WaitForChild('StarterGuide')).new(C,welcome,api,send,{
  root=root,mission=mission,job=job,ride=ride,prompt=prompt,tap=tap,badge=badge,eyebrow=eyebrow,title=title,task=taskName,
  hint=hint,help=help,reset=reset,paint=paint})
 return api
end
return {new=InterfaceFactory}`)
}
