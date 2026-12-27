local _,LR=...
local f=CreateFrame("Frame","LogRotationPreview",UIParent,"BackdropTemplate")
f:Hide()
f:SetSize(650,436)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function(self) self:StartMoving() end)

f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Buttons/WHITE8X8",edgeSize=1})
f:SetBackdropColor(.045,.047,.085,.96)
f:SetBackdropBorderColor(.38,.34,.61)
table.insert(UISpecialFrames,"LogRotationPreview")
local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
close:SetPoint("TOPRIGHT",-4,-4)
local function panel()
    local p=CreateFrame("Frame",nil,f)
    p:SetAllPoints(f)
    return p
end
local setup,live,report,editor=panel(),panel(),panel(),panel()
local function label(parent,x,y,w,font)
    local l=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetWidth(w)
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    return l
end
local function button(parent,x,y,w,text,fn)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,26)
    b:SetText(text)
    b:SetScript("OnClick",fn)
    return b
end
local function input(x,y,w,max)
    local b=CreateFrame("EditBox",nil,setup,"InputBoxTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,24)
    b:SetMaxLetters(max)
    b:SetAutoFocus(false)
    b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    b:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
    return b
end
local function previewSlots(parent,top,spacing)
    local out={}
    for i=1,3 do
        local x=16+(i-1)*spacing
        local size=i==1 and 58 or 44
        local icon=parent:CreateTexture(nil,"ARTWORK")
        icon:SetSize(size,size)
        icon:SetPoint("TOPLEFT",x,-top)
        icon:SetTexCoord(.07,.93,.07,.93)
        out[i]={icon=icon, key=label(parent,x+size+5,top+6,spacing-size-10,"GameFontNormalLarge"),
            name=label(parent,x,top+62,spacing-6),detail=label(parent,x,top+81,spacing-6,"GameFontHighlightSmall")}
    end
    return out
end
local title=label(f,15,12,420,"GameFontNormalLarge")
local nameBox,edit=input(23,46,130,38),input(170,46,344,65537)
local status=label(setup,17,79,615,"GameFontHighlightSmall")
local saved=label(setup,17,111,381,"GameFontNormal")
local controls={}
local previewCards=previewSlots(setup,215,207)
local counter=label(setup,18,332,105)
local hint=label(setup,17,403,620,"GameFontHighlightSmall")
local display=LR.newDisplay(live,label)
local liveCards=display.cards
local liveButtons,settingsButtons={},{}
local settingsKeys={"size","opacity","count","vertical","success","error"}
local activeIDs,excludedIDs,sent={},{},{}
local timing=label(live,16,146,431,"GameFontNormal")
local feedback=label(live,16,168,432)
local summary=label(report,17,48,616,"GameFontNormal")
local previous=label(report,17,72,616)
local quality=label(report,17,95,616,"GameFontHighlightSmall")
local columns={16,64,270,352,438,535,633}
local function row(y,font)
    local r={}
    for i=1,#columns-1 do r[i]=label(report,columns[i],y,columns[i+1]-4,font) end
    return r
end
local header=row(125,"GameFontNormalSmall")
for i,t in ipairs({"Paso","Habilidad","Log","Tú","Desfase","Anterior"}) do header[i]:SetText(t) end
local lines={}
for i=1,10 do lines[i]=row(131+i*21,"GameFontHighlightSmall") end
local pageLabel=label(report,17,380,95)
local db,profile,current,run,options
local events,keys={},{}
local pos,page,view=1,1,"setup"
local autoRun,pending,finished,notice=false,nil,false,nil
local modes={hybrid="Híbrido",step="Secuencial",chrono="Cronológico"}
local cycle={hybrid="step",step="chrono",chrono="hybrid"}
local groups={"Rotación","Con utilidades","Con objetos","Todo"}
local targets={B="Jefe",A="Add",F="Aliado",S="Propio",X=""}
local timeSource=GetTimePreciseSec or GetTime
local function now() return math.floor(timeSource()*1000+.5) end
local function savePosition()
    if not options then return end
    local x,y=f:GetCenter()
    if x and y then
        options.x=x/UIParent:GetWidth()
        options.y=y/UIParent:GetHeight()
    end
end
local function restorePosition()
    f:ClearAllPoints()
    if options and type(options.x)=="number" and type(options.y)=="number" then
        local x=math.max(0,math.min(1,options.x))
        local y=math.max(0,math.min(1,options.y))
        f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*UIParent:GetWidth(),y*UIParent:GetHeight())
    else f:SetPoint("CENTER",UIParent,"CENTER") end
