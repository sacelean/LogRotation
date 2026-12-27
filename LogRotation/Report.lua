local _,LR=...
local columns={
    steps={16,65,264,346,430,537,634},
    errors={16,75,180,405,634},
    history={16,176,262,352,453,546,634},
}
local headings={
    steps={"Paso","Habilidad","Log","Tú","Desfase","Anterior"},
    errors={"Paso","Desde inicio","Esperada","Ejecutada"},
    history={"Fecha","Estado","Inicio","A la primera","A tiempo","Nota"},
}
local clocks={first="1.er acierto",pull="Combate",timeline="Reloj",count="Prepull"}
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
    if not b then return "Sin intento anterior con el mismo inicio y primer paso." end
    local diff,n=LR.compare(d,b)
    if not diff then return "Sin pasos medidos en común con el intento anterior compatible." end
    local change=math.abs(diff)<5 and "Sin cambio" or string.format("%.2f s %s",math.abs(diff)/1000,
        diff<0 and "más cerca del log" or "más lejos del log")
    return change.." respecto al anterior en "..n.." pasos comunes."
end

-- El panel comparte las celdas entre las tres vistas y solo dibuja la página visible.
function LR.newReport(parent,title,label,button,stamp,delta,spellName,back,retry)
    local self={}
    local list,events,context,selected,tab,page
    local lastDrawn,reference
    local summary=label(parent,16,40,618,"GameFontNormal")
    local results=label(parent,16,62,618,"GameFontHighlightSmall")
    local quality=label(parent,16,82,618,"GameFontHighlightSmall")
    local previous=label(parent,16,102,618,"GameFontHighlightSmall")
    local subtitle=label(parent,16,123,618,"GameFontHighlightSmall")
    local pageLabel=label(parent,16,463,84)
    local hint=label(parent,16,494,618,"GameFontHighlightSmall")
    local rows,dates,tabs={},{},{}
    local titles={"Pasos","Errores","Historial"}
    local function switch(view,index)
        tab,page,selected=view,1,index or selected
        self:draw()
    end
    for i,key in ipairs({"steps","errors","history"}) do
        local view=key
        tabs[key]=button(parent,16+(i-1)*208,146,202,titles[i],
            function() switch(view) end)
    end
    for i=0,10 do
        local line={}
        rows[i]=line
        for j=1,6 do
            line[j]=label(parent,0,0,80,i==0 and "GameFontNormalSmall" or "GameFontHighlightSmall")
        end
        if i>0 then
            local row=i
            dates[i]=button(parent,16,178+25*i,154,"",function()
                switch("steps",(page-1)*10+row)
            end)
            dates[i]:SetHeight(22)
        end
    end
    local prev=button(parent,102,456,60,"<",function() self:scroll(-1) end)
    local nextPage=button(parent,168,456,60,">",function() self:scroll(1) end)
    button(parent,237,456,180,"Rotaciones",back)
    button(parent,424,456,210,"Repetir intento",function() retry(list[selected]) end)

    function self:open(attempts,steps,description)
        list,events,context=attempts,steps,description
        selected,tab,page=1,"steps",1
        lastDrawn=nil
    end
    function self:clear()
        list,events,lastDrawn,reference=nil,nil,nil,nil
    end
    function self:scroll(by)
        page=page+by
        self:draw()
    end
    local function drawSummary(d,b)
        local m=d.metrics
        local avg=LR.meanAbs(d)
        title:SetText((d.complete and "Finalizado" or "Parcial").."   ·   "..when(d).."   ·   "..clocks[d.clock])
        summary:SetText("Nota "..score(m).."   ·   A la primera "..percent(m and m.accuracy)
            .."   ·   A tiempo "..percent(timing(d)).."   ·   Racha "..(m and m.streak or "—"))
        results:SetText(string.format("%d/%d aciertos  ·  %s errores  ·  %d saltos  ·  %d omitidos  ·  %s evaluados  ·  %s sin evaluar",
            d.hits,#events-d.first+1,d.errors and #d.errors or "—",d.skipped,d.missing,m and m.evaluable or "—",m and m.unknown or "—"))
        quality:SetText(string.format("%d antes   ·   %d a tiempo (±0,25 s)   ·   %d tarde   ·   Desfase medio absoluto %s",
            d.early,d.onTime,d.late,avg and string.format("%.2f s",avg/1000) or "Sin datos"))
        previous:SetText(comparison(d,b))
        subtitle:SetText(context)
    end
    function self:draw()
        local d=list[selected]
        if lastDrawn~=d then
            lastDrawn=d
            reference=LR.previousAttempt(list,selected)
            drawSummary(d,reference)
        end
        local b=reference
        for key,t in pairs(tabs) do t:SetEnabled(key~=tab) end
        local count=tab=="history" and #list or tab=="errors" and (d.errors and #d.errors or 0) or d.last-d.first+1
        local pages=math.max(1,math.ceil(count/10))
        page=math.max(1,math.min(page,pages))
        pageLabel:SetText(page.." / "..pages)
        prev:SetEnabled(page>1)
        nextPage:SetEnabled(page<pages)
        if tab=="history" then
            hint:SetText("Pulsa una fecha para revisar ese intento. Los informes antiguos no tienen fecha ni nota.")
        elseif tab=="errors" then
            hint:SetText(not d.errors and "Sin datos de errores en esta versión anterior."
                or count==0 and "Sin errores identificados." or "Tiempo desde el inicio del intento. Las correcciones aparecen en Pasos.")
        else
            hint:SetText("− Antes   ·   + Tarde   ·   Log y Tú indican el final del lanzamiento. La referencia no puntúa en tiempo.")
        end
        local xs=columns[tab]
        for i=0,10 do
            local index=(page-1)*10+i
            local values
            if i==0 then
                values=headings[tab]
            elseif index<=count then
                if tab=="history" then
                    local item=list[index]
                    dates[i]:SetText(when(item))
                    values={"",item.complete and "Completo" or "Parcial",clocks[item.clock],
                        percent(item.metrics and item.metrics.accuracy),percent(timing(item)),score(item.metrics)}
                elseif tab=="errors" then
                    local err=d.errors[index]
                    values={err.step,stamp(err.at),spellName(err.expected),spellName(err.actual)}
                else
                    local step=d.first+index-1
                    local e,r=events[step],d.rows[step]
                    local old=b and b.rows[step]
                    values={step,spellName(e.spellID),stamp(e.time),r and r.delta and stamp(e.time+r.delta) or "—",
                        r and (outcomes[r.result] or delta(r.delta)) or "—",delta(old and old.delta)}
                end
            end
            if i>0 then dates[i]:SetShown(tab=="history" and index<=count) end
            for j,c in ipairs(rows[i]) do
                local value=values and values[j]
                c:SetShown(value~=nil)
                if value~=nil then
                    c:ClearAllPoints()
                    c:SetPoint("TOPLEFT",xs[j],-183-25*i)
                    c:SetWidth(xs[j+1]-xs[j]-4)
                    c:SetText(value)
                end
            end
        end
    end
    return self
end
