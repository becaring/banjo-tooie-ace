-- ace_replay.lua: plays a recorded input list from power-on and reports what happens. It only READS memory: there is no memory write and no savestate load in this file.
-- Start it through run-replay.ps1. Settings come from environment variables: KIT_DIR, KIT_MODE (escape | control | escape-ares | control-ares | cheats-off), KIT_FAST=1, KIT_PLAY=1.
-- Input format, one line per frame: buttons,stick x,stick y for controller 1. Letters: A B Z, S start, r l u d = C buttons, R L, ^ v < > = D-pad.
-- Controllers 2 and 4 stay neutral. Controller 3 holds D-pad Up + C-Right with the stick at (-26,-48) during the file select: input lines 1-4500 on Mupen, 1616-1902 on Ares.
local DIR=(os.getenv("KIT_DIR") or "."):gsub("\\","/").."/" local MODE=os.getenv("KIT_MODE") or "escape" local PLAY=os.getenv("KIT_PLAY")=="1" local FAST=os.getenv("KIT_FAST")=="1"
local ARES=MODE:sub(-5)=="-ares" local r32,r16,r8=mainmemory.read_u32_be,mainmemory.read_u16_be,mainmemory.read_u8 local LOG=assert(io.open(DIR.."output/"..MODE..".log","w"))
local function log(s,...) s=string.format(s,...) LOG:write(s.."\n") LOG:flush() print(s) end
local function ptr(a) local v=r32(a) if v>=0x80000000 and v<0x80800000 then return v-0x80000000 end end
-- game state, US version (NB7E rev 0)
local function player() local i=r8(0x1354DF) if i<8 then return ptr(0x135490+4*i) end end
local function pos() local p=player() local q=p and ptr(p+0xE4) if q then return mainmemory.readfloat(q,true),mainmemory.readfloat(q+4,true),mainmemory.readfloat(q+8,true) end end
local function flag(f) local b=ptr(0x12C770) if not b then return 0 end f=f-0x28 return r8(b+f//8)>>(f%8)&1 end
local function count(a,b) local n=0 for f=a,b do n=n+flag(f) end return n end
local CHEATS={0x534,0x535,0x536,0x537,0x538,0x539,0x53A,0x53B,0x53C,0x53D,0x5A3} local function cheats() local s="" for _,f in ipairs(CHEATS) do if flag(f)==1 then s=s..string.format("%x ",f) end end return s=="" and "none" or s end
local n=0 local function status(name) local x,y,z=pos()
 log("%-18s frame %d | map %x mode %d | moves %d/40, Jiggies %d, note flags %d of 153, save slot %d | cheats on: %s | cutscene id %x | controller words %08x %08x %08x %08x | position %.0f %.0f %.0f",name,n,r16(0x132DC2),r16(0x127632),count(0x101,0x128),count(0x250,0x2A9),count(0x44F,0x4E7),mainmemory.read_s8(0x12B3F1),cheats(),r16(0x1275EC),r32(0x79B40),r32(0x79B44),r32(0x79B48),r32(0x79B4C),x or 0,y or 0,z or 0) end
local KEY={A="A",B="B",Z="Z",S="Start",r="C Right",l="C Left",u="C Up",d="C Down",R="R",L="L",["^"]="DPad U",v="DPad D",["<"]="DPad L",[">"]="DPad R"}
local function frame(line) local b,x,y=line:match("^([^,]*),(-?%d+),(-?%d+)") local t={} for _,v in pairs(KEY) do t[v]=false end for c in b:gmatch(".") do t[KEY[c]]=true end
 for p=2,4 do local hold=p==3 and (ARES and n>=1615 and n<=1901 or not ARES and n<4500) joypad.set(hold and {["DPad U"]=true,["C Right"]=true} or {},p) joypad.setanalog({["X Axis"]=hold and -26 or 0,["Y Axis"]=hold and -48 or 0},p) end
 joypad.set(t,1) joypad.setanalog({["X Axis"]=tonumber(x),["Y Axis"]=tonumber(y)},1) emu.frameadvance() n=n+1 end
local function speed(fast) client.speedmode(fast and 6400 or 100) emu.limitframerate(not fast) client.SetSoundOn(not fast) end
local ok,err=xpcall(function() speed(FAST) log("mode %s, first frame %d",MODE,emu.framecount()) assert(emu.framecount()<=1,"start this script together with the ROM (run-replay.ps1), not later")
 local CP={} for l in io.lines(DIR.."inputs/"..MODE..".checkpoints.txt") do local f,h,name=l:match("(%d+) (%S+) (%S+)") CP[#CP+1]={tonumber(f),h,name} end
 local good,bad,last,jump,hook=0,0,#CP>1 and CP[#CP-1][1] or 0,nil,nil local k=1 local pw,pid
 for line in io.lines(DIR.."inputs/"..MODE..".txt") do frame(line)
  if ARES and not jump and n>=last then local pc=r32(0x458A4) if pc>=0x80079B3C and pc<0x80079B60 then jump=n log("JUMP: the CPU is running controller data, pc %08x (frame %d)",pc,n) end end -- read from the saved thread state, up to 1 frame late
  if MODE~="cheats-off" and not ARES and n==last then hook=event.on_bus_exec(function() if hook then local i=hook hook=nil event.unregisterbyid(i) jump=n log("JUMP: the CPU executes address 0x80079B40, the word made by controller 1 (frame %d)",n+1) end end,0x80079B40) end
  if jump and n<jump+(ARES and 500 or 320) then local w,id=r32(0x79B40),r16(0x1275EC) if w~=pw or id~=pid then log("   frame %d: controller 1 word %08x | cutscene id at 0x801275EC = %x",n,w,id) pw,pid=w,id end end
  if CP[k] and n==CP[k][1] then status(CP[k][3]) local h=memory.hash_region(0,0x400000,"RDRAM"):sub(1,16) if CP[k][2]=="-" then log("   memory hash %s",h) elseif h==CP[k][2] then good=good+1 log("   memory hash %s MATCHES the recording",h) else bad=bad+1 log("   memory hash %s DIFFERS, expected %s",h,CP[k][2]) end k=k+1 end end
 log("checkpoints: %d match, %d differ",good,bad) client.screenshot(DIR.."output/"..MODE.."-end.png")
 if MODE=="cheats-off" then log("RESULT: cheats on: %s",cheats()) client.saveram()
 else local esc=r16(0x127632)==3 and r8(0x127760)==0 and r16(0x132DC2)==0x15D and mainmemory.read_s8(0x12B3F1)==-1 and count(0x101,0x128)==40
  log("RESULT: %s (all 40 moves, no save slot, in play at Cauldron Keep: %s)",esc and "ESCAPED" or "NOT ESCAPED",tostring(esc))
  if esc and not PLAY then for i,s in ipairs{{70,0},{0,80},{-70,0}} do local x0,_,z0=pos() for f=1,45 do frame(string.format(",%d,%d",s[1],s[2])) end for f=1,30 do frame(",0,0") end local x1,_,z1=pos() log("   still playable: stick %d,%d moves Banjo %.0f,%.0f -> %.0f,%.0f",s[1],s[2],x0,z0,x1,z1) end end end end,debug.traceback)
if not ok then log("ERROR %s",err) end log("done") LOG:close()
for p=1,4 do joypad.setanalog({["X Axis"]="",["Y Axis"]=""},p) end if PLAY then speed(false) print("Scripted input has stopped. Controller 1 is yours.") else client.exitCode(0) end
