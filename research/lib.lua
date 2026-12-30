-- Read-only RDRAM helpers for US retail Banjo-Tooie (NB7E rev 0).
ROOT=(os.getenv("TOOIE_ROOT") or ".").."/work/pim/"; OUT=(os.getenv("TOOIE_ROOT") or ".").."/work/pim/claude/"
r32=mainmemory.read_u32_be; r16=mainmemory.read_u16_be; r8=mainmemory.read_u8
function kp(v) if v and v>=0x80000000 and v<0x80800000 then return v-0x80000000 end end
function ptr(o) return kp(r32(o)) end
function hex(o,n) local s={} for i=0,n-4,4 do s[#s+1]=string.format("%08x",r32(o+i)) end return table.concat(s," ") end
function active() local i=r8(0x1354DF); if i<8 then return ptr(0x135490+4*i),i end end
function stickof(p) return ptr(p+0x128) end
function state(p) local s=ptr(p+0x120); return r32(s),r32(s+4),r32(s+8) end
function index(p) return r8(stickof(p)+0x66) end
function overlays() -- list of {body,name,text_start,size}
  local t={} local n=r32(0x117C60)
  for i=0,n-1 do local o=ptr(0x126738+4*i) if o then
    local s="" local q=o+0x38+4*r16(o+8)
    for k=0,r8(o+0xE)-1 do local c=r8(q+k); if c==0 then break end s=s..string.char(c) end
    t[o]={name=s,text=r32(o+0x34),tsize=r16(o)*16,flags=r8(o+0xF),nent=r16(o+8),age=r16(o+0x32)} end end
  return t end
function heapwalk(from,to,cb) -- calls cb(header,next,flags) for blocks overlapping [from,to)
  local cur=ptr(0x7E990) or 0x7E990
  if r32(0x7E990)==0 then cur=0x7E990 end
  for i=1,30000 do local nx=ptr(cur+4); if not nx or nx<=cur then return end
    if nx>from and cur<to then cb(cur,nx,r32(cur+0xC)) end
    if cur>=to then return end cur=nx end end
mapid=function() return r16(0x132DC2) end
-- run f, log any error, always quit the emulator
function main(logname,f) client.SetSoundOn(false); client.speedmode(6400); emu.limitframerate(false)
  LOGF=assert(io.open(OUT..logname..".txt","w"))
  function log(s,...) local ok,m=pcall(string.format,s,...); LOGF:write((ok and m or s).."\n"); LOGF:flush() end
  local ok,e=xpcall(f,debug.traceback); if not ok then log("ERROR %s",e) end
  LOGF:close(); client.exitCode(0) end
function load(p) assert(savestate.load(p,true)) end
