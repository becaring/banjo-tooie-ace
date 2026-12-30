-- jb_lib: rv_lib.lua with its own output folder (jb/ch) and the controller-data jump targets.
-- rv_lib: controller-only chain builder. NO MEMORY WRITES anywhere in rv_s*.lua: RAM is read to decide, joypad is the only output.
-- A checkpoint = X.State + X.inputs (inputs since its parent) + X.parent. Savestates are a search tool; the chain is the concatenated inputs from k20-pad.State.
dofile((os.getenv("TOOIE_ROOT") or ".").."/research/claude/lib.lua") dofile((os.getenv("TOOIE_ROOT") or ".").."/research/claude/pimlib.lua") QUIET=true
CH=(os.getenv("TOOIE_ROOT") or ".").."/work/pim/claude/jb/ch/" B=0x76e05e44
client.SetSoundOn(false) client.speedmode(6400) emu.limitframerate(false)
local cur0=cur function cur() local ok,v=pcall(cur0) return ok and v or -1 end
function openlog(n) LOGF=assert(io.open(CH..n..".txt","w")) end
function log(s,...) LOGF:write(string.format(s,...).."\n") LOGF:flush() end
function mode() return r16(0x127632) end
function loadcp(path,name) assert(savestate.load(path,true),"state did not load: "..path) INPUTS={} PARENT=name end
function savecp(name) savestate.save(CH..name..".State",true) local f=io.open(CH..name..".inputs","w") f:write(table.concat(INPUTS,"\n").."\n") f:close() f=io.open(CH..name..".parent","w") f:write(PARENT) f:close() end
function stick() local p=active() return p and stickof(p) end
function live() local s=stick() local t={} for i=0,6 do t[i]=r32(s+0x38+4*i) end return t end
function lives() local t=live() local o={} for i=0,6 do o[#o+1]=string.format("%08x",t[i]) end return table.concat(o," ") end
-- position of the first word v in the window: slot, word
function find(v) local s=stick() if not s then return end local t=mainmemory.read_bytes_as_array(s,7196) local a,b,c,d=(v>>24)&255,(v>>16)&255,(v>>8)&255,v&255
 for i=1,7193,4 do if t[i]==a and t[i+1]==b and t[i+2]==c and t[i+3]==d then local k=(i-1)//4 return k//7,k%7,s+i-1 end end end
function cyc(w1,w2) for r=1,8 do idle(3,{S=true}) for i=1,17 do if mode()==4 then break end step() end if mode()==4 then break end end idle(w1) for r=1,12 do if mode()==3 then break end idle(3,{S=true}) for i=1,25 do if mode()==3 then break end step() end end idle(w2) end
function alive() return active() and stick() and waitstate(1,400) end
function finish() LOGF:write("done\n") LOGF:close() client.exitCode(0) end
-- cluster = the 0xF60 float block (flags low digit 4); B sits at its header + 0x1158. returns header offset from the stick (may be outside the window)
function cluster() local s=stick() if not s then return end local X heapwalk(s,s+0x40000,function(a,n,f) if not X and n-a==0xF60 and f%16==4 and r32(a+0x1158)==B then X=a-s end end) return X end
function actions() local A={} A[1]=function() cyc(math.random(10,70),math.random(3,60)) end A[2]=function() cyc(math.random(1,6),math.random(1,4)) cyc(math.random(1,6),math.random(1,8)) end
 A[3]=function() local a=math.random()*6.283 idle(math.random(20,50),{},math.floor(75*math.cos(a)),math.floor(75*math.sin(a))) end A[4]=function() idle(4,{A=true}) idle(math.random(10,50)) end
 A[5]=function() local a=math.random()*6.283 idle(20,{},math.floor(75*math.cos(a)),math.floor(75*math.sin(a))) cyc(math.random(5,50),math.random(3,30)) end
 A[6]=function() idle(4,{A=true}) idle(math.random(2,14)) cyc(math.random(5,50),math.random(3,30)) end A[7]=backflip return A end
-- interrupted Snooze that stops at the pop itself. returns true when the index dropped to n
function fastpop(delay,n) if not waitstate(1,200) then return false end idle(8) idle(16,{Z=true}) idle(3,{Z=true,CR=true}) for i=1,60 do if cur()==0x171 then break end step({Z=true}) end if cur()~=0x171 then return false,"nosnooze" end
 idle(delay,{Z=true}) for t=1,3 do idle(3,{Z=true,B=true}) for i=1,9 do if cur()==0x61 then break end step({Z=true}) end if cur()==0x61 then break end end if cur()~=0x61 then return false,"noB" end
 idle(80) for t=1,6 do idle(3,{B=true}) for i=1,60 do if cur()~=0x61 then break end step() if stick() and r8(stick()+0x66)==n then return true end end if cur()~=0x61 then break end end
 for i=1,300 do local s=stick() if s and r8(s+0x66)==n then return true end step() end return false,"nopop" end
-- exact f32 stick model (same path as cm_reach.zone) used to pick the tilt
function fl(w) return (string.unpack(">f",string.pack(">I4",w))) end
function f32(x) return (string.unpack(">f",string.pack(">f",x))) end
function bits(x) return (string.unpack(">I4",string.pack(">f",x))) end
function loadtabs() TG,DS={},{} for l in io.lines(CH.."targets.txt") do local a,x,y,r=l:match("(%x+) (%-?%d+) (%-?%d+) (%x+)") TG[tonumber(a,16)]={tonumber(x),tonumber(y),tonumber(r,16)} end
 for l in io.lines(CH.."dset.txt") do local d,x,y=l:match("(%x+) (%-?%d+) (%-?%d+)") DS[#DS+1]={fl(tonumber(d,16)),tonumber(x),tonumber(y)} end end
local function isnan(w) return (w&0x7f800000)==0x7f800000 and (w&0x7fffff)~=0 end
-- tilts for which markers m[1..5] make a word 0 accepted by want(w); returns list {x,y,word,zone}
function tilts(m,want) local o,f={}, {} for i=1,5 do if isnan(m[i]) then return o end f[i]=fl(m[i]) end if f[1]>=1 then return o end
 for _,q in ipairs(DS) do local d=q[1] if d>f[1] then for i=2,5 do if d<=f[i] and f[i-1]<d then local den=f32(f[i]-f[i-1]) if den>0 and den<3e38 then local w=bits(f32(d-f[i-1])/den) if want(w) then o[#o+1]={q[2],q[3],w,i-1} end end break end end end end return o end
function marks(a) local m={} for i=1,5 do m[i]=r32(a+4+4*i) end return m end
QOFF={0x1174,0x1194,0x11a4,0x11b4}
