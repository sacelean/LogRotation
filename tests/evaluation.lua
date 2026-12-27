-- Ejecutar desde la raíz con lua o texlua.
local LR={}
for _,file in ipairs({"Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local steps={}
for i=1,6 do
    steps[i]={time=(i-1)*1000,start=(i-1)*1000,spellID=i}
end
local function new(mode,clock,first)
    return LR.newAttempt(steps,mode or "hybrid",first or 1,0,clock or "pull",3000)
end
local function save(a,h,t)
    return LR.saveAttempt(h or {},a,t or 1000)
end
local function wrong(a,t,id)
    local ok,expected=a:cast(t,id)
    assert(ok==false)
    a:wrong(t,expected,id)
end

-- Repetir errores en un paso no multiplica la penalización ni pierde el acierto.
local function sample()
    local a=new()
    assert(a:cast(0,1))
    wrong(a,450,3)
    wrong(a,750,4)
    assert(a:cast(1250,2))
    assert(a:cast(1750,3))
    assert(a:cast(3251,4))
    a:skip()
    assert(a:cast(5000,6))
    return save(a)
end
local d=sample()
assert(d.complete and #d.errors==2 and d.errors[1].expected==2 and d.errors[2].actual==4)
assert(d.rows[2].wrong and d.rows[2].delta==250 and d.hits==5 and d.skipped==1)
assert(d.metrics.evaluable==6 and d.metrics.firstTry==4 and d.metrics.streak==2)
assert(d.metrics.timing==80 and d.metrics.score==72 and sample().metrics.score==72)
assert(d.early==0 and d.onTime==4 and d.late==1)

-- Un intento vacío no expulsa ningún informe. Los parciales excluyen la cola futura.
local h={}
assert(not save(new(),h) and not h.attempts)
local a=new("step","first")
wrong(a,150,3)
d=save(a)
assert(not d.complete and d.last==1 and d.rows[1].result=="wrong")
assert(d.metrics.evaluable==1 and d.metrics.accuracy==0 and not d.metrics.score)
a=new("step","first")
a:cast(500,1)
d=save(a)
assert(d.hits==1 and d.measured==0 and d.metrics.firstTry==1 and not d.metrics.score)
a=new("hybrid","count")
a:cast(3000,1)
a:cast(4400,2)
d=save(a)
assert(not d.complete and d.measured==2 and d.metrics.evaluable==2 and d.metrics.score==80)

-- Un dato oculto no mueve la cola ni genera por sí mismo un error, salto u omisión.
a=new()
a:unavailable(20)
assert(a.pos==1 and not a.data.rows[1])
d=save(a)
assert(d.metrics.unknown==1 and d.metrics.evaluable==0 and not d.metrics.accuracy)
assert(d.skipped==0 and d.missing==0 and #d.errors==0 and not d.metrics.score)
a=new("chrono","count")
assert(not a:unavailable(500))
a:tick(4050)
assert(a.data.missing==1 and a.data.rows[1].result=="miss")
a=new("chrono")
a:unavailable(0)
a:tick(1001)
assert(a:cast(1002,2))
a:unavailable(1010) -- ya hay un acierto registrado
a:tick(3050)
d=save(a)
assert(d.rows[1].result=="unknown" and d.rows[2].result=="hit" and d.rows[3].result=="miss")
assert(d.missing==1 and d.metrics.unknown==1 and d.metrics.evaluable==2 and d.metrics.score==70)
a=new()
a:unavailable(0)
assert(a:cast(50,1))
assert(save(a).metrics.score==100)

-- Simultáneos en cronológico: no puntuar huecos o contaminar el segundo paso.
local pair={steps[1],{spellID=2,time=0,start=0}}
a=LR.newAttempt(pair,"chrono",1,0,"pull")
wrong(a,0,3)
assert(a:cast(10,2))
assert(a:cast(20,1))
a:tick(2000)
d=save(a)
assert(d.complete and d.metrics.firstTry==1 and d.rows[1].wrong and not d.rows[2].wrong)
a=LR.newAttempt(pair,"chrono",1,0,"pull")
assert(a:cast(0,2))
d=save(a)
assert(d.last==2 and d.metrics.evaluable==1 and d.metrics.score==100)

-- Conservación de referencias antiguas y límite de diez entradas nuevas.
local function legacy(clock)
    local p=new("hybrid",clock)
    p:cast(350,1)
    p.data.errors=nil
    return p.data
end
local latest,prior,other=legacy("pull"),legacy("pull"),legacy("first")
h={latest=latest,previous=prior,other={first=other}}
assert(LR.previousAttempt(LR.attempts(h),1)==prior)
for i=1,11 do
    local p=new()
    p:cast(100,1)
    save(p,h,i)
end
local list=LR.attempts(h)
assert(#list==13 and #h.attempts==10 and list[1].endedAt==11 and list[10].endedAt==2)
assert(h.latest==latest and h.previous==prior and h.other.first==other)
assert(list[11]==latest and list[12]==prior and list[13]==other and not latest.metrics)
local diff,n=LR.compare(list[10],LR.previousAttempt(list,10))
assert(diff==-250 and n==1)

-- Se ignoran intentos con distinto reloj, inicio o modo y pasos no medidos en común.
local function partial(mode,clock,first)
    local p=new(mode,clock,first)
    p:cast(steps[first].time,first)
    return save(p)
end
list={partial("hybrid","pull",1),partial("hybrid","first",1),partial("hybrid","pull",2),
      partial("step","pull",1),latest}
assert(LR.previousAttempt(list,1)==latest and not LR.previousAttempt(list,2))
assert(not LR.compare(list[1],list[2]) and not LR.compare(list[1],list[3]))
a=new()
a:skip()
a:cast(950,2)
assert(not LR.compare(list[1],save(a)))
print("OK: puntuación, rachas, parciales, simultáneos, historial y comparación")
