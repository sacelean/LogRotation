local _,LR=...
local columns={
    steps={16,65,264,346,430,537,634},
    errors={16,75,180,405,634},
    history={16,166,227,326,393,438,506,573,634},
}
local headings={
    steps={"Paso","Habilidad","Objetivo","Tú","Desfase","Anterior"},
    errors={"Paso","Desde inicio","Esperada","Ejecutada"},
    history={"Fecha","Estado","Tramo","Inicio","Ritmo","Primera","A tiempo","Nota"},
}
local clocks={first="1.er acierto",pull="Combate",timeline="Reloj",count="Prepull",raid="Banda"}
local outcomes={skip="Salto",miss="Omitido",anchor="Referencia",unknown="Sin evaluar",wrong="Error"}
local function percent(n)
    return n and string.format("%.1f%%",n) or "Sin datos"
end
local function score(m)
    return m and m.score and m.score.."/100" or "Sin datos"
end
local function when(d)
    return d.endedAt and date("%d/%m/%y %H:%M:%S",d.endedAt) or "Sin fecha"
end
local function timing(d)
    return d.measured>0 and 100*d.onTime/d.measured or nil
end
local function comparison(d,b)
    if not b then return "Sin intento anterior con el mismo tramo, ritmo, inicio y primer paso." end
    local diff,n=LR.compare(d,b)
    if not diff then return "Sin pasos medidos en común con el intento anterior compatible." end
    local change=math.abs(diff)<5 and "Sin cambio" or string.format("%.2f s %s",math.abs(diff)/1000,
        diff<0 and "más cerca del objetivo" or "más lejos del objetivo")
    return change.." respecto al anterior en "..n.." pasos comunes."
end

