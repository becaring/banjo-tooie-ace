-- jb_full4: full.lua with FOUR PADS CONNECTED (P2 neutral, P3 = DU+CR stick -26,-48 = 0801E6D0, P4 neutral; released after the file pick), stops at ck-solo-pad. Joypad only.
-- One continuous session from POWER-ON (completed save file). No savestate is loaded. Records every input frame -> full-route.txt, compares RAM hashes with the original chain.
for _,f in ipairs{"lib","pimlib","nav"} do dofile((os.getenv("TOOIE_ROOT") or ".").."/research/claude/"..f..".lua") end QUIET=true dofile((os.getenv("TOOIE_ROOT") or ".").."/research/claude/cp4common.lua")
PADS={[2]={b={},x=0,y=0},[3]={b={"DU","CR"},x=-26,y=-48},[4]={b={},x=0,y=0}} OUT=OUT.."jb/p4/"
function H() return memory.hash_region(0,0x400000,"RDRAM"):sub(1,16) end
function play(file) for l in io.lines(file) do local b,x,y=l:match("^([^,]*),(-?%d+),(-?%d+)"); local t={} for c in b:gmatch(".") do t[({A="A",B="B",Z="Z",r="CR",l="CL",u="CU",d="CD",R="R",L="L",S="S"})[c]]=true end step(t,tonumber(x),tonumber(y)) end end
local E={["jv-silo"]="4EC2E51E92C97B66",["quag-arrive"]="1849AE2CC807C157",["quag-shock"]="50FD1AD4B5BDECA3",["door-arrive"]="CD22381E19AE388D",["ck-low"]="3547CD35C8B743CA",["ck-pads"]="E954BEC63CBB8CFF",["ck-split"]="30033A3D74D68CC2",["ck-solo-pad"]="71C5DD57D6E87382",bounce4="F91C33AF415B8591",["hit-13-1"]="4056B9D924055A84",["k20-pad"]="4727A27FA1E8D78F",gameplay="267E120C770AAD34"}
main("full4",function()
local function ck(n) local h=H(); log("%-12s frame %d map %x %s %s",n,#INPUTS,mapid(),h,h==E[n] and "IDENTICAL" or "differs"); savestate.save(OUT.."full4-"..n..".State",true) end
log("start framecount %d",emu.framecount())
for f=1,3600 do local p=false for t=1300,3400,300 do if f>=t and f<=t+2 then p=true end end step({S=p}) end
for f=1,900 do step({A=f>=30 and f<=33}) end padlog("latched") PADS={} idle(30) padlog("released") ck("gameplay")
idle(10); walk(-6706,3702,{r=25,max=2500}); idle(200); ck("jv-silo")
idle(95); for i=1,5 do idle(3,{},0,-80); idle(25) end for t=1,3 do idle(4,{A=true}); idle(40) end
for i=1,900 do step(); if mapid()~=0x142 and active() and cur()==1 then break end end idle(200); ck("quag-arrive")
idle(10); for _,w in ipairs{{-1800,500},{-3400,1100},{-3831,1250}} do walk(w[1],w[2],{r=40,max=700}) end idle(30); ck("quag-shock")
local m=mapid(); for i=1,1200 do if mapid()~=m then break end local sx,sy=0,0 local a,b,c=pos()
 if active() and (cur()==0x22 or cur()==0x2f) and b>420 then sx,sy=stickto(-4249,1115,80) elseif b and i>126 and cur()~=0x22 and cur()~=0x2f and b>300 then sx,sy=0,80 end
 if active() and (cur()==0x22 or cur()==0x2f) and dist(-4249,1115)<25 then sx,sy=0,0 end step({A=i<170},sx,sy) end idle(600); ck("door-arrive")
idle(10); walk(0,3951,{r=60,max=500}); idle(60); ck("ck-low")
idle(5); for _,d in ipairs{0,9,2,15,13,13,12,10,6,7,6} do local g=d*math.pi/8 for i=1,24 do local px,py,pz=pos(); local sx,sy=stickto(px+1000*math.cos(g),pz+1000*math.sin(g),80); step({},sx,sy) end for i=1,4 do step() end end ck("ck-pads")
idle(30); walk(-125,3950,{r=20,max=200}); idle(30); idle(4,{A=true}); idle(200); ck("ck-split")
idle(200); walk(0,3630,{r=25,max=300}); idle(60); idle(4,{B=true}); idle(120); ck("ck-solo-pad")
log("%s pos %.0f %.0f %.0f state %x",winstr(),(function() local x,y,z=pos() return x,y,z,cur() end)()) saveinputs("full4-route.txt")
end)
