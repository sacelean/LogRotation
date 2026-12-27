local _,LR=...
local limit=10

-- Al cerrar, recorrer en orden de referencia, incluso con lanzamientos simultáneos.
-- Un error corregido conserva el acierto y el tiempo, pero rompe la racha.
local function evaluate(d)
    local m={evaluable=0,firstTry=0,streak=0,unknown=0}
    local streak=0
    for i=d.first,d.last do
        local r=d.rows[i]
        if r and r.result=="unknown" then
            m.unknown=m.unknown+1
        elseif r then
            m.evaluable=m.evaluable+1
            if not r.wrong and (r.result=="hit" or r.result=="anchor") then
                m.firstTry=m.firstTry+1
                streak=streak+1
                m.streak=math.max(m.streak,streak)
            else
                streak=0
            end
        end
    end
    if m.evaluable>0 then m.accuracy=100*m.firstTry/m.evaluable end
    if d.measured>0 then m.timing=100*d.onTime/d.measured end
    if m.accuracy and m.timing then
        -- Combinar las fracciones antes de redondear para conservar los empates.
        local points=60*m.firstTry*d.measured+40*d.onTime*m.evaluable
        m.score=math.floor(points/(m.evaluable*d.measured)+0.5)
    end
    return m
end

function LR.saveAttempt(h,attempt,endedAt)
    local d=attempt.data
    if not d.last then return end
    attempt:finalizePending()
    d.complete=attempt.done or false
    d.endedAt=endedAt
    d.metrics=evaluate(d)
    h.attempts=h.attempts or {}
    table.insert(h.attempts,1,d)
    if #h.attempts>limit then table.remove(h.attempts) end
    return d
end

-- Vista temporal. Las referencias de 0.4.2 se conservan sin migrar ni copiar filas.
function LR.attempts(h)
    local list={}
    if not h then return list end
    for i,d in ipairs(h.attempts or {}) do list[i]=d end
    if h.latest then list[#list+1]=h.latest end
    if h.previous then list[#list+1]=h.previous end
    if h.other then
        for _,clock in ipairs({"first","count","pull","timeline"}) do
            local d=h.other[clock]
            if d then list[#list+1]=d end
        end
    end
    return list
end

function LR.previousAttempt(list,index)
    local a=list[index]
    for i=index+1,#list do
        local b=list[i]
        if a.mode==b.mode and a.clock==b.clock and a.first==b.first then return b end
    end
end
