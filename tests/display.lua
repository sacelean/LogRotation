-- Ejecutar desde la raíz con "lua tests/display.lua" o "texlua tests/display.lua".
local LR={}
for _,file in ipairs({"Practice","Display"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end

local function step(id,t,cast)
    return {spellID=id,time=t,start=t-(cast or 0)}
end
local steps={step(1,0),step(2,2000,1000),step(3,3000)}
local a=LR.newAttempt(steps,"hybrid",1,100,"first")
assert(a:progress(100)==nil)
local ok,expected=a:cast(150,2,"wrong")
assert(ok==false and expected==1 and a.pos==1)
assert(a:cast(200,1,"first"))
assert(a:cast(200,1,"first")==nil)
assert(a:progress(200)==0)
assert(a:progress(700)==.5)
assert(a:progress(700)==.5)
assert(a:progress(1200)==1)
assert(a:progress(1700)==1)
assert(a:cast(2100,2,"second"))
assert(a:progress(2100)==0)
assert(a:progress(2650)==.5)
assert(a:cast(3200,3,"third"))
assert(a.done and a:progress(3200)==nil)

local pre=LR.newAttempt(steps,"hybrid",1,1000,"count",5000)
assert(pre:progress(1000)==0 and pre:progress(3500)==.5)
pre:skip()
assert(pre:progress(3500)==0 and pre:progress(7000)==1)
local chrono=LR.newAttempt(steps,"chrono",1,0,"pull")
assert(chrono:cast(0,1,"a"))
local value,index=chrono:progress(0)
assert(index==2 and value==0)
assert(chrono:progress(500)==.5)
assert(chrono:tick(1000) and chrono:progress(1000)==1)
local seq=LR.newAttempt(steps,"step",1,0,"pull")
assert(seq:progress(300)==nil)
local opts=LR.displayOptions({count=0,size=100,opacity=-1,vertical="bad"})
assert(opts.count==3 and opts.size==3 and LR.displayAlpha(opts)==1 and not opts.vertical)
local played={}
SOUNDKIT={IG_MAINMENU_OPTION_CHECKBOX_ON=10,UI_BNET_TOAST=20}
function PlaySound(id,channel)
    assert(channel=="SFX")
    played[#played+1]=id
end
LR.playCue(opts,false)
LR.playCue(opts,true)
assert(#played==0)
opts.success=true
LR.playCue(opts,false)
LR.playCue(opts,true)
assert(#played==1 and played[1]==10)
opts.error,opts.success=true,false
LR.playCue(opts,false)
LR.playCue(opts,true)
assert(#played==2 and played[2]==20)
print("OK: avisos, progreso y preferencias de LogRotation")