local pageSize=10
local titles={history="Historial",steps="Tiempos por habilidad",errors="Errores de ejecución"}
local function panel(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetAllPoints(parent)
    return f
end

-- El resumen se crea sin tablas. Historial, errores y tiempos comparten una
-- rejilla paginada que solo se construye al consultar una de estas vistas.
function LR.newReport(parent,title,label,button,stamp,delta,spellName,back,retry)
    local self={}
    local list,events,context,selected,tab,page
    local summary,grid,reference,compared,change
    local function switch(view,index)
        tab,page,selected=view,1,index or selected
        self:draw()
    end
    local function repeatAttempt()
        if list and list[selected] then retry(list[selected]) end
    end
    local function newSummary()
        local f=panel(parent)
        local function center(x,y,width,font)
            local text=label(f,x,y,width,font)
            text:SetJustifyH("CENTER")
            return text
        end
        local s={frame=f,values={}}
        s.context=center(16,43,618)
        s.score=center(16,74,618,"GameFontNormalLarge")
        local face,size,flags=s.score:GetFont()
        if face and size then s.score:SetFont(face,math.max(28,size),flags) end
        s.previous=center(16,115,618,"GameFontHighlight")
        for _,y in ipairs({151,225}) do
            local divider=f:CreateTexture(nil,"BACKGROUND")
            divider:SetPoint("TOPLEFT",22,-y)
            divider:SetSize(606,1)
            divider:SetColorTexture(.38,.34,.61,.55)
        end
        for i,name in ipairs({"A la primera","A tiempo","Errores","Mejor racha"}) do
            local x=21+(i-1)*152
            s.values[i]=center(x,167,152,"GameFontNormalLarge")
            center(x,195,152,"GameFontHighlightSmall"):SetText(name)
        end
        s.results=center(16,244,618,"GameFontHighlightSmall")
        s.quality=center(16,267,618,"GameFontHighlightSmall")
        button(f,33,306,282,"Ver errores",function() switch("errors") end,"link")
        button(f,335,306,282,"Ver tiempos",function() switch("steps") end,"link")
        button(f,33,359,584,"Repetir intento",repeatAttempt,"primary"):SetHeight(42)
        return s
    end

    local function description(d)
        local pace=LR.speedLabel(d.speed).."   ·   "
        if d.recoveries then
            pace=pace..(d.recoveries==1 and "1 recuperación" or d.recoveries.." recuperaciones").."   ·   "
        end
        if not d.toMS then return pace..context end
        local lap=d.lap and ("Vuelta "..d.lap.."   ·   ") or ""
        return pace..lap..LR.sectionText(d).."   ·   "..context
    end
    local function drawSummary(d)
        if not summary then summary=newSummary() end
        local s,m=summary,d.metrics
        local avg=LR.meanAbs(d)
        s.frame:Show()
        title:SetText((d.complete and "Intento completo" or "Intento parcial").."   ·   "..when(d).."   ·   "..clocks[d.clock])
        s.context:SetText(description(d))
        s.score:SetText("Nota "..score(m))
        s.previous:SetText(change)
        s.values[1]:SetText(percent(m and m.accuracy))
        s.values[2]:SetText(percent(timing(d)))
        s.values[3]:SetText(d.errors and #d.errors or "Sin datos")
        s.values[4]:SetText(m and m.streak or "Sin datos")
        s.results:SetText(string.format("%d/%d aciertos   ·   %d saltos   ·   %d omitidos   ·   %s evaluados   ·   %s sin evaluar",
            d.hits,(d.limit or #events)-d.first+1,d.skipped,d.missing,m and m.evaluable or "—",m and m.unknown or "—"))
        s.quality:SetText(string.format("%d antes   ·   %d a tiempo (±0,25 s)   ·   %d tarde   ·   Desfase medio absoluto %s",
            d.early,d.onTime,d.late,avg and string.format("%.2f s",avg/1000) or "Sin datos"))
    end

    local function newGrid()
        local f=panel(parent)
        local g={frame=f,rows={},dates={}}
        g.context=label(f,16,40,618,"GameFontHighlightSmall")
        g.hint=label(f,16,350,618,"GameFontHighlightSmall")
        g.empty=label(f,16,190,618,"GameFontHighlight")
        g.empty:SetJustifyH("CENTER")
        g.page=label(f,278,393,94)
        g.page:SetJustifyH("CENTER")
        g.prev=button(f,221,386,54,"<",function() self:scroll(-1) end)
        g.next=button(f,375,386,54,">",function() self:scroll(1) end)
        g.back=button(f,16,386,184,"Volver al resumen",function() switch("summary") end,"link")
        g.retry=button(f,450,386,184,"Repetir intento",repeatAttempt)
        for i=0,pageSize do
            g.rows[i]={}
            for j=1,#headings.history do
                g.rows[i][j]=label(f,0,0,80,i==0 and "GameFontNormalSmall" or "GameFontHighlightSmall")
            end
        end
        return g
    end

    local function positionGrid(g)
        local xs=columns[tab]
        for i=0,pageSize do
            local y=70+25*i
            if tab=="history" and i>0 and not g.dates[i] then
                local row=i
                g.dates[i]=button(g.frame,16,y-5,146,"",function()
                    switch("summary",(page-1)*pageSize+row)
                end,"link")
                g.dates[i]:SetHeight(22)
            end
            for j=1,#xs-1 do
                local cell=g.rows[i][j]
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT",xs[j],-y)
                cell:SetWidth(xs[j+1]-xs[j]-4)
            end
        end
        g.layout=tab
    end

    local function row(d,index)
        if tab=="history" then
            local item=list[index]
            return {"",item.complete and "Completo" or "Parcial",item.toMS and LR.sectionText(item) or "Toda",clocks[item.clock],LR.speedLabel(item.speed),
                percent(item.metrics and item.metrics.accuracy),percent(timing(item)),score(item.metrics)}
        elseif tab=="errors" then
            local err=d.errors[index]
            return {err.step-(d.offset or 0),stamp(err.at),spellName(err.expected),spellName(err.actual)}
        end
        local step=d.first+index-1
        local e,r=events[step],d.rows[step]
        local old=reference and reference.rows[step]
        local target=LR.atSpeed(e.time,d.speed)
        local name=spellName(e.spellID)
        if r and r.recovered then name="Retoma · "..name end
        return {step-(d.offset or 0),name,stamp(target),r and r.delta and stamp(target+r.delta) or "—",
            r and (outcomes[r.result] or delta(r.delta)) or "—",delta(old and old.delta)}
    end

    local function drawGrid(d)
        if not grid then grid=newGrid() end
        local g=grid
        local history=tab=="history"
        if g.layout~=tab then positionGrid(g) end
        g.frame:Show()
        title:SetText(history and titles.history or titles[tab].."   ·   "..when(d))
        g.context:SetText(history and context or description(d))
        g.back:SetShown(not history)
        g.retry:SetShown(not history)
        local count=history and #list or tab=="errors" and (d.errors and #d.errors or 0) or d.last-d.first+1
        local pages=math.max(1,math.ceil(count/pageSize))
        page=math.max(1,math.min(page,pages))
        g.page:SetShown(pages>1)
        g.prev:SetShown(pages>1)
        g.next:SetShown(pages>1)
        g.page:SetText(page.." / "..pages)
        g.prev:SetEnabled(page>1)
        g.next:SetEnabled(page<pages)
        g.empty:SetShown(count==0)
        if count==0 then
            g.empty:SetText(d.errors and "Sin errores identificados." or "Sin datos de errores en esta versión anterior.")
            g.hint:SetText("")
        elseif history then
            g.hint:SetText("Pulsa una fecha para revisar el intento. Los informes antiguos no tienen fecha ni nota.")
        elseif tab=="errors" then
            g.hint:SetText("Tiempo desde el inicio del intento. Las correcciones aparecen en Ver tiempos.")
        else
            g.hint:SetText("− Antes   ·   + Tarde   ·   Objetivo y Tú indican el final del lanzamiento al ritmo elegido.")
        end
        for i=0,pageSize do
            local index=(page-1)*pageSize+i
            local values
            if i==0 and count>0 then values=headings[tab]
            elseif i>0 and index<=count then values=row(d,index) end
            if g.dates[i] then
                g.dates[i]:SetShown(history and index<=count)
                if history and index<=count then g.dates[i]:SetText(when(list[index])) end
            end
            for j,c in ipairs(g.rows[i]) do
                local value=values and values[j]
                c:SetShown(value~=nil)
                if value~=nil then c:SetText(value) end
            end
        end
    end

    function self:open(attempts,steps,description,showHistory)
        list,events,context=attempts,steps,description
        selected,tab,page=1,showHistory and "history" or "summary",1
        compared,reference=nil,nil
    end
    function self:clear()
        list,events,context,compared,reference,change=nil,nil,nil,nil,nil,nil
    end
    function self:scroll(by)
        if not list or tab=="summary" then return end
        page=page+by
        self:draw()
    end
    function self:draw()
        if not list or not list[selected] then return end
        local d=list[selected]
        if tab~="history" and compared~=d then
            compared=d
            reference=LR.previousAttempt(list,selected)
            change=comparison(d,reference)
        end
        if tab=="summary" then
            if grid then grid.frame:Hide() end
            drawSummary(d)
        else
            if summary then summary.frame:Hide() end
            drawGrid(d)
        end
    end
    return self
end