end
f:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    savePosition()
end)
local function center()
    options.x,options.y=nil,nil
    restorePosition()
end
local function stamp(t)
    local m=math.abs(t)
    return string.format("%s%d:%02d.%02d",t<0 and "-" or "",math.floor(m/60000),math.floor(m/1000)%60,math.floor(m/10)%100)
end
local function delta(t)
    if not t then return "—" end
    local kind=math.abs(t)<=250 and "ontime" or t<0 and "early" or "late"
    return LR.feedbackColor(kind,string.format("%+.2f s",t/1000))
end
local function spellName(id)
    local spell=C_Spell.GetSpellInfo(id)
    return spell and spell.name or ("ID "..id)
end
local function showCards(list)
    for i,c in ipairs(list) do
        local e=events[pos+i-1]
        if c.slot then
            if i>options.count then e=nil end
            c.slot:SetShown(e~=nil or (view=="design" and not current and i<=options.count))
        end
        local spell=e and C_Spell.GetSpellInfo(e.spellID)
        c.icon:SetTexture(e and (spell and spell.iconID or 134400) or nil)
        c.key:SetText(e and keys[e.spellID] or "")
        c.name:SetText(e and (spell and spell.name or ("ID "..e.spellID)) or "")
        c.detail:SetText(e and (stamp(e.start).."  "..targets[e.target]) or "")
        if c.slot and view=="design" and not current and i<=options.count then
            c.icon:SetTexture(134400)
            c.name:SetText(i==1 and "Actual" or "Paso "..i)
        end
    end
end
local function cacheBindings()
    if not current or InCombatLockdown() then return end
    keys={}
    for _,e in ipairs(current.events) do
        if keys[e.spellID]==nil then keys[e.spellID]=LR.binding(e.spellID) or "" end
    end
end
local function history()
    if not profile then return end
    local key=profile.mode..profile.filter
    profile.history[key]=profile.history[key] or {other={}}
    return profile.history[key]
