local _, LR = ...
-- Los tiempos del LR1 son los de éxito del lanzamiento. El inicio estimado
-- sirve para avisar al jugador, nunca para puntuar un hechizo con casteo.
local P = {}
P.__index = P
-- Los tiempos del LR1 están ordenados por éxito del lanzamiento, no por el
-- inicio estimado. Mantener los índices de la rotación filtrada para el informe.
function LR.section(steps,fromMS,toMS)
    if type(fromMS)~="number" or type(toMS)~="number" or fromMS%1~=0 or toMS%1~=0
        or fromMS < -60000 or toMS>86401000 or fromMS>=toMS then
        return nil,"El inicio debe ser anterior al final. Usa segundos entre -60 y 86401."
    end
    local first,last
    local ids={}
    for i,e in ipairs(steps) do
        if e.time>=toMS then break end
        if e.time>=fromMS then
            first=first or i
            last=i
            ids[e.spellID]=true
        end
    end
    if not first then return nil,"No hay pasos en ese tramo con el filtro actual." end
    local preset
    if fromMS==-60000 and (toMS==30000 or toMS==60000 or toMS==90000) then preset=toMS/1000 end
    return {fromMS=fromMS,toMS=toMS,first=first,limit=last,ids=ids,preset=preset}
end

function LR.seconds(ms)
    return (string.format("%.3f",ms/1000):gsub("0+$",""):gsub("[.,]$",""))
end
function LR.parseSeconds(value)
    local number=value:match("^%s*(%-?%d+[.,]?%d?%d?%d?)%s*$")
    local seconds=number and tonumber((number:gsub(",",".")))
    if seconds then return math.floor(seconds*1000+.5) end
end
function LR.sectionText(s)
    if not s or not s.toMS then return "Rotación completa" end
    if s.fromMS==-60000 and s.toMS>0 then return "Prepull + "..LR.seconds(s.toMS).." s" end
    return LR.seconds(s.fromMS).."–"..LR.seconds(s.toMS).." s"
end

function LR.compatible(a,b)
    return a and b and a.clock==b.clock and a.mode==b.mode and a.first==b.first
        and a.fromMS==b.fromMS and a.toMS==b.toMS and a.limit==b.limit
end

function LR.newAttempt(steps, mode, start, now, clock, lead, section)
    local self = setmetatable({
        steps=steps, section=section, limit=section and section.limit or #steps,
        mode=mode, pos=start, clock=clock, seen={}, started=now,
        data={first=start, mode=mode, clock=clock, rows={}, errors={}, hits=0, measured=0,
              skipped=0, missing=0, early=0, late=0, onTime=0, abs=0, sum=0},
    },P)
    if section then
        self.data.fromMS,self.data.toMS,self.data.limit=section.fromMS,section.toMS,section.limit
        self.data.offset=section.first-1
    end
    if clock=="pull" then self.zero=now
    elseif clock=="count" then
        -- En un tramo interior la cuenta llega al inicio elegido. Si abarca
        -- el pull, conserva el cero del combate y las acciones negativas.
        local origin=0
        if section and (section.fromMS>0 or section.toMS<=0) then origin=section.fromMS end
        self.countEnd=now+math.max(lead,origin-steps[start].start)
        self.zero=self.countEnd-origin
    elseif clock=="timeline" then self.zero=now-steps[start].start end
    return self
end
function P:elapsed(now)
    if self.zero then return now-self.zero end
