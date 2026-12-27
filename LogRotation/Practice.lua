local _, LR = ...
-- Los tiempos del LR1 son los de éxito del lanzamiento. El inicio estimado
-- sirve para avisar al jugador, nunca para puntuar un hechizo con casteo.
local P = {}
P.__index = P
function LR.newAttempt(steps, mode, start, now, clock, lead)
    local self = setmetatable({
        steps=steps, mode=mode, pos=start, clock=clock, seen={}, started=now,
        data={first=start, mode=mode, clock=clock, rows={}, errors={}, hits=0, measured=0,
              skipped=0, missing=0, early=0, late=0, onTime=0, abs=0, sum=0},
    },P)
    if clock=="pull" then self.zero=now
    elseif clock=="count" then self.zero=now+lead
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
    if self.pos==#self.steps then self.done=true else self.pos=self.pos+1 end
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
        local current,nextStep=self.steps[self.pos],self.steps[self.pos+1]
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
            for i=self.pos+1,#self.steps do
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
    if self.mode~="chrono" or self.pos==#self.steps then self:advance()
    else self:tick(now) end
    return true
end
function LR.meanAbs(d)
    if d and d.measured>0 then return d.abs/d.measured end
end
-- Solo se comparan los mismos pasos medidos de los dos intentos.
function LR.compare(a,b)
    if not a or not b or a.clock~=b.clock or a.mode~=b.mode or a.first~=b.first then return end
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
    local e=self.steps[i]
    if not e then return end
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