end
local function drawReport()
    local h=history()
    local d=h and h.latest
    if not d then return end
    local b=h.previous
    if b and (b.clock~=d.clock or b.first~=d.first) then b=nil end
    local avg=LR.meanAbs(d)
    title:SetText("Intento   /   "..modes[d.mode].."   ·   "..(d.complete and "Finalizado" or "Parcial"))
    summary:SetText(string.format("%d/%d aciertos   ·   %d saltos   ·   %d omitidos   ·   Desfase medio absoluto %s",
        d.hits,#events-d.first+1,d.skipped,d.missing,avg and string.format("%.2f s",avg/1000) or "—"))
    local diff,n=LR.compare(d,b)
    if diff then
        local change=math.abs(diff)<5 and "Sin cambio" or string.format("%.2f s %s",math.abs(diff)/1000,diff<0 and "más cerca del log" or "más lejos del log")
        previous:SetText(change.." respecto al anterior en "..n.." pasos comunes.")
    else
        previous:SetText("Repite con el mismo inicio, modo y filtro para comparar los pasos comunes.")
    end
    quality:SetText(string.format("%d antes   ·   %d a tiempo (±0,25 s)   ·   %d tarde   ·   %s",d.early,d.onTime,d.late,
        d.clock=="first" and "El primer acierto no puntúa." or "Tiempos relativos al inicio."))
    local pages=math.max(1,math.ceil((d.last-d.first+1)/10))
    page=math.max(1,math.min(pages,page))
    pageLabel:SetText(page.." / "..pages)
    for i,cells in ipairs(lines) do
        local index=d.first+(page-1)*10+i-1
        local r=d.rows[index]
        local e=events[index]
        local old=b and b.rows[index]
        local values={}
        if e and index<=d.last then
            local outcome=r and ({skip="Salto",miss="Omitido",anchor="Referencia"})[r.result]
            values={index,spellName(e.spellID),stamp(e.time),r and r.delta and stamp(e.time+r.delta) or "—",
                outcome or delta(r and r.delta),delta(old and old.delta)}
        end
        for j,c in ipairs(cells) do c:SetText(values[j] or "") end
    end
end
local function clockText()
    if not run then return end
    local e=events[pos]
    local at=now()
    local elapsed=run:elapsed(at)
    local fraction,index=run:progress(at)
    display.bar:SetShown(fraction~=nil)
    if fraction then
        display.bar:SetValue(fraction)
        e=events[index]
    end
    if not elapsed then
        timing:SetText("El primer acierto inicia el reloj del intento.")
    elseif run.mode=="step" then
        timing:SetText("Secuencial   ·   Avanza al acertar la habilidad.")
    else
        local untilStart=e.start-elapsed
        local text=untilStart>0 and string.format("En %.2f s",untilStart/1000) or string.format("Ahora   ·   +%.2f s",-untilStart/1000)
        if not index and run.data.rows[pos] then text="Registrado" end
        timing:SetText(stamp(elapsed).."   ·   "..text.."   ·   Objetivo "..stamp(e.start))
    end
    if notice then
        feedback:SetText(notice)
    elseif run.lastDelta then
        local t=run.lastDelta
        local what=math.abs(t)<=250 and "A tiempo" or t<0 and "Adelantado" or "Retrasado"
        feedback:SetText(what.."   "..delta(t))
    elseif run.data.hits>0 then
        feedback:SetText(LR.feedbackColor("anchor","Acierto   ·   Reloj sincronizado"))
    else feedback:SetText("Lanza la primera habilidad.") end
end
local function place(obj,x,y,width)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",x,-y)
    obj:SetWidth(width)
end
local layoutID
local function layout()
    local editing=view=="design"
    local id=table.concat({view,options.size,options.count,tostring(options.vertical),options.opacity},"/")
    if id==layoutID then return end
    layoutID=id
    local compact=view=="live" or editing
    local w,h=650,436
    if compact then
        local y
        w,y=display:layout(options)
        h=y+(editing and 166 or 96)
        place(timing,16,y+14,w-32)
        place(feedback,16,y+35,w-32)
        local cell=(w-20)/4
        for i,b in ipairs(liveButtons) do
            place(b,10+(i-1)*cell,y+60,cell-4)
        end
        local half=(w-20)/2
        for i,b in ipairs(settingsButtons) do
            if i<=4 then place(b,10+(i-1)*cell,y+60,cell-4)
            else place(b,10+((i-5)%2)*half,y+(i<=6 and 91 or 122),half-4) end
        end
    end
    f:SetSize(w,h)
    f:SetAlpha(view=="live" and LR.displayAlpha(options) or 1)
    live:SetAlpha(editing and LR.displayAlpha(options) or 1)
    restorePosition()
end
local function render()
    if not f:IsShown() then return end
    local active=view=="live"
    local editing=view=="design"
    if view~="setup" or InCombatLockdown() then edit:ClearFocus() nameBox:ClearFocus() end
    layout()
    setup:SetShown(view=="setup")
    live:SetShown(active or editing)
    editor:SetShown(editing)
    report:SetShown(view=="report")
    for _,b in ipairs(liveButtons) do b:SetShown(active) end
    if editing then
        title:SetText("Diseño y avisos   /   Vista previa")
        showCards(liveCards)
        display.bar:Show()
        display.bar:SetValue(.6)
        timing:SetText(current and "Arrastra la ventana para guardar la posición." or "Importa una rotación para previsualizar sus iconos.")
        feedback:SetText("|cff76e5acA tiempo|r   ·   |cffffdb59Adelantado|r   ·   |cffffab75Retrasado|r   ·   |cffff7979Error|r")
        for i,t in ipairs(LR.optionText(options)) do settingsButtons[i]:SetText(t) end
    elseif active then
        title:SetText(modes[run.mode].."   ·   "..pos.." / "..#events.."   ·   "..run.data.hits.." aciertos")
        showCards(liveCards)
        clockText()
    elseif view=="report" then drawReport()
    else
        title:SetText("LogRotation   /   Rotaciones")
        local canEdit=not InCombatLockdown()
        nameBox:SetShown(canEdit) edit:SetShown(canEdit) controls.import:SetShown(canEdit)
        saved:SetText(profile and (db.selected.."/"..#db.list.."   "..profile.name.."   ·   Pull "..current.fight) or "Sin rotaciones")
        controls.mode:SetText(modes[profile and profile.mode or "hybrid"])
        controls.filter:SetText(groups[profile and profile.filter or 1])
        controls.auto:SetText(db.auto and "Auto: sí" or "Auto: no")
        controls.pre:SetText("Prepull: "..db.lead.." s")
        counter:SetText(#events>0 and (pos.." / "..#events) or "Sin pasos")
        showCards(previewCards)
        hint:SetText("Nombre opcional y código LR1 arriba.   ·   Tiempos de inicio estimados.   ·   /logrot test")
    end
end
local function rebuild()
    events={}
    activeIDs,excludedIDs={},{}
    if current then
        local filter=profile.filter
        for _,e in ipairs(current.events) do
            if e.group=="R" or filter==4 or (e.group=="U" and filter==2) or (e.group=="I" and filter==3) then
                events[#events+1]=e
                activeIDs[e.spellID]=true
            else
                excludedIDs[e.spellID]=true
            end
        end
    end
    pending,finished,pos,page=nil,false,1,1
end
local function selectProfile(index)
    local p=db.list[index]
    local r,err
    if p then
        r,err=LR.decode(p.code)
        if not r then status:SetText(err) return end
    end
    current,profile,db.selected=r,p,index
    keys={}
    rebuild()
    cacheBindings()
    LogRotationCode=p and p.code or nil
    edit:SetText("")
    nameBox:SetText("")
    status:SetText(p and (#events.." pasos. Pega otro código para guardar otra rotación.") or "Escribe un nombre opcional, pega el código LR1 y pulsa Importar.")
    render()
end
local function init()
    if db then return end
    LogRotationDB=LogRotationDB or {list={},selected=1,auto=true,lead=5}
    db=LogRotationDB
    options=LR.displayOptions(db.display)
    db.display=options
    if #db.list==0 and LogRotationCode then
        local old=LR.decode(LogRotationCode)
        if old then
            db.list[1]={name="Rotación "..old.fight,code=LogRotationCode,mode="hybrid",filter=1,history={}}
        else
            status:SetText("Código guardado no válido. Importa una rotación LR1.")
            return
        end
    end
    selectProfile(db.list[db.selected] and db.selected or 1)
end
local function import()
    if run or InCombatLockdown() then return end
    local code=edit:GetText():gsub("^%s+",""):gsub("%s+$","")
    local r,err=LR.decode(code)
    if not r then status:SetText("|cffff8989"..err.."|r") return end
    local name=nameBox:GetText():gsub("|",""):match("^%s*(.-)%s*$")
    edit:ClearFocus() nameBox:ClearFocus()
    for i,p in ipairs(db.list) do
        if p.code==code then
            if name~="" then p.name=name end
            selectProfile(i)
            return
        end
    end
    if name=="" then name="Spec "..r.spec.." · Actor "..r.source end
    db.list[#db.list+1]={name=name,code=code,mode="hybrid",filter=1,history={}}
    selectProfile(#db.list)
    status:SetText("Rotación guardada. "..#events.." pasos. Inicia el test o entra en combate.")
end
local function showReport()
    local h=history()
    if not h or not h.latest then
        status:SetText("Completa un paso con este modo y filtro para comparar intentos.")
        return
    end
    page,view=1,"report"
    render()
end
local function finish(message,summaryView)
    if not run then return end
    f:SetScript("OnUpdate",nil)
    local d=run.data
    d.complete=run.done or false
    if d.last then
        local h=history()
        -- Conservar una referencia por reloj sin duplicar tablas en SavedVariables.
        if h.latest then h.other[h.latest.clock]=h.latest end
        h.previous,h.latest=h.other[d.clock],d
        h.other[d.clock]=nil
    end
    finished=run.done or false
    run,autoRun,pending=nil,false,nil
    sent={}
    view="setup"
    status:SetText(message)
    if summaryView and d.last then showReport() else render() end
end
local function updatePosition()
    if run.done then
        finish("Intento completado.",true)
    else
        pos=run.pos
        render()
    end
end
local ticker=0
local function tick(_,elapsed)
    if not run then return end
    ticker=ticker+elapsed
    if ticker<.05 then return end
    ticker=0
    if run:tick(now()) then notice=nil updatePosition() else clockText() end
end
local function start(kind,where)
    if #events==0 then
        view="setup"
        render()
        status:SetText(current and "El filtro no deja pasos. Prueba con Todo." or "Importa un código LR1 antes del test.")
        return
    end
    if run then finish("Reiniciado.",false) end
    local clock="first"
    pos=where or 1
    if kind=="auto" then
        clock="pull"
        while events[pos] and events[pos].time<0 do pos=pos+1 end
        if not events[pos] then pos=1 return end
    elseif kind=="pre" then clock="count"
    elseif profile.mode=="chrono" then clock="timeline" end
    local lead=math.max(db.lead*1000,-events[pos].start)
    run=LR.newAttempt(events,profile.mode,pos,now(),clock,lead)
    autoRun=kind=="auto"
    notice,finished,pending,ticker=nil,false,nil,0
    view="live"
    f:Show()
    render()
    if run.mode~="step" then f:SetScript("OnUpdate",tick) end
end
local function move(index)
    pos=math.max(1,math.min(#events,index))
    finished=false
    render()
end
local function skip()
    if run then
        notice=nil
        run:skip()
        updatePosition()
    else move(pos+1) end
end
local function onCast(unit,guid,id,recorded)
    if not (issecretvalue and issecretvalue(unit)) and unit~="player" then return end
    if issecretvalue and issecretvalue(id) then
        if run then notice="Lanzamiento oculto por WoW. Puedes usar Saltar." clockText() end
        return
    end
    if issecretvalue and issecretvalue(guid) then guid=nil end
    if not run then
        -- El golpe que abre el combate puede llegar justo antes de REGEN_DISABLED.
        if db and db.auto and not InCombatLockdown() and events[1] then
            local i=1
            while events[i] and events[i].time<0 do i=i+1 end
            if events[i] and events[i].spellID==id then pending={time=now(),guid=guid,id=id} end
        end
        return
    end
    if not id then return end
    local fromPlayer=guid and sent[guid]==id
    if guid then sent[guid]=nil end
    local matched,expected=run:cast(recorded or now(),id,guid)
    if matched then
        notice=nil
        LR.playCue(options,false)
    elseif expected and (activeIDs[id] or (fromPlayer and not excludedIDs[id])) then
        -- Ignorar efectos automáticos ajenos a la rotación y acciones filtradas.
        notice=LR.feedbackColor("wrong","Error   ·   Se esperaba "..spellName(expected))
        LR.playCue(options,true)
        clockText()
    elseif run.pos~=pos then notice=nil end
    if matched or run.done or run.pos~=pos then updatePosition() end
end
local function changeProfile(step)
    if #db.list==0 or InCombatLockdown() then return end
    selectProfile((db.selected-1+step)%#db.list+1)
end
-- Un menú abierto antes del pull puede seguir en pantalla al iniciar el test.
-- Volver a comprobar el estado para no terminar ni reiniciar el intento.
local function openFromMap(action)
    if run then
        if action=="finish" then finish("Intento terminado.",true)
        else f:Show() f:Raise() end
        return
    end
    if action=="finish" or action=="resume" then return end
    if action=="toggle" and f:IsShown() and view=="setup" then
        f:Hide()
        return
    end
    view=action=="design" and "design" or "setup"
    f:Show()
    f:Raise()
    render()
    if action=="report" then showReport()
    elseif action=="test" or action=="pre" then start(action) end
end
edit:SetScript("OnEnterPressed",import)
controls.import=button(setup,524,45,110,"Importar",import)
button(setup,401,105,72,"<",function() changeProfile(-1) end)
button(setup,478,105,72,">",function() changeProfile(1) end)
local confirm
button(setup,555,105,79,"Borrar",function()
    if not profile or InCombatLockdown() then return end
    if not confirm or confirm.item~=profile or now()>confirm.untilTime then
        confirm={item=profile,untilTime=now()+4000}
        status:SetText("Pulsa Borrar otra vez en 4 s para eliminar esta rotación y sus intentos.")
        return
    end
    table.remove(db.list,db.selected)
    confirm=nil
    selectProfile(math.max(1,math.min(#db.list,db.selected)))
end)
controls.mode=button(setup,16,143,152,"",function()
    if not profile then return end
    profile.mode=cycle[profile.mode]
    status:SetText(({hybrid="Avanza al acertar y muestra tu desfase frente al log.",
        step="Avanza solo al acertar, sin presión de tiempo.",
        chrono="El reloj mueve la cola aunque no lances el hechizo."})[profile.mode])
    render()
end)
controls.filter=button(setup,174,143,172,"",function()
    if not profile then return end
    profile.filter=profile.filter%4+1
    rebuild()
    status:SetText(#events.." pasos visibles. Los filtros se guardan por rotación.")
    render()
end)
controls.auto=button(setup,352,143,124,"",function()
    db.auto=not db.auto
    pending=nil
    status:SetText(db.auto and "Al entrar en combate se inicia la rotación de tu especialización." or "Inicio manual con Iniciar test.")
    render()
end)
controls.pre=button(setup,482,143,152,"",function()
    db.lead=db.lead==10 and 3 or db.lead==3 and 5 or 10
    status:SetText("Pulsa Cuenta atrás para empezar antes del pull.")
    render()
end)
for i,t in ipairs({"Actual","Siguiente","Después"}) do label(setup,16+207*(i-1),188,178,"GameFontNormal"):SetText(t) end
button(setup,125,325,70,"Inicio",function() move(1) end)
button(setup,201,325,100,"Anterior",function() move(pos-1) end)
button(setup,307,325,100,"Siguiente",skip)
button(setup,413,325,220,"Comparar intentos",showReport)
button(setup,16,363,196,"Iniciar test",function() start("test",finished and 1 or pos) end)
button(setup,220,363,197,"Cuenta atrás",function() start("pre") end)
button(setup,425,363,208,"Diseño y avisos",function() view="design" render() end)
for i,key in ipairs(settingsKeys) do
    local field=key
    settingsButtons[i]=button(editor,0,0,100,"",function()
        if type(options[field])=="boolean" then options[field]=not options[field]
        else options[field]=options[field]%5+1 end
        render()
    end)
end
settingsButtons[7]=button(editor,0,0,100,"Restaurar diseño",function()
    options=LR.displayOptions({success=options.success,error=options.error})
    db.display=options
    center()
    render()
end)
settingsButtons[8]=button(editor,0,0,100,"Volver a rotaciones",function() view="setup" render() end)
liveButtons[1]=button(live,12,192,95,"Saltar",skip)
liveButtons[2]=button(live,112,192,102,"Reiniciar",function() start("test") end)
liveButtons[3]=button(live,219,192,120,"Terminar",function() finish("Intento terminado.",true) end)
liveButtons[4]=button(live,344,192,109,"Opciones",function() finish("Test detenido.",false) end)
button(report,105,373,63,"<",function() page=page-1 drawReport() end)
button(report,173,373,63,">",function() page=page+1 drawReport() end)
button(report,243,373,174,"Rotaciones",function() view="setup" render() end)
button(report,424,373,208,"Repetir intento",function()
    local d=history().latest
    start(d.clock=="count" and "pre" or d.clock=="pull" and "auto" or "test",d.first)
end)
label(report,17,410,620,"GameFontHighlightSmall"):SetText("− Antes   ·   + Tarde   ·   Log y Tú indican el momento del lanzamiento completado.")
f:EnableMouseWheel(true)
f:SetScript("OnMouseWheel",function(_,d)
    if run then return end
    if view=="report" then page=page+(d>0 and -1 or 1) drawReport()
    else move(pos+(d>0 and -1 or 1)) end
end)
f:SetScript("OnHide",function()
    edit:ClearFocus() nameBox:ClearFocus()
    if run then finish("Intento detenido al cerrar la ventana.",false) end
    view="setup"
end)
f:SetScript("OnShow",function() init() render() end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "UPDATE_BINDINGS","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","PLAYER_SPECIALIZATION_CHANGED","SPELLS_CHANGED"}) do
    f:RegisterEvent(event)
end
f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
f:RegisterUnitEvent("UNIT_SPELLCAST_SENT","player")
f:RegisterEvent("DISPLAY_SIZE_CHANGED")
f:RegisterEvent("UI_SCALE_CHANGED")
local function specMatches()
    local spec=C_SpecializationInfo
    local index=spec.GetSpecialization()
    if not index then return false end
    local id=spec.GetSpecializationInfo(index)
    return id==current.spec
end
local queued=false
f:SetScript("OnEvent",function(_,event,...)
    if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        if options then restorePosition() end
        return
    end
    if event=="UNIT_SPELLCAST_SENT" then
        local unit,_,guid,id=...
        if run and not (issecretvalue and (issecretvalue(unit) or issecretvalue(guid) or issecretvalue(id)))
            and unit=="player" and guid and id then sent[guid]=id end
        return
    end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
        local unit,guid,id=...
        onCast(unit,guid,id)
        return
    end
    init()
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then
        LR.installMinimap(db,openFromMap,function() return run end)
    end
    if event=="PLAYER_REGEN_DISABLED" then
        if not run and db.auto and current and #events>0 and specMatches() then
            local open=pending
            start("auto")
            if run and open and now()-open.time<1000 then onCast("player",open.guid,open.id,open.time) end
        elseif not run and current and db.auto then
            status:SetText("Revisa la especialización y los filtros de la rotación.")
        end
        pending=nil
        render()
    elseif event=="PLAYER_REGEN_ENABLED" then
        if run and (autoRun or run.data.last) then finish("Fin del combate.",true) end
        cacheBindings()
        render()
    elseif not queued and current and not InCombatLockdown() then
        queued=true
        C_Timer.After(.15,function() queued=false cacheBindings() render() end)
    end
end)
SLASH_LOGROTATION1="/logrotation"
SLASH_LOGROTATION2="/logrot"
SlashCmdList.LOGROTATION=function(msg)
    init()
    local cmd=(msg or ""):lower():match("^%s*(%S*)")
    if cmd=="test" or cmd=="pre" then f:Show() start(cmd)
    elseif cmd=="stop" then finish("Test detenido.",true)
    elseif cmd=="next" then if f:IsShown() then skip() end
    elseif cmd=="reset" then f:Show() if run then start("test") else view="setup" move(1) end
    elseif cmd=="stats" then f:Show() if run then finish("Test detenido.",false) end showReport()
    elseif cmd=="center" then
        center()
        f:Show()
    elseif cmd=="minimap" then
        if LR.resetMinimap then LR.resetMinimap() end
    elseif cmd=="design" then
        if run then print("LogRotation: termina el intento para cambiar el diseño.") return end
        view="design"
        f:Show()
        render()
    elseif cmd=="auto" then
        db.auto=not db.auto
        pending=nil
        print("LogRotation: inicio automático "..(db.auto and "activado." or "desactivado."))
        render()
    else f:SetShown(not f:IsShown()) end
end
