-- cp4 shared: extra-pad input (PADS[p] = {b={names},x,y} applied every step) and the pad-statics logger. Reads RAM only.
K={A="A",B="B",Z="Z",S="Start",R="R",L="L",CU="C Up",CD="C Down",CL="C Left",CR="C Right",DU="DPad U",DD="DPad D",DL="DPad L",DR="DPad R"}
PADS={}
local s0=step
step=function(b,ax,ay) for p,v in pairs(PADS) do local t={} for _,n in ipairs(v.b) do t[K[n]]=true end joypad.set(t,p) joypad.setanalog({["X Axis"]=v.x,["Y Axis"]=v.y},p) end s0(b,ax,ay) end
function f32(o) return string.unpack(">f",string.pack(">I4",r32(o))) end
function padlog(tag)
  local s=string.format("%-6s f%d map %3x maxc %d lastcmd %02x | b40: %s | b58: %s",tag,emu.framecount(),mapid(),r8(0x810C1),r8(0x810C0),hex(0x79B40,0x18),hex(0x79B58,8))
  for i=0,3 do local h=0x799E0+0x38*i local c={} for k=0,13 do c[#c+1]=r32(h+4*k) end
    s=s..string.format("\n   pad%d conn %d holds[%s] edge %08x %08x joy %.4f %.4f c0 %08x %08x",i,r8(0x79D6C+i),table.concat(c,","),r32(0x79AF8+16*i),r32(0x79AFC+16*i),f32(0x79B00+16*i),f32(0x79B04+16*i),r32(0x799C0+8*i),r32(0x799C4+8*i)) end
  local p=active() if p then local x,y,z=pos() s=s..string.format("\n   banjo state %x pos %.1f %.1f %.1f idx %d",cur(),x or 0,y or 0,z or 0,index(p)) end
  log("%s",s) end
