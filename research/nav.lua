-- Closed-loop walker: reads position and camera yaw, writes only joypad.
function pos() local p=active(); if not p then return end local q=ptr(p+0xE4); if not q then return end
  return mainmemory.readfloat(q,true),mainmemory.readfloat(q+4,true),mainmemory.readfloat(q+8,true) end
function camyaw() local v=ptr(0x127708+4*r32(active()+0x184)); return v and mainmemory.readfloat(v+0x1C,true) or 0 end
function dist(x,z) local a,_,c=pos(); if not a then return 1e9 end return math.sqrt((x-a)^2+(z-c)^2) end
function stickto(x,z,mag) local a,_,c=pos()   -- raw stick for a world heading: yaw = cam + stickangle + 90
  local s=math.rad(math.deg(math.atan(x-a,z-c))-camyaw()-90)
  return math.floor(mag*math.cos(s)+0.5),math.floor(mag*math.sin(s)+0.5) end
-- walk to (x,z). opt: r radius, max frames, mag, hook(i,d,y) -> buttons table or "stop"
function walk(x,z,opt) opt=opt or {} local r,max,mag=opt.r or 60,opt.max or 1500,opt.mag or 80
  local m0=mapid(); local stuck,best=0,1e9
  for i=1,max do
    if mapid()~=m0 then return true,"map" end
    local a,b,c=pos(); if not a then step() else
      local d=dist(x,z); if d<r then return true,"ok" end
      local bt=opt.hook and opt.hook(i,d,b) or {}; if bt=="stop" then return true,"hook" end
      if LOGF and not QUIET and i%60==1 then log("   %d (%.0f %.0f %.0f) d=%.0f st=%x",i,a,b,c,d,cur()) end
      local m=mag; if d<r+200 and not opt.fast then m=math.max(38,mag*d/(r+200)) end
      local sx,sy=stickto(x,z,m)
      if d<best-5 then best=d; stuck=0 else stuck=stuck+1 end
      if stuck>30 then bt.A=(i%30)<16 end
      if stuck>120 then if (i//50)%2==0 then sx,sy=-sy,sx else sx,sy=sy,-sx end end
      step(bt,sx,sy) end end
  return false,string.format("timeout d=%.0f",dist(x,z)) end
function path(t) for n,w in ipairs(t) do local ok,why=walk(w[1],w[2],w[3] or {}); log("wp%d %s %s map=%x pos=%.0f %.0f %.0f",n,tostring(ok),why,mapid(),pos()); if not ok or why=="map" then return ok,why end end return true end
function shot(n) client.screenshot(OUT..n..".png") end
function saveinputs(n) local f=io.open(OUT..n,"w"); f:write(table.concat(INPUTS,"\n")); f:close() end
function press(b,n,gap) idle(n or 3,b); idle(gap or 12) end
function window(tag,lo,hi) -- annotate PIM window of active player (and others)
  for i=0,7 do local p=ptr(0x135490+4*i); if p then local st=stickof(p); local ov=overlays()
    log("%s player%d%s %06x stick %06x idx %d",tag,i,(p==active()) and "*" or "",p,st,index(p))
    heapwalk(st+548,st+7168,function(a,b,f) local o=ov[a+0x10]; log("     %06x-%06x k=%.2f..%.2f fl=%x %s",a,b,(a-st)/28,(b-st)/28,f,o and o.name or "") end) end end
  for o,i in pairs(overlays()) do if i.name=="chsilo" or i.name=="chwarppad" or i.name=="chnests" then log("     %s body %06x text %08x",i.name,o,i.text) end end end
-- one-line list of overlays in the active player's window; logs only on change
function winstr() local p=active(); if not p then return "-" end local st=stickof(p); local ov=overlays(); local s={}
  heapwalk(st+548,st+7168,function(a,b,f) local o=ov[a+0x10]; if o then s[#s+1]=string.format("%s:%.2f-%.0f",o.name,(a-st)/28,(b-st)/28) end end)
  for o,i in pairs(ov) do if i.name=="chsilo" or i.name=="chwarppad" then s[#s+1]=string.format("[%s k=%.2f]",i.name,(o-0x10-st)/28) end end
  return string.format("st%06x idx%d ",st,index(p))..table.concat(s," ") end
function watchwin() local s=winstr(); if s~=LASTWIN then LASTWIN=s; local a,b,c=pos(); log("  f%d (%.0f %.0f %.0f) %s",#INPUTS,a or 0,b or 0,c or 0,s) end end
do local st0=step; function step(b,x,y) st0(b,x,y); if WATCH and #INPUTS%10==0 and active() then watchwin() end end end
