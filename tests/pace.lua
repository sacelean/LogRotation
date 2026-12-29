-- Ejecutar desde la raíz con lua o texlua.
local LR={}
for _,file in ipairs({"Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end

local function step(id,start,success)
    return {spellID=id,start=start,time=success or start}
end

local speeds={
    {percent=50,times={2000,4000,6000,8000},preparation=3600,prepull=-3000,origin=18000,castStart=17000,success=19000},
    {percent=75,times={1333,2667,4000,5333},preparation=2400,prepull=-2000,origin=12000,castStart=11333,success=12667},
    {percent=90,times={1111,2222,3333,4444},preparation=2000,prepull=-1667,origin=10000,castStart=9444,success=10556},
    {percent=100,times={1000,2000,3000,4000},preparation=1800,prepull=-1500,origin=9000,castStart=8500,success=9500},
    {percent=125,times={800,1600,2400,3200},preparation=1440,prepull=-1200,origin=7200,castStart=6800,success=7600},
}
local modes={"step","hybrid","chrono"}
local opener={step(1,-1800,-1500),step(2,0),step(3,8500,9500),step(4,10000)}
local prepull=assert(LR.section(opener,-60000,1000))
local inside=assert(LR.section(opener,9000,10000))
local cadence={step(1,0),step(2,1000,3000)}

for _,speed in ipairs(speeds) do
    local percent=speed.percent
    local times=speed.times
    local second=times[1]
    local a=LR.newAttempt(opener,"hybrid",1,100,"count",1000,prepull,percent)
    assert(a.countEnd==100+speed.preparation and a:elapsed(100)==-speed.preparation)
    assert(a:cast(a.countEnd+speed.prepull,1) and a:cast(a.countEnd,2))
    assert(a.done and a.data.hits==2 and a.data.abs==0 and a:elapsed(a.countEnd)==0)

    -- Un casteo puede comenzar antes del tramo. El éxito se mide desde el origen elegido.
    a=LR.newAttempt(opener,"chrono",inside.first,100,"count",100,inside,percent)
    assert(a.countEnd==100+speed.origin-speed.castStart)
    assert(a:elapsed(100)==speed.castStart and a:elapsed(a.countEnd)==speed.origin)
    assert(a:cast(a.countEnd+speed.success-speed.origin,3))
    assert(a.done and a.data.abs==0 and a.data.fromMS==9000 and a.data.toMS==10000)
    assert(opener[3].start==8500 and opener[3].time==9500 and inside.limit==3)

    a=LR.newAttempt(opener,"chrono",inside.first,100,"timeline",0,inside,percent)
    assert(a:elapsed(100)==speed.castStart and a:progress(100)==1)
    assert(a:cast(100+speed.success-speed.castStart,3) and a.data.abs==0)

    -- El primer acierto ancla al éxito; el siguiente aviso usa el inicio estimado.
    local first={step(1,500,1000),step(2,2000,3000)}
    a=LR.newAttempt(first,"hybrid",1,100,"first",0,nil,percent)
    assert(not a:elapsed(100) and not a:progress(100))
    assert(a:cast(200,1) and a:elapsed(200)==second)
    local value,index=a:progress(200)
    assert(value==0 and index==2 and a.data.rows[1].result=="anchor" and a.data.measured==0)
    local nextStart=times[2]-second
    assert(a:progress(200+nextStart/2)==.5 and a:progress(200+nextStart)==1)
    assert(a:cast(200+times[3]-second,2) and a.data.rows[2].delta==0)

    -- Los límites de evaluación se expresan en milisegundos reales.
    local edgeSteps={step(1,1000),step(2,2000),step(3,3000),step(4,4000)}
    a=LR.newAttempt(edgeSteps,"hybrid",1,0,"count",1000,nil,percent)
    assert(a.countEnd==1000)
    local deltas={-251,-250,250,251}
    for i,d in ipairs(deltas) do
        assert(a:cast(a.countEnd+times[i]+d,i))
        assert(a.data.rows[i].delta==d)
    end
    assert(a.data.early==1 and a.data.onTime==2 and a.data.late==1)
    assert(LR.saveAttempt({},a,100).metrics.timing==50)

    local pair={step(1,1000),step(2,1000)}
    a=LR.newAttempt(pair,"chrono",1,0,"count",1000,nil,percent)
    local due=a.countEnd+second
    assert(a:cast(due-251,2)==nil and not a.data.last)
    assert(a:cast(due-250,2,"second") and a:cast(due,1,"first"))
    assert(not a:cast(due,2,"second") and a:tick(due+1000))
    assert(a.done and a.data.rows[1].delta==0 and a.data.rows[2].delta==-250 and a.data.onTime==2)
    assert(LR.saveAttempt({},a,100).metrics.streak==2)

    a=LR.newAttempt(pair,"chrono",1,0,"count",1000,nil,percent)
    assert(not a:tick(due+250), "El reloj debe conservar el paso en el límite inclusivo de +250 ms")
    assert(a:cast(due+250,2) and a:cast(due+250,1))
    assert(a.data.rows[1].delta==250 and a.data.rows[2].delta==250 and a.data.onTime==2)
    a=LR.newAttempt(pair,"chrono",1,0,"count",1000,nil,percent)
    assert(a:tick(due+251) and a.data.rows[1].result=="miss")

    local single={step(1,1000,3000)}
    a=LR.newAttempt(single,"chrono",1,0,"count",1000,nil,percent)
    due=a.countEnd+second
    assert(not a:unavailable(due-251) and not a.data.last)
    assert(a:unavailable(due-250) and a.pos==1 and not a.data.rows[1])
    assert(not a:tick(a.countEnd+times[3]+999))
    assert(a:tick(a.countEnd+times[3]+1000))
    local d=LR.saveAttempt({},a,100)
    assert(d.rows[1].result=="unknown" and d.metrics.unknown==1 and d.metrics.evaluable==0)
    assert(d.skipped==0 and d.missing==0 and #d.errors==0 and not d.metrics.score)

    a=LR.newAttempt(single,"chrono",1,0,"count",1000,nil,percent)
    assert(a:unavailable(a.countEnd+second) and a:cast(a.countEnd+times[3],1))
    assert(a.data.rows[1].delta==0 and LR.saveAttempt({},a,100).metrics.unknown==0)
end

for _,mode in ipairs(modes) do
    -- Pausar durante la cuenta y sobre el siguiente paso sin resolver.
    local a=LR.newAttempt(cadence,mode,1,100,"count",1000,nil,50)
    assert(a:pause(500) and a:elapsed(900)==-600 and not a:pause(900))
    assert(a:resume(1500) and a.countEnd==2100 and a:elapsed(1500)==-600 and not a:resume(1700))
    assert(a:cast(2100,1))
    local value,index=a:progress(2100)
    if mode=="step" then
        assert(value==nil and index==nil)
    else
        assert(value==0 and index==2 and a:progress(2600)==.25)
    end
    local pos=a.pos
    assert(a:pause(2600) and a:elapsed(12600)==500)
    assert(not a:cast(12600,2,"during-pause") and not a:tick(12600))
    assert(not a:unavailable(12600))
    a:skip()
    a:wrong(12600,2,3)
    assert(a.pos==pos and not a.done and a.data.hits==1 and not a.data.rows[2] and #a.data.errors==0)
    if mode~="step" then assert(a:progress(12600)==.25) end
    assert(a:resume(12600) and a:elapsed(12600)==500)
    if mode~="step" then assert(a:progress(13100)==.5 and a:progress(14100)==1) end
    assert(a:cast(18100,2,"during-pause"))
    assert(a.done and a.data.abs==0 and a.data.onTime==2 and not a:pause(18101))

    -- El inicio automático conserva el reloj del pull y el ritmo del registro.
    a=LR.newAttempt(cadence,mode,1,100,"pull",1000,nil,50)
    assert(a.data.speed==100 and not a.countEnd and not a:pause(100))
    assert(a:cast(100,1) and a:elapsed(1100)==1000)
    assert(a:cast(3100,2) and a.done and a.data.abs==0)
end

-- Antes del primer acierto no hay reloj que descongelar. La pausa tampoco cuenta como tiempo del error.
local a=LR.newAttempt(cadence,"hybrid",1,100,"first",0,nil,75)
assert(a:pause(200) and not a:elapsed(500))
assert(a:resume(1200) and not a:elapsed(1200))
local ok,expected=a:cast(1250,2)
assert(ok==false and expected==1)
a:wrong(1250,expected,2)
assert(a.data.errors[1].at==150)
assert(a:cast(1300,1) and a:elapsed(1300)==0 and a.data.rows[1].result=="anchor")

-- El historial anterior equivale al 100 %. Buscar referencias del mismo ritmo sin migrar filas.
local history={}
local function save(speed,delay)
    local attempt=LR.newAttempt(cadence,"hybrid",1,0,"count",1000,nil,speed)
    assert(attempt:cast(1000+delay,1))
    return LR.saveAttempt(history,attempt,delay)
end
local legacy=save(100,100)
legacy.speed=nil
history.attempts=nil
history.latest=legacy
local fast=save(100,50)
local half=save(50,150)
local moderate=save(75,150)
local retry=save(50,50)
local list=LR.attempts(history)
assert(list[5]==legacy and not legacy.speed)
assert(LR.previousAttempt(list,1)==half and LR.previousAttempt(list,2)==nil)
assert(LR.previousAttempt(list,3)==nil and LR.previousAttempt(list,4)==legacy)
assert(LR.compare(retry,half)==-100 and LR.compare(fast,legacy)==-50)
assert(not LR.compare(retry,moderate) and not LR.compare(retry,fast) and not LR.compare(retry,legacy))

print("OK: ritmo, preparación, pausa, progreso, simultáneos, ocultos e historial")
