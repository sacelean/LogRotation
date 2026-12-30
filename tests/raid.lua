-- Ejecutar desde la raíz con lua o texlua.
local LR={}
for _,file in ipairs({"Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end

local function step(id,start,success)
    return {spellID=id,start=start,time=success}
end

local opener={
    step(1,-4000,-3000),
    step(2,-3500,-1250),
    step(3,0,0),
    step(4,1000,2000),
    step(5,4000,4000),
}
local original={}
for i,entry in ipairs(opener) do
    original[i]={row=entry,spellID=entry.spellID,start=entry.start,time=entry.time}
end

assert(LR.raidStart(opener,3)==1, "El éxito en el límite del prepull debe incluirse")
local first,lead=LR.raidStart(opener,1.2496)
assert(first==2 and lead==1250, "El primer paso se elige por éxito, aunque su inicio ya haya pasado")
assert(LR.raidStart(opener,1.2494)==3, "Un éxito anterior al límite redondeado debe quedar fuera")
assert(not LR.raidStart({opener[1]},1.25) and not LR.raidStart({},1.25))
assert(not LR.raidStart(opener,nil))
for _,invalid in ipairs({false,{},"1.25",0,-1,0.0004,math.huge,-math.huge,0/0,1e308}) do
    assert(not LR.raidStart(opener,invalid), "La cuenta inválida debe descartarse")
end

local started=10000
local zero=11250
for _,mode in ipairs({"step","hybrid","chrono"}) do
    local attempt=LR.newAttempt(opener,mode,first,started,"raid",lead,nil,50)
    assert(attempt.zero==zero and attempt.data.leadSeconds==1.25 and not attempt.countEnd)
    assert(attempt:elapsed(started)==-1250 and attempt:elapsed(zero)==0)
    assert(attempt.data.speed==100)
    assert(not attempt:pause(started) and not attempt:resume(zero))
    assert(attempt:elapsed(started+250)==-1000 and attempt:elapsed(zero+1000)==1000)

    assert(attempt:cast(started,2), "El éxito de prepull debe poder registrarse desde el inicio")
    assert(attempt.data.rows[2].result=="hit" and attempt.data.rows[2].delta==0)
    assert(attempt:cast(zero,3))
    assert(attempt:cast(zero+2000-251,4))
    assert(attempt:cast(zero+4000+250,5))
    assert(attempt.done and not attempt.data.rows[1])
    assert(attempt.data.rows[3].delta==0 and attempt.data.rows[4].delta==-251 and attempt.data.rows[5].delta==250)
    assert(attempt:elapsed(zero)==0 and not attempt:pause(zero))

    local result=LR.saveAttempt({},attempt,1)
    assert(result.first==2 and result.complete and result.hits==4 and result.measured==4)
    assert(result.early==1 and result.onTime==3 and result.late==0 and result.missing==0)
    assert(result.metrics.evaluable==4 and result.metrics.streak==4)
    assert(result.metrics.accuracy==100 and result.metrics.timing==75 and result.metrics.score==90)
end

local margin={step(1,0,0),step(2,1000,2000),step(3,3000,3000),step(4,4000,4000)}
local attempt=LR.newAttempt(margin,"chrono",1,started,"raid",lead,nil,50)
assert(attempt:cast(zero-251,1)==nil and not attempt.data.last)
assert(attempt:cast(zero-250,1))
assert(attempt:cast(zero+1750,2))
assert(attempt:cast(zero+3250,3))
assert(attempt:cast(zero+4251,4))
assert(attempt.data.onTime==3 and attempt.data.late==1 and attempt.data.early==0)
assert(attempt.data.rows[1].delta==-250 and attempt.data.rows[2].delta==-250)
assert(attempt.data.rows[3].delta==250 and attempt.data.rows[4].delta==251)

local history={}
local function save(clock,seconds,delay)
    local index,leadMS=LR.raidStart(opener,seconds)
    local entry=LR.newAttempt(opener,"hybrid",index,started,clock,leadMS,nil,100)
    local castTime=math.max(started,entry.zero+opener[index].time+delay)
    assert(entry:cast(castTime,opener[index].spellID))
    return LR.saveAttempt(history,entry,1)
end

local previousRaid=save("raid",1.25,200)
local differentStart=save("raid",3,100)
local localCountdown=save("count",1.25,0)
local automaticPull=save("pull",1.25,0)
local currentRaid=save("raid",2,50)
assert(LR.previousAttempt(LR.attempts(history),1)==previousRaid)
assert(not LR.compare(currentRaid,differentStart) and not LR.compare(currentRaid,localCountdown))
assert(not LR.compare(currentRaid,automaticPull))
local difference,compared=LR.compare(currentRaid,previousRaid)
assert(difference==-150 and compared==1)

assert(#opener==#original)
for i,entry in ipairs(original) do
    assert(opener[i]==entry.row and opener[i].spellID==entry.spellID)
    assert(opener[i].start==entry.start and opener[i].time==entry.time)
end

print("OK: reloj de banda, prepull, margen real e historial")
