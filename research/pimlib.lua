-- Closed-loop PIM driver. Reads RAM only for timing; the ONLY thing it writes is joypad input.
-- Every frame's input is appended to INPUTS so the run can be replayed open-loop.
INPUTS={}
function step(b,ax,ay) b=b or {}
  joypad.set({A=b.A or false,B=b.B or false,Z=b.Z or false,["C Right"]=b.CR or false,["C Left"]=b.CL or false,["C Up"]=b.CU or false,["C Down"]=b.CD or false,R=b.R or false,L=b.L or false,Start=b.S or false},1)
  joypad.setanalog({["X Axis"]=ax or 0,["Y Axis"]=ay or 0},1)
  INPUTS[#INPUTS+1]=string.format("%s%s%s%s%s%s%s%s%s%s,%d,%d",b.A and "A" or "",b.B and "B" or "",b.Z and "Z" or "",b.CR and "r" or "",b.CL and "l" or "",b.CU and "u" or "",b.CD and "d" or "",b.R and "R" or "",b.L and "L" or "",b.S and "S" or "",ax or 0,ay or 0)
  emu.frameadvance() end
function cur() local p=active(); if not p then return -1 end local _,c=state(p); return c end
function packmode() local p=active(); return r32(ptr(p+0x14)+0xC) end
function waitstate(s,max,b) for i=1,max do if cur()==s then return true end step(b) end return cur()==s end
function idle(n,b,x,y) for i=1,n do step(b,x,y) end end
-- one PIM at a B-interactable. returns ok
function pim(delay)
  if not waitstate(1,300) then return false,"noidle" end
  idle(8)
  idle(16,{Z=true}); idle(3,{Z=true,CR=true})
  for i=1,60 do if cur()==0x171 then break end step({Z=true}) end
  if cur()~=0x171 then idle(60) return false,"nosnooze "..string.format("%x",cur()) end
  idle(delay or 4,{Z=true}); -- B 0..30 frames after 0x171 is before the push (pimwin.lua); a press can be missed, so retry inside the window
  for t=1,3 do idle(3,{Z=true,B=true}); for i=1,9 do if cur()==0x61 then break end step({Z=true}) end if cur()==0x61 then break end end
  local got=cur()==0x61
  if not got then idle(120) waitstate(1,300) return false,"late" end
  idle(80); 
  for t=1,6 do idle(3,{B=true}) for i=1,60 do if cur()~=0x61 then break end step() end if cur()~=0x61 then break end end
  local ok=waitstate(1,400)
  return ok, ok and "ok" or string.format("stuck %x",cur())
end
-- Normal (uninterrupted) snooze: pushes active zone to slot idx, then pops it back. Stick (ax,ay) held through the push.
function backflip() waitstate(1,300); idle(8); idle(16,{Z=true}); idle(3,{Z=true,A=true}); idle(35,{Z=true}); return waitstate(1,300) end
function snooze(ax,ay,hold)
  if not waitstate(1,300) then return false,"noidle" end
  idle(8); idle(16,{Z=true}); idle(3,{Z=true,CR=true})
  local seen=false
  for i=1,150 do local c=cur(); if c==0x171 then seen=true elseif seen then break end step({Z=true},ax,ay) end
  if not seen then return false,"nosnooze" end
  idle(hold or 10,{Z=true},ax,ay)
  local c=cur(); local ok=waitstate(1,400); return ok,string.format("after=%x end=%x",c,cur())
end
