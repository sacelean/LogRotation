-- RF-05. Las posiciones siempre corresponden a la secuencia ya filtrada.
local LR={}
for _,file in ipairs({"Filters","Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local function sequence(ids)
    local result={}
    for i,id in ipairs(ids) do
        local t=(i-1)*1000
        result[i]={spellID=id,start=t,time=t}
    end
    return result
end
local steps=sequence({11,22,33,44,55,66,77,88,99,110,121,132})
local function attempt(mode,clock,enabled,events,part,speed)
    return LR.newAttempt(events or steps,mode,part and part.first or 1,0,clock,3000,part,speed,enabled and 5)
end

-- Sin activación explícita, un lanzamiento posterior sigue siendo un error.
for _,mode in ipairs({"hybrid","step"}) do
    local a=attempt(mode,"first")
    local ok,expected=a:cast(0,44,"a")
    assert(ok==false and expected==11 and a.pos==1 and not a.data.last)
    a:wrong(0,expected,44)
    assert(a:cast(100,11,"b") and a.data.rows[1].wrong and a.data.missing==0)
    assert(a:cast(1100,22,"c") and a.data.rows[2].delta==0)
    assert(LR.saveAttempt({},a,100).metrics.score==70)
    -- El inicio automático conserva el orden incluso al solicitar recuperación.
    for _,clock in ipairs({"pull","raid"}) do
        a=attempt(mode,clock,true,nil,nil,50)
        assert(a.data.speed==100 and not a.recoveryRange)
        assert(a:cast(100,44,clock)==false and a.pos==1 and a.data.missing==0)
        assert(not a.data.recoveries and a.zero==(clock=="raid" and 3000 or 0))
    end
end

-- En cronológico, solo el reloj puede vencer pasos.
local timed=attempt("chrono","timeline",true)
assert(timed:cast(0,44,"futuro")==false and timed.pos==1 and timed.data.missing==0)
assert(timed:tick(3000) and timed.pos==4 and timed.data.missing==3)
assert(timed:cast(3000,44) and timed.data.rows[4].delta==0)

-- La coincidencia actual gana siempre, aunque la habilidad se repita más tarde.
for _,mode in ipairs({"hybrid","step"}) do
    local repeated=sequence({11,22,11,33,44})
    local a=attempt(mode,"first",true,repeated)
    assert(a:cast(100,11,"a") and a.pos==2 and a.data.hits==1)
    assert(not a:cast(101,11,"a") and a.pos==2)
    assert(a:pause(110))
    assert(not a:cast(210,33,"pausa") and not a:cast(310,44,"pausa2"))
    assert(a.pos==2 and a.data.missing==0 and a:resume(410))
    assert(a:cast(1400,22,"b") and a.data.rows[2].delta==0)
    assert(a:cast(2400,11,"c") and a.data.rows[3].delta==0)
    assert(a.data.hits==3 and a.data.missing==0)
end

-- Nada posterior al tramo puede resolverlo, aunque figure en la rotación.
local part=assert(LR.section(steps,2000,5000))
local limited=attempt("hybrid","first",true,steps,part)
assert(limited:cast(0,66,"fuera")==false and limited.pos==3 and not limited.data.last)
assert(limited:cast(100,33) and limited.data.rows[3].result=="anchor")
assert(limited:cast(1100,44) and limited:cast(2100,55) and limited.done)
assert(not limited:cast(3100,66) and not limited.data.rows[6])

-- Un acierto posterior mantiene el cero del prepull y su desfase real. Las
-- omisiones bajan la precisión sin añadir mediciones ficticias al informe.
for _,mode in ipairs({"step","hybrid"}) do
    local a=attempt(mode,"count",true,nil,nil,50)
    assert(a:cast(3000,11,"inicio"))
    local zero=a.zero
    assert(a:cast(9200,44,"salida") and a:cast(11000,55,"continuacion"))
    assert(a.zero==zero and a.pos==6 and a.data.hits==3)
    assert(a.data.rows[2].result=="miss" and a.data.rows[3].result=="miss")
    assert(a.data.rows[4].recovered and a.data.rows[4].delta==200)
    assert(a.data.rows[5].delta==0 and a.data.measured==3 and a.data.abs==200)
    local d=LR.saveAttempt({},a,100)
    assert(d.recoveries==1 and d.missing==2 and d.skipped==0 and #d.errors==0)
    assert(d.metrics.streak==2 and d.metrics.firstTry==3 and d.metrics.score==76)
    assert(not d.complete and d.last==5 and not d.rows[6])
end

-- La información oculta no se transforma en un fallo cuando se retoma la
-- secuencia. Tampoco se reasigna al siguiente paso ni se borra un error previo.
local a=attempt("hybrid","first",true)
assert(a:unavailable(50) and not a.data.recoveries)
assert(a:cast(100,33,"vista") and a:cast(1100,44,"siguiente"))
local h={}
local d=LR.saveAttempt(h,a,10)
assert(d.rows[1].result=="unknown" and d.rows[2].result=="miss")
assert(d.rows[3].result=="anchor" and d.rows[3].recovered)
assert(d.rows[4].delta==0 and d.metrics.unknown==1 and d.missing==1)
assert(d.measured==1 and d.metrics.score==80)
local b=attempt("hybrid","first",true)
local ok,expected=b:cast(0,999)
assert(ok==false and expected==11)
b:wrong(0,expected,999)
assert(b:cast(100,33,"vista") and b:cast(1200,44,"siguiente"))
local other=LR.saveAttempt(h,b,20)
assert(other.rows[1].wrong and other.rows[1].result=="miss" and #other.errors==1)
assert(other.rows[3].recovered and not other.rows[3].wrong and other.metrics.score==70)
assert(LR.previousAttempt(h.attempts,1)==d)
local diff,n=LR.compare(other,d)
assert(diff==100 and n==1 and d.metrics.score==80)

-- Coincidencias en el último puesto permitido, justo después y repetidas.
for _,mode in ipairs({"step","hybrid"}) do
    local x=attempt(mode,"count",true)
    local limit=x.recoveryRange
    assert(x:cast(3000,steps[limit+2].spellID,"fuera")==false and x.pos==1 and not x.data.last)
    assert(x:cast(3000+limit*1000,steps[limit+1].spellID,"limite"))
    assert(x.data.rows[limit+1].delta==0 and x.pos==limit+2 and x.data.missing==limit)
    local y=attempt(mode,"first",true,sequence({1,2,3,2}))
    local hit,wanted,index,ambiguous=y:cast(100,2,"doble")
    assert(hit==false and wanted==1 and not index and ambiguous and y.pos==1 and not y.data.last)
    y:wrong(100,wanted,2)
    y:skip()
    assert(y:cast(300,2,"correcto") and y.pos==3 and y.data.skipped==1)
    assert(not y.data.recoveries and y.data.missing==0)
end

-- Un éxito sin identificador de lanzamiento puede repetirse. No usarlo para
-- omitir habilidades, aunque su ID de hechizo esté disponible.
local noGuid=attempt("hybrid","first",true,sequence({101,202,101}))
assert(noGuid:cast(100,101))
assert(noGuid:cast(101,101)==false and noGuid.pos==2 and not noGuid.done)
assert(noGuid.data.hits==1 and noGuid.data.missing==0 and not noGuid.data.recoveries)

-- El mismo ID fuera del intervalo no hace ambigua la coincidencia interior.
local repeated=sequence({1,2,3,4,3})
local slice=assert(LR.section(repeated,1000,3000))
local endStep=attempt("step","first",true,repeated,slice)
assert(endStep:cast(100,3,"ultimo") and endStep.done and endStep.data.recoveries==1)
assert(endStep.data.rows[2].result=="miss" and endStep.data.rows[3].recovered)
assert(not endStep.data.rows[4] and not endStep:cast(101,3,"ultimo"))
-- Una exclusión avanzada elimina todas las apariciones del ID. No deben
-- aparecer como omisiones ni mezclarse con los intentos del filtro básico.
local profile={mode="hybrid",filter=4,history={}}
local rules=LR.filterDraft()
rules.spells[22]=false
local filtered,_,_,selection=LR.filterSteps(steps,profile.filter,rules)
local run=attempt("hybrid","first",true,filtered)
assert(run:cast(0,11,"inicial"))
assert(run:cast(3000,44,"recuperado"))
local history=LR.filterHistory(profile,selection,true)
run.data.selection=history.selection
local result=LR.saveAttempt(history,run,42)
assert(result.missing==1 and result.rows[2].result=="miss")
assert(result.rows[3].recovered and result.rows[3].delta==0 and result.recoveries==1)
assert(LR.filterHistory(profile,selection).attempts[1]==result)
assert(not LR.filterHistory(profile,"") and not LR.compatible(result,attempt("hybrid","first").data))
print("OK: recuperación, ambigüedad, tramos, historial, reloj y datos ocultos")