end
-- Los avisos ya filtrados no resuelven el paso: aún puede llegar un acierto.
function P:wrong(now,expected,actual)
    local d=self.data
    local errors=d.errors
    errors[#errors+1]={step=self.pos,expected=expected,actual=actual,at=now-self.started}
    self.wrongAt=self.pos
    d.last=math.max(self.pos,d.last or 0)
end

-- No inferir el ID de un lanzamiento oculto ni mover la cola. Si el paso
-- queda sin confirmar, distinguirlo de una omisión o un salto voluntario.
function P:unavailable(now)
    self:tick(now)
    if self.done or self.data.rows[self.pos] then return end
    if self.mode=="chrono" and self:elapsed(now)<self.steps[self.pos].start-250 then return end
    self.hiddenAt=self.pos
    self.data.last=math.max(self.pos,self.data.last or 0)
    return true
end

function P:finalizePending()
    if self.done or self.data.rows[self.pos] then return end
    if self.hiddenAt==self.pos then self:record("unknown")
    elseif self.wrongAt==self.pos then self:record("wrong") end
end

function P:record(result, delta)
    local d=self.data
    if self.hiddenAt==self.pos and (result=="miss" or result=="skip") then result="unknown" end
    local row={result=result,delta=delta}
    if self.wrongAt==self.pos then row.wrong=true end
    d.rows[self.pos]=row
    d.last=math.max(self.pos,d.last or 0)
    if result=="hit" or result=="anchor" then
        d.hits=d.hits+1
        self.lastDelta=delta
        if delta then
            d.measured=d.measured+1
            d.sum=d.sum+delta
            d.abs=d.abs+math.abs(delta)
            local bucket=delta < -250 and "early" or delta > 250 and "late" or "onTime"
            d[bucket]=d[bucket]+1
        end
    elseif result=="skip" then d.skipped=d.skipped+1
    elseif result=="miss" then d.missing=d.missing+1 end
end
function P:advance()
    if self.pos==self.limit then self.done=true else self.pos=self.pos+1 end
end
function P:skip()
    if self.done then return end
    if not self.data.rows[self.pos] then self:record("skip") end
    self:advance()
end
-- El reloj solo mueve la cola en modo cronológico. Los avisos que
-- coinciden en el tiempo se pueden registrar en cualquier orden.
function P:tick(now)
    if self.done or self.mode~="chrono" or not self.zero then return false end
    local old=self.pos
    local time=self:elapsed(now)
    while not self.done do
        local current,nextStep=self.steps[self.pos],self.pos<self.limit and self.steps[self.pos+1]
        local deadline=nextStep and math.max(current.time,nextStep.start) or current.time+1000
        if not self.data.rows[self.pos] then
            deadline=math.max(deadline,current.time+250)
        end
        if time<deadline then break end
        if self.data.rows[self.pos] then
            self:advance()
        else
            self:record("miss")
            self:advance()
        end
    end
    return old~=self.pos or self.done
end
function P:cast(now,id,guid)
    if self.done or (guid and self.seen[guid]) then return end
    if guid then self.seen[guid]=true end
    self:tick(now)
    if self.done then return end
    local e=self.steps[self.pos]
    if self.mode=="chrono" then
        local time=self:elapsed(now)
        if time<e.start-250 then return end
        if self.data.rows[self.pos] or e.spellID~=id then
            -- Otros pasos simultáneos (p. ej. dos CD sin GCD).
            for i=self.pos+1,self.limit do
                local step=self.steps[i]
                if step.time>time+250 then break end
                if step.spellID==id and not self.data.rows[i] then
                    local old=self.pos
                    self.pos=i
                    self:record("hit",time-step.time)
                    self.pos=old
                    return true
                end
            end
            if not self.data.rows[self.pos] then return false,e.spellID end
            return
        end
    elseif e.spellID~=id then return false,e.spellID end
    if not self.zero then
        self.zero=now-e.time
        self:record("anchor")
    else
        self:record("hit",self:elapsed(now)-e.time)
    end
    if self.mode~="chrono" or self.pos==self.limit then self:advance()
    else self:tick(now) end
    return true
end
function LR.meanAbs(d)
    if d and d.measured>0 then return d.abs/d.measured end
end
-- Solo se comparan los mismos pasos medidos de los dos intentos.
function LR.compare(a,b)
    if not LR.compatible(a,b) then return end
    local count,total=0,0
    for i,r in pairs(a.rows) do
        local prior=b.rows[i]
        if r.delta and prior and prior.delta then
            count=count+1
            total=total+math.abs(r.delta)-math.abs(prior.delta)
        end
    end
    if count>0 then return total/count,count end
end

-- Progreso hacia el inicio estimado del próximo paso aún sin ejecutar.
-- Una actualización de la interfaz no debe reiniciar el intervalo.
function P:progress(now)
    if self.mode=="step" or self.done or not self.zero then return end
    local i=self.pos
    while self.data.rows[i] do i=i+1 end
    if i>self.limit then return end
    local e=self.steps[i]
    local time=self:elapsed(now)
    if self.cueIndex~=i then
        self.cueIndex=i
        self.cueFrom=time
    end
    if time>=e.start then return 1,i end
    local span=e.start-self.cueFrom
    if span<=0 then return 0,i end
    return math.max(0,math.min(1,(time-self.cueFrom)/span)),i
end
