-- jb_run2 = jb_run with free slots: the float block settles at a RANDOM position after shaking and then keeps it during a descent (jb_x2.lua), so shake, look, and compute the slot.
-- jb_run: build [a][76e05e44] and pop it as live markers, so a tilted Snooze push writes `j` into controller data (0801E6CF..D3). Joypad only after the start state.
-- every accepted a must also have a header-safe tilt for step 3 (most do not: 8 of 10 four-pad branches were dead ends before this check)
-- 0 hold a quintet that can write a | 1 write a into the float block | 2 pop it back as marker 4 | 3 push it right before B (no-match tilt: words 0/1 kept) | 4 descend until [a][B] is popped in zone 2..4
dofile((os.getenv("TOOIE_ROOT") or ".").."/research/claude/jb_lib.lua") local SEED,ST=tonumber(os.getenv("SEED")),os.getenv("ST") if ST=="" then ST=nil end openlog("run-"..SEED) loadtabs()
local START=os.getenv("START") or "" if START=="" then START="k20-pad-NOCHEAT-POKED" end local SP={{245,0x15f4},{241,0x1584},{233,0x14a4}} local R=math.random
local P1=os.getenv("P1")=="1" local WC={} local want want=function(w) local g=TG[w] if not g then return false end if WC[w]==nil then WC[w]=false if (not P1 or g[3]<=0x0801E6D0) and w<0x3f800000 then for _,c in ipairs(tilts({0,0,0,0,w},function(v) return (v&0xC0)==0x40 and (v&0x0C)~=0x0C and (v&1)==0 end)) do WC[w]=true end end end return WC[w] end local JW=function(w) return w>=0x0801E6CF and w<=(P1 and 0x0801E6D0 or 0x0801E6D3) end if P1 then SP={{241,0x1584}} end local cache={}
local function sol(m) local k=table.concat(m,",") if cache[k]==nil then cache[k]=(m[1]<0x7f800000) and tilts(m,want) or {} end return cache[k] end
local function lm() local L=live() return {L[2],L[3],L[4],L[5],L[6]} end
local function nan(w) return (w&0x7f800000)==0x7f800000 and (w&0x7fffff)~=0 end
local function nomatch(m) local f={} if m[1]>=0x7f800000 then return {} end for i=1,5 do if nan(m[i]) then return {} end f[i]=fl(m[i]) end local o={} for _,q in ipairs(DS) do local d=q[1] local hit=d<=f[1] for i=2,5 do if f[i-1]<d and d<=f[i] then hit=true end end if not hit then o[#o+1]={q[2],q[3]} end end return o end
-- first marker must be >= 0: otherwise a centred stick is outside zone 0, Banjo leaves idle (state 0x1f) and the markers are reset (seen 2026-12-30, c0-1)
-- step 3 also writes B's heap-block header flags (word 0). A no-match tilt writes 0 there = block marked free = crash at the next relayout (c3-205). jb_diag2: state bits 01 and not both of bits 2,3 -> 8/8 survive.
local function safeflags(m) if m[1]>=0x7f800000 then return {} end return tilts(m,function(w) return (w&0xC0)==0x40 and (w&0x0C)~=0x0C and (w&1)==0 -- low two bits (defrag.c): 0 or 2 = slides toward the stick like the other blocks (3f6bf374 worked), 1 = slides away (3f5a8a65), 3 = never moves (3f07887b)
  end) end
local function jumps(m) local o={} if m[1]>=0x7f800000 then return o end for _,c in ipairs(tilts(m,JW)) do if c[4]>=2 then o[#o+1]=c end end return o end
local T0=os.time() local function left() return tonumber(os.getenv("SECS"))-(os.time()-T0) end
local function acts() local A0=actions() return {A0[1],A0[1],A0[2],A0[4],A0[6]} end
local function top(H) local h={} for k,v in pairs(H) do h[#h+1]={v,k} end table.sort(h,function(a,b) return a[1]>b[1] end) local s="" for i=1,math.min(8,#h) do s=s..string.format("%x:%d ",h[i][2],h[i][1]) end return s end
local snap,back,drop=function() return {memorysavestate.savecorestate(),{table.unpack(INPUTS)}} end,function(s) memorysavestate.loadcorestate(s[1]) INPUTS={table.unpack(s[2])} end,function(s) memorysavestate.removestate(s[1]) end
local function idx() return r8(stick()+0x66) end
-- opening and leaving the warp menu is what moves the float block (jb_x.lua: 7/33 and 28/39 vs about 1/60 for pauses)
local function menu() waitstate(1,200) idle(3,{B=true}) idle(R(30,110)) for i=1,8 do if cur()==1 then break end idle(3,{B=true}) idle(R(20,50)) end waitstate(1,200) end
local function shake(A) if R(10)<=6 then menu() else A[R(#A)]() end end
local STEP={}
-- the position the block returns to after a Snooze depends on the run's history (4f0 on the one-pad chain, 4b0 on c0-601), so measure it and derive the storage spots: slot n reads X+q as word 6 when q = 28n+24-home
local HOMEX
local function homepos() local s0=snap() local H={} for t=1,3 do back(s0) idle(R(0,40)) for k=1,3 do if not alive() or not pim(R(2,22)) or not alive() then break end local X=cluster() if X and k>1 then H[X]=(H[X] or 0)+1 end end end back(s0) drop(s0) local b,c for x,n in pairs(H) do if not c or n>c then b,c=x,n end end return b,top(H) end
local function spots() local o={} local X=cluster() if not X then return o end local s=stick() for q=0x1204,0x1644,16 do local z=true for a=q-16,q+24,4 do if r32(s+X+a)~=0 then z=false end end if z then o[#o+1]=q end end return o end
-- settle: shake a little, then interrupted Snoozes until the block position repeats twice
local function settle(A) for k=1,R(1,5) do shake(A) if not alive() then return end end local last,same for k=1,7 do if not alive() or not pim(R(2,22)) or not alive() then return end local X=cluster() if X and X==last then same=(same or 0)+1 if same>=2 then return X end else same=0 end last=X end end
local function down(n) while alive() and idx()>n and left()>0 do if not pim(R(2,22)) then return end end return alive() and idx()==n end
local function usable(h) return h and h<=0xa70 end
STEP[0]=function() local tries,seen,rounds,pops=0,0,0,0 while left()>0 do rounds=rounds+1 loadcp((os.getenv("TOOIE_ROOT") or ".").."/work/pim/claude/"..START..".State",START) idle(R(5,40)) local A=acts() local here=0
   while alive() and left()>0 do local n=(idx()-1)&255 if n<247 then break end here=here+1
    if n%4==3 and #sol(marks(stick()+28*n))>0 then tries=tries+1 local p=fastpop(R(2,22),n) if p then waitstate(1,400) idle(12) if alive() and #sol(lm())>0 then   log("STEP0 idx %d live %s tilts %d tries %d f%d t%d",n,lives(),#sol(lm()),tries,#INPUTS,os.time()-T0) return true end here=0 else break end
    elseif n%4~=3 or here>70 then pops=pops+1 if not fastpop(R(2,22),n) then break end waitstate(1,400) here=0
    else local r=R(10) if r<=6 then cyc(R(10,70),R(3,60)) elseif r<=8 then backflip() else A[R(#A)]() end waitstate(1,120) seen=seen+1 end end end log("step0 rounds %d layouts %d pops %d tries %d",rounds,seen,pops,tries) end
-- the home position after the Snooze is mostly 0x620 or 0x4b0: store only where one of them lines up with a slot, then measure it (2026-12-30: otherwise step 2 matches about 1 in 25)
STEP[1]=function() local A,ops=acts(),0 local s0=snap() local key=table.concat(lm(),",") local q=sol(lm()) local i=idx() log("step1 idx %d, %d tilts",i,#q)
  while left()>0 do back(s0) idle(R(0,30)) for k=1,200 do shake(A) ops=ops+1 if not alive() or table.concat(lm(),",")~=key or left()<=0 then break end local X=cluster()
    if X and X<0x1000 then for _,sp in ipairs(spots()) do if X==28*i-sp and #q>0 and k>12 then local c=q[R(#q)] snooze(c[1],c[2]) idle(120) local X2=alive() and cluster() local w=X2 and r32(stick()+X2+sp) or 0
      log("STEP1 try idx %d X %x spot %x want %08x got %08x ops %d t%d",i,X,sp,c[3],w,ops,os.time()-T0) if want(w) and alive() then local s1=snap() local g,hh=0,"" for t=1,4 do back(s1) idle(R(0,40)) local h=settle(A) if h then hh=hh..string.format("%x ",h) if (h+sp-24)%28==0 and (h+sp-24)//28<=i-5 then g=g+1 end end end back(s1) drop(s1) log("  aligned %d of 4: %s",g,hh) if g>=2 then N,Q,A_=0,sp,w return true end end break end end end end end drop(s0) log("step1 ops %d",ops) end
STEP[2]=function() local A,H,t,m=acts(),{},0,0 local s0=snap() while left()>0 do back(s0) idle(R(0,40)) t=t+1 local h=settle(A) if h then H[h]=(H[h] or 0)+1 local a=h+Q-24 local n=a//28 if a%28==0 and n<=idx()-1 and n>=205 and n<=253 then m=m+1 log("step2 home %x -> slot %d (idx %d) try %d t%d",h,n,idx(),t,os.time()-T0)
    if down(n+1) and cluster()==h then local p=fastpop(R(2,22),n) if p and waitstate(1,400) and alive() and live()[6]==A_ then N=n local nm=safeflags(lm()) log("STEP2 idx %d live %s safe tilts %d f%d t%d",idx(),lives(),#nm,#INPUTS,os.time()-T0) if #nm>0 then return true end end end end end
    if t%25==0 then log("step2 tries %d matches %d homes %s",t,m,top(H)) end end drop(s0) end
STEP[3]=function() local A,H,ops,hit,tr=acts(),{},0,0,0 local s0=snap() local X3=28*(N+1)-0x1158 local c=safeflags(lm()) if #c==0 then log("no safe tilt") return end log("step3 needs X %x",X3) local near={}
  while left()>0 do back(s0) idle(R(0,30)) for k=1,40 do shake(A) ops=ops+1 if not alive() or live()[6]~=A_ or left()<=0 then break end local X=cluster() if X then H[X]=(H[X] or 0)+1 end
    if X==X3 then hit=hit+1 local h=snap() for t=1,8 do back(h) idle(R(0,40)) local p=c[R(#c)] snooze(p[1],p[2]) tr=tr+1 local X1=stick() and cluster() idle(200) local X2=alive() and cluster() local b=X2 and stick()+X2+0x1158 local good=b and r32(b)==B and r32(b-4)==A_ and (r8(b-25)&0xC0)==0x40
       log("STEP3 hit %d try %d alive %s X after push %x pair %s flags %08x ops %d t%d",hit,t,tostring(X2 and true),X1 or -1,b and string.format("%08x %08x",r32(b-4),r32(b)) or "-",b and r32(b-28) or 0,ops,os.time()-T0) if good then drop(h) return true end if left()<=0 then break end end drop(h) end end
    if ops%200<2 then log("step3 ops %d hits %d top %s",ops,hit,top(H)) end end drop(s0) log("step3 ops %d hits %d top %s",ops,hit,top(H)) end
-- after step 3 the block holding [a][B] can be PINNED (jb_d6: flags 3f07887b, the pair stays at one address while the stick moves), so the heap walk misses it. Find the pair by value and track its address.
-- a crashed game stays broken even after a state load, so step 4 ends then and jb_loop.sh starts a new emulator
STEP[4]=function() local PA local walkc=cluster for x=0x140000,0x3FFFF8,4 do if r32(x)==B and r32(x-4)==A_ then PA=x end end if not PA then log("step4: no pair in memory") return end log("step4 pair at %x, walk %s",PA,tostring(walkc()))
  cluster=function() local s=stick() if not s then return end local X heapwalk(s,s+0x40000,function(a,nx,f) if not X and nx-a==0xB0 and r32(a+0x28)==B and r32(a+0x24)==A_ then X=a+0x28-0x1158-s end end) if X then return X end if r32(PA)==B and r32(PA-4)==A_ then return PA-0x1158-s end end
  local A,H,t,bad=acts(),{},0,0 local base=ST and ST:match("^c3") and ST or string.format("c3-%d-n%dq%xa%08x",SEED,N,Q,A_) local s0=snap() while left()>0 do if bad>6 then log("step4 emulator broken after %d tries, homes %s",t,top(H)) return false end back(s0) idle(R(0,40)) t=t+1 local h=settle(A) bad=h and 0 or bad+1 if h then H[h]=(H[h] or 0)+1 local b=h+0x1158 local w,m=(b//4)%7,b//28
    if w>=4 and m<=idx()-1 and m>=150 and r32(stick()+h+0x1154)==A_ then log("step4 home %x -> slot %d word %d (idx %d) t%d",h,m,w,idx(),os.time()-T0)
     if down(m) and waitstate(1,400) then local j=jumps(lm()) log("  at %d X %x live %s jump tilts %d",idx(),cluster() or -1,lives(),#j) if #j>0 then log("STEP4 idx %d live %s jump tilts %d (%d,%d -> %08x zone %d) f%d t%d",idx(),lives(),#j,j[1][1],j[1][2],j[1][3],j[1][4],#INPUTS,os.time()-T0) return true end end end end
    if t%25==0 then log("step4 tries %d homes %s",t,top(H)) end end drop(s0) end
local ok,e=xpcall(function() math.randomseed(SEED*7919) local k=0 if ST then loadcp(CH..ST..".State",ST) k=tonumber(ST:match("^c(%d)"))+1 local n,q,a=ST:match("%-n(%d+)q(%x+)a(%x+)") if n then N,Q,A_=tonumber(n),tonumber(q,16),tonumber(a,16) end end
 while k<=4 do if not STEP[k]() then break end local name=string.format("c%d-%d",k,SEED)..(k>=1 and string.format("-n%dq%xa%08x",N,Q,A_) or "") savecp(name) log("SAVED %s",name) k=k+1 end log("ended at step %d",k) end,debug.traceback) if not ok then log("ERROR %s",e) end finish()
