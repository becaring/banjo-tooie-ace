-- game flag access (layout from core2/1EB3750.c). setflag is a POKE: only for scouting / building a start save.
local function loc(f) if f>=0x28 and f<0x5A5 then return ptr(0x12C770),f-0x28 elseif f>=0x640 and f<0x6ED then return ptr(0x12C774),f-0x640 elseif f>=0x9C4 and f<0xAC4 then return ptr(0x12C778),f-0x9C4 elseif f>=0xBB8 and f<0xC16 then return 0x12C780,f-0xBB8 elseif f>=0xD48 and f<0xD75 then return 0x12C78C,f-0xD48 end end -- global blocks are arrays (core2/1EB3750.c:18), not pointers
function flag(f) local p,i=loc(f); return (r8(p+i//8)>>(i%8))&1 end
function flagn(f,n) local v=0 for i=0,n-1 do v=v|(flag(f+i)<<i) end return v end
function setflag(f,v) local p,i=loc(f); local b=r8(p+i//8); mainmemory.write_u8(p+i//8, v~=0 and (b|(1<<(i%8))) or (b&~(1<<(i%8)))) end
function setflagn(f,n,v) for i=0,n-1 do setflag(f+i,(v>>i)&1) end end
JIG=JIG or 0
function flagdiff(a) local s={} for k,p in ipairs{0x12C770,0x12C774,0x12C778} do local b=ptr(p); local base=({0x28,0x640,0x9C4})[k]; for i=0,({0x57D,0xAD,0x100})[k]-1 do local v=(r8(b+i//8)>>(i%8))&1; local key=base+i; if a[key] and a[key]~=v then s[#s+1]=string.format("%03x:%d>%d",key,a[key],v) end a[key]=v end end return table.concat(s," ") end
-- dialogue executor state (0x801288B0): text id, state, owner marker, owner serial, queue count/read
function dlg() local b=0x1288B0; return r16(b+0x162),r8(b+0x15C),ptr(b+0x168),r32(b+0x16C),r8(b+0x161)>>4,r8(b+0x161)&15 end
function actors() local v=ptr(0x136EE0); local t={} if not v then return t end local b,e=ptr(v+4),ptr(v+8); if not b or not e then return t end for a=b,e-0x9C,0x9C do t[#t+1]=a end return t end
function aid(a) return (r32(a+0x6C)>>9)&0xFFF end
function find(id) for _,a in ipairs(actors()) do if aid(a)==id then return a end end end
function ast(a) return r16(a+0x72)>>10 end
function kind() return r32(0x136F60) end  -- main player's transformation: 1 BK, 0xA Banjo, 0xB Kazooie
-- private data blocks of an actor: handles at +0x82+2*slot, table 0x8007BF10 (8 bytes per handle)
function adata(a) local t={} for s=0,2 do local h=r16(a+0x82+2*s); if h>0 and h<250 then local d=ptr(0x7BF10+8*h); if d then t[#t+1]={s,d,ptr(d-0x10+4) or d} end end end return t end
-- everything attributable to actors in the window: "id#idx:state" with span in k units; d<slot> = private data
function winactors(st) local s={} local v=ptr(0x136EE0); if not v then return s end
  for i,a in ipairs(actors()) do local k=(a-st)/28; if k>14.5 and k<256 then s[#s+1]={k,string.format("%x#%d:%d@%.2f",aid(a),i-1,ast(a),k)} end
    for _,d in ipairs(adata(a)) do local x,y=(d[2]-st)/28,(d[3]-st)/28; if y>19 and x<256 then s[#s+1]={x,string.format("%x#%d:%d.d%d@%.2f-%.2f",aid(a),i-1,ast(a),d[1],x,y)} end end end
  table.sort(s,function(p,q) return p[1]<q[1] end); local o={} for _,e in ipairs(s) do o[#o+1]=e[2] end return o end
-- SCOUTING teleport (poke): position component + collision position/prev (LocalCollision +0x78/+0x84, player+0x94)
function tele(x,y,z) local p=active(); local c=ptr(p+0x94); for _,q in ipairs{ptr(p+0xE4),c+0x78,c+0x84} do mainmemory.writefloat(q,x,true) mainmemory.writefloat(q+4,y,true) mainmemory.writefloat(q+8,z,true) end end
function apos(a) return mainmemory.readfloat(a+4,true),mainmemory.readfloat(a+8,true),mainmemory.readfloat(a+12,true) end
function plist() local s={} for i=0,7 do local p=ptr(0x135490+4*i) if p then s[#s+1]=string.format("%d:%06x",i,p) end end return table.concat(s," ").." act "..r8(0x1354DF) end
function nplayers() local n=0 for i=0,7 do if ptr(0x135490+4*i) then n=n+1 end end return n end
-- owner label for every heap block: overlays, actor vector, actor private data (by handle), dialogue executor heap objects
function owners() local o={}; for b,i in pairs(overlays()) do o[b]="ov:"..i.name end
  local v=ptr(0x136EE0); if v then o[v]="ACTORVEC" end
  for i,a in ipairs(actors()) do for _,d in ipairs(adata(a)) do o[d[2]]=string.format("data%d:%x#%d:%d",d[1],aid(a),i-1,ast(a)) end end
  for _,x in ipairs{0x100,0x104,0x108,0x120,0x124,0x12C} do local q=ptr(0x1288B0+x); if q then o[q]=string.format("DIALOG+%x",x) end end
  for i=0,7 do local p=ptr(0x135490+4*i) if p then o[p]="player"..i end end return o end
function winmap(st,lo,hi) local o=owners(); local s={}; heapwalk(st+28*(lo or 20),st+28*(hi or 256),function(a,b,f) s[#s+1]=string.format("%.1f-%.1f:%s",(a-st)/28,(b-st)/28,f==0 and "free" or o[a+0x10] or ("?"..string.format("%x",r32(a+0xC)))) end) return table.concat(s," ") end
-- CHEAT GUARD (coordinator, 2026-12-30): clearing is a MEMORY WRITE, so any run it had to clean is POKED (flags), not joypad-only. Census: research/claude/cheatscan.py. the developed-file saves have cheats switched ON (SUPERBANJO = 1.6x speed, HONEYKING = endless health, NESTKING = endless eggs, FALLPROOF ...). load() now logs a warning; nocheats() clears them (label it as a flag poke).
CHEATS={0x534,0x535,0x536,0x537,0x538,0x539,0x53A,0x53B,0x53C,0x53D,0x5A3}
function cheatson() local s="" for _,f in ipairs(CHEATS) do if flag(f)==1 then s=s..string.format("%x ",f) end end return s end
function nocheats() local s=cheatson() for _,f in ipairs(CHEATS) do setflag(f,0) end log("POKED cheats off: %s",s=="" and "none were on" or s) end
do local l0=load function load(p) l0(p) if os.getenv("ALLOWCHEATS")=="1" then return end local ok,s=pcall(cheatson) if ok and s~="" then nocheats() end end end -- cheats are cleared on every load; ALLOWCHEATS=1 only for replaying archived recordings
