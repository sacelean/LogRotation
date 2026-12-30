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
local UI=LR.ui
local label,button=UI.label,UI.button
local pages,actions={},{}
local header,training,library,form,settings,reportUI,exportUI
local title,display,timing,feedback
local recording,recorder
local section,editor,repeatOn
local filterEditor,selection=nil,""
local speed,restartOnError,recoveryRange,pacing=100,false
local function sectionFirst() return section and section.first or 1 end
-- nil prepara al jugador, 0 inicia directamente y un valor positivo mide el prepull.
local expanded,delay=false,nil
local status=label(f,18,0,614,"GameFontHighlightSmall")
status:ClearAllPoints()
status:SetPoint("BOTTOM",0,10)
status:SetJustifyH("CENTER")
local function page(key)
    if not pages[key] then
        local p=CreateFrame("Frame",nil,f)
        p:SetPoint("TOPLEFT",0,-80)
        p:SetSize(650,434)
        p:Hide()
        pages[key]=p
    end
    return pages[key]
end
local activeIDs,excludedIDs,sent={},{},{}
local db,profile,current,run,options
local events,keys={},{}
local pos,view=1,"setup"
local autoRun,pending,finished,notice=false,nil,false,nil
local modes={hybrid="Híbrido",step="Secuencial",chrono="Cronológico"}
local groups={"Rotación principal","Con utilidades","Con objetos","Todo"}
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
local function showCards(list,first)
    first=first or pos
    local from=run and run.data.first or first
    local limit=run and run.limit or section and section.limit or #events
    for i,c in ipairs(list) do
        local index=first+i-1
        local e=index<=limit and events[index] or nil
        if c.slot then
            if i>options.count then e=nil end
            c.slot:SetShown(e~=nil or (view=="design" and #events==0 and i<=options.count))
        end
        local spell=e and C_Spell.GetSpellInfo(e.spellID)
        c.icon:SetTexture(e and (spell and spell.iconID or 134400) or nil)
        c.key:SetText(e and keys[e.spellID] or "")
        c.name:SetText(e and (spell and spell.name or ("ID "..e.spellID)) or "")
        c.detail:SetText(e and stamp(LR.atSpeed(e.start,run and run.data.speed or speed)) or "")
        -- Solo pasos contiguos de la secuencia filtrada, sin retroceder antes del inicio.
        local previous=index>from and events[index-1]
        if run and run.data.rows[index] then previous=nil end
        LR.setCardTarget(c,e and e.target,previous and previous.target)
        if c.slot and view=="design" and #events==0 and i<=options.count then
            c.icon:SetTexture(134400)
            c.name:SetText(i==1 and "Actual" or "Paso "..i)
        end
    end
end
local function cacheBindings()
    if not current or InCombatLockdown() then return end
    keys={}
    local index=LR.bindingIndex()
    for _,e in ipairs(current.events) do
        if keys[e.spellID]==nil then keys[e.spellID]=LR.binding(e.spellID,index) or "" end
    end
end
local function saveAttempt(attempt)
    local history=LR.filterHistory(profile,selection,true)
    attempt.data.selection=history.selection
    LR.saveAttempt(history,attempt,GetServerTime())
end
-- Aviso privado hasta el inicio del test o el cero del prepull medido.
local pull,pullSeconds,lastNumber
local function stopPull()
    if not pullSeconds then return end
    pullSeconds,lastNumber=nil,nil
    pull:Hide()
    display.jump:SetEnabled(not run or not run.pausedAt)
    if not run or not run.loop then
        f:UnregisterEvent("PLAYER_TARGET_CHANGED")
        f:UnregisterEvent("ENCOUNTER_START")
    end
    if run and run.mode=="step" then f:SetScript("OnUpdate",nil) end
end
local function preparePull(seconds)
    if not pull then
        pull=CreateFrame("Frame",nil,f)
        pull:SetSize(160,84)
        pull:SetPoint("BOTTOM",f,"TOP",0,6)
        pull:SetClampedToScreen(true)
        pull:Hide()
        local number=pull:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        number:SetPoint("CENTER")
        number:SetScale(3.5)
        number:SetShadowColor(0,0,0,1)
        number:SetShadowOffset(1,-1)
        pull.number=number
    end
    pullSeconds=seconds
    if not run.loop then
        f:RegisterEvent("PLAYER_TARGET_CHANGED")
        f:RegisterEvent("ENCOUNTER_START")
    end
end

local function clockText()
    if not run then return end
    if run.pausedAt then
        timing:SetText("En pausa")
        feedback:SetText("Pulsa Reanudar para continuar en este paso.")
        return
    end
    local e=events[pos]
    local at=now()
    local elapsed=run:elapsed(at)
    if pullSeconds then
        local deadline=run.countEnd or run.started
        local remaining=math.ceil((deadline-at)/1000)
        if remaining<=0 then stopPull()
        elseif remaining<=pullSeconds and remaining~=lastNumber then
            lastNumber=remaining
            pull.number:SetText(remaining)
            pull:Show()
            if at<run.started then
                display.jump:SetEnabled(false)
                display.bar:Hide()
                timing:SetText("Prepárate para la primera habilidad.")
                feedback:SetText(notice or "La práctica empieza al terminar la cuenta.")
            end
        end
        if at<run.started then return end
    end
    local fraction,index=run:progress(at)
    display.bar:SetShown(fraction~=nil)
    if fraction then
        display.bar:SetValue(fraction)
        e=events[index]
    end
    if not elapsed then
        timing:SetText("El primer acierto inicia el reloj del intento.")
    elseif run.mode=="step" and run.clock=="raid" and elapsed<0 then
        timing:SetText(string.format("Cuenta de banda   ·   %.1f s", -elapsed/1000))
    elseif run.mode=="step" then
        timing:SetText("Secuencial   ·   Avanza al acertar la habilidad.")
    else
        local target=LR.atSpeed(e.start,run.data.speed)
        local untilStart=target-elapsed
        local text=untilStart>0 and string.format("En %.2f s",untilStart/1000) or string.format("Ahora   ·   +%.2f s",-untilStart/1000)
        if not index and run.data.rows[pos] then text="Registrado" end
        timing:SetText(stamp(elapsed).."   ·   "..text.."   ·   Inicio "..stamp(target))
    end
    if notice then
        feedback:SetText(notice)
    elseif run.lastDelta then
        local t=run.lastDelta
        local what=math.abs(t)<=250 and "A tiempo" or t<0 and "Adelantado" or "Retrasado"
        feedback:SetText(what.."   "..delta(t))
    elseif run.data.hits>0 then
        feedback:SetText(LR.feedbackColor("anchor","Acierto   ·   Reloj sincronizado"))
    elseif (pullSeconds or run.clock=="raid") and elapsed and elapsed<LR.atSpeed(events[pos].start,run.data.speed) then
        feedback:SetText("Prepárate para la primera habilidad.")
    else feedback:SetText("Lanza la primera habilidad.") end
end
local start,finish,skip,go,togglePause
local function restart(reason)
    if autoRun then start("test") return end
    -- Conservar la vista y los eventos del bucle entre intentos.
    local previous=run
    if previous.data.last then saveAttempt(previous) end
    stopPull()
    run,sent=nil,{}
    start(previous.kind,previous.data.first,previous.section,previous.loop,previous.data.leadSeconds,
        previous.recent,reason)
end
local liveWidth,liveHeight
local function liveView()
    if not display then
        local live=UI.panel(f)
        pages.live=live
        title=label(live,15,12,362,"GameFontNormal")
        display=LR.newDisplay(live,label)
        timing=label(live,0,0,400,"GameFontNormal")
        feedback=label(live,0,0,400)
        for _,text in ipairs({timing,feedback}) do
            text:ClearAllPoints()
            text:SetJustifyH("CENTER")
        end
        timing:SetPoint("TOP",display.bar,"BOTTOM",0,-7)
        feedback:SetPoint("TOP",display.bar,"BOTTOM",0,-27)
        local targetNotice=label(live,0,0,256,"GameFontNormalLarge")
        targetNotice:ClearAllPoints()
        targetNotice:SetJustifyH("CENTER")
        targetNotice:SetPoint("BOTTOM",0,14)
        display.cards[1].notice=targetNotice
        local jump=button(live,0,0,100,"Saltar",function() skip() end,"link")
        display.jump=jump
        jump:ClearAllPoints()
        jump:SetPoint("BOTTOMLEFT",12,9)
        local stop=button(live,0,0,100,"Terminar",function() finish("Intento terminado.",true) end,"link")
        stop:ClearAllPoints()
        stop:SetPoint("BOTTOMRIGHT",-12,9)
        display.pause=button(live,0,0,92,"Pausar",function() togglePause() end,"link")
        display.pause:ClearAllPoints()
        display.pause:SetPoint("TOPRIGHT",-84,-6)
        local more=button(live,0,0,46,"...",function(owner)
            local attempt=run
            MenuUtil.CreateContextMenu(owner,function(_,root)
                root:CreateButton("Reiniciar intento",function()
                    if run and run==attempt then restart() end
                end)
                root:CreateButton("Salir del entrenamiento",function()
                    if run and run==attempt then finish("Entrenamiento detenido.",false) end
                end)
            end)
        end,"link")
        more:ClearAllPoints()
        more:SetPoint("TOPRIGHT",-36,-6)
    end
    if not liveWidth then
        local y
        liveWidth,y=display:layout(options)
        liveHeight=y+94
        timing:SetWidth(liveWidth-32)
        feedback:SetWidth(liveWidth-32)
        title:SetWidth(liveWidth-(autoRun and 110 or 198))
    end
    display.pause:SetShown(not autoRun)
    display.pause:SetText(run.pausedAt and "Reanudar" or "Pausar")
    display.jump:SetEnabled(not run.pausedAt and now()>=run.started)
    local offset=run.section and run.section.first-1 or 0
    local lead=run.loop and ("Vuelta "..run.loop.lap) or modes[run.mode]
    if run.clock=="raid" then lead="Banda · "..lead end
    local pace=run.data.speed~=100 and (" · "..LR.speedLabel(run.data.speed)) or ""
    title:SetText(lead..pace.." · Paso "..(pos-offset).." / "..(run.limit-offset).." · "..run.data.hits.." aciertos")
    showCards(display.cards)
    clockText()
    return liveWidth,liveHeight
end

local function specialization()
    local api=C_SpecializationInfo
    local i=api.GetSpecialization()
    local id,name
    if i then id,name=api.GetSpecializationInfo(i) end
    local class=UnitClass and UnitClass("player")
    if id~=current.spec then return "Especialización distinta   ·   Se necesita la "..current.spec end
    return (class and class.."   ·   " or "")..(name or "Especialización "..current.spec)
end

local width,height,lastView
local function render()
    if not f:IsShown() then return end
    local w,h=650,514
    if view~=lastView then
        if lastView and pages[lastView] then pages[lastView]:Hide() end
        if lastView=="report" then reportUI:clear() end
        if lastView=="form" then form:clear() end
        if lastView=="section" then editor:clear() end
        if lastView=="filters" then filterEditor:clear() end
        if lastView=="export" then exportUI:clear() end
        local showHeader=view~="live" and view~="record"
        if showHeader and not header then header=UI.header(f,go) end
        if header then header:SetShown(showHeader) end
        status:SetShown(view=="setup" or view=="library")
        f:SetAlpha(view=="live" and LR.displayAlpha(options) or 1)
        if showHeader then
            local route=({filters="setup",section="setup",pacing="setup",form="library",export="library",report="history",emptyHistory="history"})[view] or view
            header:select(route)
        end
        lastView=view
    end
    if view=="live" then
        w,h=liveView()
    elseif view=="record" then
        h=recorder:draw(recording)
    elseif view=="setup" then
        if not training then training=UI.training(page(view),actions,groups) end
        local first=finished and sectionFirst() or pos
        local offset=sectionFirst()-1
        local content=training:draw({profile=profile,draft=recording,spec=profile and specialization(),pull=current and current.fight,
            origin=current and current.origin,mode=profile and modes[profile.mode],total=(section and section.limit or #events)-offset,
            pos=first-offset,custom=selection~="",expanded=expanded,count=options.count,delay=delay,section=section,loop=repeatOn,
            speed=speed,restart=restartOnError,recover=profile and profile.mode~="chrono" and recoveryRange})
        if profile then showCards(training.cards,first) end
        h=80+content
    elseif view=="library" then
        if not library then library=UI.library(page(view),actions) end
        library:draw(db.list,db.selected,recording)
    elseif view=="design" then
        if not settings then settings=UI.settings(page(view),actions) end
        h=80+settings:draw(options,db.auto,db.raidCountdown)
        showCards(settings.display.cards,1)
    elseif view=="report" then reportUI:draw()
    elseif view=="emptyHistory" then
        if not pages[view] then
            local p=page(view)
            local hint=label(p,18,75,614,"GameFontNormalLarge")
            hint:SetJustifyH("CENTER")
            hint:SetText("Aún no hay intentos")
            local note=label(p,18,118,614)
            note:SetJustifyH("CENTER")
            note:SetText("Practica con esta rotación, modo y filtro para ver aquí tus resultados.")
            button(p,185,173,280,"Ir a entrenar",function() go("setup") end,"primary")
        end
        h=344
    elseif view=="filters" then h=586
    elseif view=="pacing" then h=442
    elseif view=="section" then h=460
    elseif view=="export" then h=462
    elseif view=="form" then h=436 end
    if width~=w or height~=h then
        width,height=w,h
        f:SetSize(w,h)
        restorePosition()
    end
    pages[view]:Show()
end
local function rebuild()
    if current then
        events,activeIDs,excludedIDs,selection=LR.filterSteps(current.events,profile.filter,profile.rules)
    else
        events,activeIDs,excludedIDs,selection={},{},{},""
    end
    pending,finished,pos=nil,false,1
end
local function selectProfile(index,r)
    local p=db.list[index]
    local err
    if p and not r then
        r,err=LR.decode(p.code)
        if not r then
            status:SetText(err)
            return
        end
    end
    current,profile,db.selected=r,p,index
    section,repeatOn=nil,false
    speed,restartOnError,recoveryRange=100,false,nil
    keys={}
    rebuild()
    cacheBindings()
    LogRotationCode=p and p.code or nil
    status:SetText("")
    view="setup"
    render()
end
local function updateRaidEvents()
    local listen=db.auto and db.raidCountdown
    for _,event in ipairs({"START_PLAYER_COUNTDOWN","CANCEL_PLAYER_COUNTDOWN","STOP_TIMER_OF_TYPE"}) do
        if listen then f:RegisterEvent(event) else f:UnregisterEvent(event) end
    end
end
local function init()
    if db then return end
    LogRotationDB=LogRotationDB or {list={},selected=1,auto=true,lead=5}
    db=LogRotationDB
    updateRaidEvents()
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
local function showReport(historyList)
    local history=LR.filterHistory(profile,selection)
    local attempts=LR.attempts(history)
    if #attempts==0 then
        view="emptyHistory"
    else
        if not reportUI then
            local p=page("report")
            reportUI=LR.newReport(p,label(p,16,10,615,"GameFontNormalLarge"),label,button,stamp,delta,spellName,
                function() go("setup") end,
                function(d)
                    local saved=d.toMS and LR.section(events,d.fromMS,d.toMS)
                    if d.toMS and not saved then return end
                    section,repeatOn=saved,false
                    speed=d.speed or 100
                    local kind=(d.clock=="count" or d.clock=="raid") and "pre" or d.clock=="pull" and "auto"
                        or d.warmup and "prepare" or "direct"
                    start(kind,d.first,saved,nil,d.leadSeconds)
                end)
        end
        local filter=groups[profile.filter]
        if history.selection then filter=filter.." · Selección "..history.selection end
        reportUI:open(attempts,events,modes[profile.mode].."   ·   "..filter.."   ·   "..profile.name,historyList)
        view="report"
    end
    render()
end
finish=function(message,summaryView)
    if not run then return end
    stopPull()
    f:SetScript("OnUpdate",nil)
    local d=run.data
    local previousLap=run.afterError or (run.loop and run.loop.lap>1)
    if run.loop then
        f:UnregisterEvent("PLAYER_TARGET_CHANGED")
        f:UnregisterEvent("ENCOUNTER_START")
    end
    if run.raidPending then f:UnregisterEvent("ENCOUNTER_START") end
    -- El reloj cronológico por sí solo no genera un parcial al cancelar.
    local empty=run.raidPending and d.hits==0 and d.skipped==0 and #d.errors==0 and not run.hiddenAt
    if d.last and not empty then saveAttempt(run) end
    finished=run.done or false
    if run.section~=section or run.loop or run.clock=="raid" then pos=sectionFirst() end
    run,autoRun,pending=nil,false,nil
    sent={}
    view="setup"
    status:SetText(message)
    if summaryView and not empty and (d.last or previousLap) then showReport(false) else render() end
end
local function updatePosition()
    if run.done and run.raidPending then
        -- El hechizo que abre el combate puede confirmarse antes de REGEN_DISABLED.
        pos=run.pos
        render()
    elseif run.done and run.loop then
        run.loop.lap=run.loop.lap+1
        restart()
    elseif run.done then
        finish("Intento completado.",true)
    else
        pos=run.pos
        render()
    end
end
local function inEncounter()
    local value=C_InstanceEncounter and C_InstanceEncounter.IsEncounterInProgress()
    return (issecretvalue and issecretvalue(value)) or value
end
local ticker=0
local function tick(_,elapsed)
    if not run then return end
    ticker=ticker+elapsed
    if ticker<.05 then return end
    ticker=0
    local at=now()
    -- Mismo margen que para el lanzamiento que precede a REGEN_DISABLED.
    -- El encuentro puede comenzar antes de que el jugador entre en combate.
    if run.raidPending and at>=(run.checkCombatAt or run.zero+1000) then
        if not inEncounter() and not InCombatLockdown() then
            finish("Cuenta de banda terminada sin entrar en combate.",false)
            return
        end
        run.checkCombatAt=at+1000
    end
    if run.clock=="raid" and run.mode=="step" and not run.raidPending and at>=run.zero then
        f:SetScript("OnUpdate",nil)
    end
    if at>=run.started and run:tick(at) then notice=nil updatePosition() else clockText() end
end
togglePause=function()
    if not run or autoRun then return end
    local at=now()
    if run:resume(at) then
        ticker=0
        if run.mode~="step" or pullSeconds then f:SetScript("OnUpdate",tick) end
    elseif run:pause(at) then
        f:SetScript("OnUpdate",nil)
        sent={}
        if pullSeconds then pull:Hide() lastNumber=nil end
    end
    render()
end
start=function(kind,where,part,loop,leadSeconds,recent,reason)
    if view=="record" then return end
    if #events==0 then
        view="setup"
        render()
        status:SetText(current and "Sin pasos. Restaura todos los pasos en Filtros avanzados." or "Importa un código LR1 antes del test.")
        return
    end
    if run then finish("Reiniciado.",false) end
    local clock="first"
    local warmup=kind=="prepare" and (loop or LR.isTrainingDummy()) and 3 or 0
    local showPull=(kind=="pre" or (kind=="test" and delay and delay>0)) and (loop or LR.isTrainingDummy())
    pos=loop and part.first or where or (part and part.first) or 1
    if kind=="raid" then
        clock="raid"
    elseif kind=="auto" then
        clock="pull"
        while events[pos] and events[pos].time<0 do pos=pos+1 end
        if not events[pos] then pos=sectionFirst() return end
    elseif kind=="pre" or showPull then clock="count"
    elseif profile.mode=="chrono" then clock="timeline" end
    leadSeconds=leadSeconds or db.lead
    run=LR.newAttempt(events,profile.mode,pos,now()+warmup*1000,clock,leadSeconds*1000,part,speed,recoveryRange)
    if warmup>0 then run.data.warmup=true end
    if clock=="count" then run.data.leadSeconds=leadSeconds end
    run.kind,run.loop=kind,loop
    autoRun=kind=="auto" or kind=="raid"
    run.restartOnError=not autoRun and restartOnError
    if run.raidPending then f:RegisterEvent("ENCOUNTER_START") end
    if loop or run.restartOnError then
        run.recent=recent or {slot=1,seen={},guids={}}
    end
    if loop then
        run.data.lap=loop.lap
        if view~="live" then
            f:RegisterEvent("PLAYER_TARGET_CHANGED")
            f:RegisterEvent("ENCOUNTER_START")
        end
    end
    if warmup>0 then preparePull(warmup)
    elseif showPull then preparePull(leadSeconds) end
    run.afterError=reason~=nil
    notice=reason and LR.feedbackColor("wrong","Reinicio   ·   Se esperaba "..spellName(reason))
    finished,pending,ticker=false,nil,0
    if view~="live" then liveWidth=nil end
    view="live"
    f:Show()
    render()
    if run.mode~="step" or pullSeconds or run.raidPending then f:SetScript("OnUpdate",tick) end
end
local function move(index)
    pos=repeatOn and sectionFirst() or math.max(sectionFirst(),math.min(section and section.limit or #events,index))
    finished=false
    render()
end
skip=function()
    if run then
        if run.pausedAt or now()<run.started then return end
        notice=nil
        run:skip()
        updatePosition()
    else move(pos+1) end
end
local function hiddenCast(guid)
    local at=now()
    if not run then
        -- Como en un inicio visible, solo enlazar un evento reciente con el pull.
        if db and db.auto and events[1] and not InCombatLockdown()
            and (not pending or pending.hidden or at-pending.time>=1000) then
            pending={time=at,hidden=true}
        end
        return
    end
    if guid then
        if run.seen[guid] then return end
        run.seen[guid]=true
        sent[guid]=nil
    end
    local unknown=run:unavailable(at)
    if unknown then notice="Lanzamiento oculto por WoW. Puedes usar Saltar."
    elseif run.pos~=pos then notice=nil end
    if run.done or run.pos~=pos then updatePosition()
    elseif unknown then clockText() end
end
local function onCast(unit,guid,id,recorded)
    local hiddenUnit=issecretvalue and issecretvalue(unit)
    if not hiddenUnit and unit~="player" then return end
    if issecretvalue and issecretvalue(guid) then guid=nil end
    -- Un éxito duplicado puede llegar tras un reinicio o un cambio de vuelta.
    local recent=run and run.recent
    if guid and recent then
        if recent.seen[guid] then sent[guid]=nil return end
        local slot=recent.slot
        local old=recent.guids[slot]
        if old then recent.seen[old]=nil end
        recent.guids[slot],recent.seen[guid],recent.slot=guid,true,slot%64+1
    end
    if hiddenUnit or (issecretvalue and issecretvalue(id)) then
        hiddenCast(guid)
        return
    end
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
    local at=recorded or now()
    local matched,expected,recovered,ambiguous=run:cast(at,id,guid)
    if matched then
        notice=nil
        if recovered then
            local step=recovered-(run.data.offset or 0)
            local result=run.lastDelta and delta(run.lastDelta) or "Reloj sincronizado"
            notice="Rotación retomada en el paso "..step.."   ·   "..result
        end
        LR.playCue(options,false)
    elseif expected and not (run.section and activeIDs[id] and not run.section.ids[id])
        and (activeIDs[id] or (fromPlayer and not excludedIDs[id])) then
        -- Ignorar efectos automáticos ajenos a la rotación y acciones filtradas.
        run:wrong(at,expected,id)
        LR.playCue(options,true)
        if run.restartOnError then restart(expected) return end
        local message=ambiguous and "Habilidad repetida. Usa Saltar o lanza "..spellName(expected)
            or "Error   ·   Se esperaba "..spellName(expected)
        notice=LR.feedbackColor("wrong",message)
        clockText()
    elseif run.pos~=pos then notice=nil end
    if matched or run.done or run.pos~=pos then updatePosition() end
end
go=function(route)
    if run or view=="record" then return end
    status:SetText("")
    if route=="history" then showReport(true) return end
    view=route
    render()
end

local function playerSpec()
    local api=C_SpecializationInfo
    local index=api.GetSpecialization()
    return index and api.GetSpecializationInfo(index)
end
-- Mientras la página está abierta se excluyen la práctica y la grabación.
-- Cerrar detiene la captura y conserva la revisión en memoria hasta /reload.
function actions.record()
    if run or InCombatLockdown() or (view~="library" and view~="setup") then return end
    if not recording then
        if not LR.isTrainingDummy() then
            status:SetText("Selecciona un muñeco de entrenamiento reconocido para grabar.")
            return
        end
        local spec=playerSpec()
        if not spec then status:SetText("Elige una especialización antes de grabar.") return end
        recording=LR.newRecording(spec)
        f:RegisterEvent("ENCOUNTER_START")
        if not recorder then
            pages.record=UI.panel(f)
            recorder=UI.recording(pages.record,actions,spellName)
        end
        recorder.name:SetText("")
    end
    pending=nil
    view="record"
    render()
end
function actions.stopRecording(reason)
    if view~="record" or not recording.casts then return end
    recording:stop(reason)
    f:UnregisterEvent("ENCOUNTER_START")
    render()
end
function actions.recordPage(by)
    if view~="record" or recording.casts then return end
    recording.page=recording.page+by
    render()
end
local function clearRecording()
    recorder.name:ClearFocus()
    recorder.name:SetText("")
    recording=nil
    view="library"
end
function actions.discardRecording()
    if view~="record" or recording.casts then return end
    clearRecording()
    go("library")
end
function actions.saveRecording()
    if view~="record" or InCombatLockdown() then return end
    local code=recording:encode()
    if not code then return end
    local decoded,err=LR.decode(code)
    if not decoded then recorder.message:SetText(err) return end
    local name=recorder.name:GetText():gsub("|",""):match("^%s*(.-)%s*$")
    if name=="" then name="Opener "..(#db.list+1) end
    db.list[#db.list+1]={name=name,code=code,recorded=true,mode="hybrid",filter=1,history={}}
    clearRecording()
    selectProfile(#db.list,decoded)
    status:SetText("Grabación guardada. Elige el modo y pulsa Empezar práctica.")
end

local function findItem(item)
    for i,p in ipairs(db.list) do if p==item then return i end end
end
local function submit()
    if run or view~="form" or InCombatLockdown() or not f:IsShown() then return end
    local name=form.name:GetText():gsub("|",""):match("^%s*(.-)%s*$")
    if form.kind=="import" then
        local code=form.code:GetText():match("^%s*(.-)%s*$")
        local r,err=LR.decode(code)
        if not r then form.message:SetText("|cffff8989"..err.."|r") return end
        form.draftName,form.draftCode=nil,nil
        for i,p in ipairs(db.list) do
            if not p.recorded and p.code==code then
                if name~="" then p.name=name end
                selectProfile(i)
                return
            end
        end
        if name=="" then
            if r.origin=="opener" then name="Opener compartido · "..r.spec
            elseif r.origin=="shared" then name="Rotación compartida · "..r.spec
            else name="Spec "..r.spec.." · Actor "..r.source end
        end
        db.list[#db.list+1]={name=name,code=code,mode="hybrid",filter=1,history={}}
        selectProfile(#db.list,r)
    else
        local i=findItem(form.item)
        if not i then go("library") return end
        if form.kind=="rename" then
            if name=="" then form.message:SetText("Escribe un nombre.") return end
            db.list[i].name=name
        elseif form.kind=="delete" then
            local selected=db.selected
            table.remove(db.list,i)
            if i==selected then
                -- Si otra importación guardada está dañada, nunca reactivar la eliminada.
                db.selected=math.max(1,math.min(i,#db.list))
                current,profile,LogRotationCode=nil,nil,nil
                rebuild()
                selectProfile(db.selected)
            elseif i<selected then db.selected=selected-1 end
        end
        go("library")
    end
end
function actions.manage(item,kind)
    if run or InCombatLockdown() or not f:IsShown() then return end
    if kind~="import" and (view~="library" or not findItem(item)) then return end
    if kind=="export" then
        local code,data=LR.exportCode(item.code)
        if not code then status:SetText(data) return end
        if not exportUI then exportUI=UI.export(page("export"),actions.library) end
        go("export")
        exportUI:open(item.name,code,data)
        return
    end
    if not form then
        form=UI.form(page("form"),submit,function()
            if form.kind=="import" then form.draftName,form.draftCode=nil,nil end
            actions.library()
        end)
    end
    form:open(kind,item)
    go("form")
end
function actions.importPage() actions.manage(nil,"import") end
function actions.library() go("library") end
function actions.select(item)
    if run or view~="library" or InCombatLockdown() then return end
    local index=findItem(item)
    if index then selectProfile(index) end
end
function actions.scroll(by)
    library.page=library.page+by
    render()
end
function actions.expand()
    expanded=not expanded
    render()
end
local function preparing() return view=="setup" and f:IsShown() and profile and not run end
function actions.pacing()
    if not preparing() then return end
    if not pacing then pacing=UI.pacing(page("pacing"),actions) end
    pacing:open(speed,restartOnError,recoveryRange,profile.mode)
    go("pacing")
end
function actions.cancelPacing()
    if view=="pacing" then go("setup") end
end
function actions.applyPacing(value,restart,range)
    if view~="pacing" or run then return end
    speed,restartOnError,recoveryRange=value,restart,range
    go("setup")
end
function actions.section()
    if not preparing() then return end
    if not editor then editor=UI.section(page("section"),actions) end
    editor:open(section,repeatOn)
    go("section")
end
function actions.cancelSection()
    if view=="section" then go("setup") end
end
function actions.applySection(value,low,high,loop)
    if view~="section" or run then return end
    local nextSection,err
    if value~=0 then
        local fromMS,toMS
        if value==-1 then
            fromMS,toMS=LR.parseSeconds(low),LR.parseSeconds(high)
            if not fromMS or not toMS then
                editor.message:SetText("Escribe los dos tiempos en segundos, con hasta tres decimales.")
                return
            end
        else
            fromMS,toMS=-60000,value*1000
        end
        nextSection,err=LR.section(events,fromMS,toMS)
        if not nextSection then editor.message:SetText(err) return end
    end
    section=nextSection
    repeatOn=section and loop or false
    pos,finished=sectionFirst(),false
    go("setup")
end
function actions.mode(mode)
    if not preparing() then return end
    profile.mode=mode
    render()
end
local function changeFilter(index)
    profile.filter=index
    rebuild()
    local message=#events==0 and "Sin pasos. Restaura todos los pasos en Filtros avanzados." or ""
    if section then
        local old=section
        section=LR.section(events,old.fromMS,old.toMS)
        if section then
            pos=section.first
        else
            repeatOn=false
            message="El filtro deja vacío el tramo. Se ha vuelto a la rotación completa."
        end
    end
    status:SetText(message)
    render()
end
function actions.filter(index)
    if preparing() then changeFilter(index) end
end
function actions.filters()
    if not preparing() or InCombatLockdown() then return end
    if not filterEditor then filterEditor=UI.filters(page("filters"),actions,groups,spellName) end
    filterEditor:open(current.events,profile)
    go("filters")
end
function actions.cancelFilters()
    if view=="filters" then go("setup") end
end
function actions.applyFilters(index,rules)
    if view~="filters" or run or InCombatLockdown() then return end
    profile.rules=rules
    view="setup"
    changeFilter(index)
end
function actions.delay(seconds)
    if not preparing() then return end
    delay=seconds
    if seconds and seconds>0 then db.lead=seconds end
    render()
end
function actions.start()
    if not preparing() then return end
    if repeatOn and not LR.isTrainingDummy() then
        status:SetText("Selecciona un muñeco reconocido o desactiva Repetir en bucle.")
        return
    end
    start(not delay and "prepare" or delay>0 and "pre" or "test",
        finished and sectionFirst() or pos,section,repeatOn and {lap=1} or nil)
end
function actions.reset() move(sectionFirst()) end
function actions.prev() move((finished and sectionFirst() or pos)-1) end
function actions.next() move((finished and sectionFirst() or pos)+1) end
function actions.set(key,value)
    if view~="design" or run then return end
    if key=="auto" or key=="raidCountdown" then
        db[key]=value
        pending=nil
        updateRaidEvents()
    else options[key]=value end
    render()
end
function actions.restore()
    options=LR.displayOptions({success=options.success,error=options.error})
    db.display=options
    center()
    render()
end

local function openFromMap(action)
    if view=="record" then
        if action=="finish" then actions.stopRecording() else f:Show() f:Raise() end
        return
    end
    if run then
        if action=="finish" then finish("Intento terminado.",true)
        else f:Show() f:Raise() end
        return
    end
    if action=="finish" or action=="resume" then return end
    if action=="toggle" and f:IsShown() and view=="setup" then f:Hide() return end
    f:Show()
    f:Raise()
    if action=="test" or action=="pre" then start(action,nil,section)
    else go(action=="toggle" and "setup" or action) end
end
f:EnableMouseWheel(true)
f:SetScript("OnMouseWheel",function(_,d)
    if run then return end
    local by=d>0 and -1 or 1
    if view=="record" then actions.recordPage(by)
    elseif view=="report" then reportUI:scroll(by)
    elseif view=="filters" then filterEditor:scroll(by)
    elseif view=="library" then actions.scroll(by)
    elseif view=="setup" and profile then move((finished and sectionFirst() or pos)+by) end
end)
f:SetScript("OnHide",function()
    if view=="record" then
        actions.stopRecording()
        recorder.name:ClearFocus()
        if #recording.steps==0 then clearRecording() end
    end
    if run then finish("Intento detenido al cerrar la ventana.",false) end
    if reportUI then reportUI:clear() end
    if form then form:clear() end
    if exportUI then exportUI:clear() end
    if editor then editor:clear() end
    if filterEditor then filterEditor:clear() end
    view="setup"
end)
f:SetScript("OnShow",function() init() render() end)
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "UPDATE_BINDINGS","UPDATE_MACROS","UPDATE_SHAPESHIFT_FORM",
    "ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED","PLAYER_SPECIALIZATION_CHANGED","SPELLS_CHANGED"}) do
    f:RegisterEvent(event)
end
f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
f:RegisterUnitEvent("UNIT_SPELLCAST_SENT","player")
f:RegisterEvent("DISPLAY_SIZE_CHANGED")
f:RegisterEvent("UI_SCALE_CHANGED")
local function specMatches()
    return playerSpec()==current.spec
end
local function activeAttempt()
    if view=="record" then return nil,recording end
    return run
end
local function ensureMinimap()
    if LR.installMinimap then LR.installMinimap(db,openFromMap,activeAttempt) end
end
-- Retail 12.1.7, Blizzard_FrameXML/Timer.lua. El segundo argumento es el
-- tiempo restante. El tercero es la duración original de la cuenta.
local function inRaid()
    local value=IsInRaid and IsInRaid()
    return not (issecretvalue and issecretvalue(value)) and value
end
local function raidCountdown(seconds)
    if not db or not db.auto or not db.raidCountdown or view=="record"
        or (run and (not run.raidPending or run.encounter)) or InCombatLockdown()
        or not inRaid() or inEncounter() or not current or not specMatches() then return end
    local first,lead
    if not (issecretvalue and issecretvalue(seconds)) then first,lead=LR.raidStart(events,seconds) end
    if not first then
        if run then finish("Cuenta de banda sin referencia. Se esperará al combate.",false) end
        return
    end
    if run and run.zero==now()+lead then
        run.cancelRequested=nil
        return
    end
    if view=="form" then form:saveDraft() end
    start("raid",first,nil,nil,lead/1000)
end

local function cancelRaid()
    if not run or not run.raidPending or run.encounter then return end
    -- WoW también retira la cuenta al entrar en un encuentro. Dar margen
    -- a los eventos de ese mismo fotograma y no cancelar una cuenta nueva.
    local previous=run
    previous.cancelRequested=true
    C_Timer.After(0,function()
        if run==previous and run.cancelRequested and run.raidPending and not run.encounter
            and not InCombatLockdown() and not inEncounter() then
            finish("Cuenta de banda cancelada.",false)
        end
    end)
end
local queued=false
f:SetScript("OnEvent",function(_,event,...)
    if view=="record" then
        if event=="UNIT_SPELLCAST_SENT" then
            local unit,_,guid,id=...
            recording:observe(unit,guid,id)
            return
        elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
            local unit,guid,id=...
            if recording:observe(unit,guid,id,now()) then
                if not recording.casts then f:UnregisterEvent("ENCOUNTER_START") end
                render()
            end
            return
        elseif event=="PLAYER_SPECIALIZATION_CHANGED" and recording.casts then
            if playerSpec()~=recording.spec then
                actions.stopRecording("Ha cambiado tu especialización. Se detuvo la grabación.")
            end
            return
        elseif event=="ENCOUNTER_START" then
            actions.stopRecording("Ha empezado un encuentro. Se detuvo la grabación.")
            return
        elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
            render()
            return
        end
    end
    if event=="START_PLAYER_COUNTDOWN" then
        local _,seconds=...
        raidCountdown(seconds)
        return
    elseif event=="CANCEL_PLAYER_COUNTDOWN" then
        cancelRaid()
        return
    elseif event=="STOP_TIMER_OF_TYPE" then
        local timerType=...
        if run and run.raidPending and not (issecretvalue and issecretvalue(timerType))
            and Enum and Enum.StartTimerType and timerType==Enum.StartTimerType.PlayerCountdown then
            cancelRaid()
        end
        return
    end
    if run and run.raidPending then
        if event=="ENCOUNTER_START" then
            run.encounter=true
            return
        elseif event=="PLAYER_REGEN_DISABLED" then
            run.raidPending=nil
            f:UnregisterEvent("ENCOUNTER_START")
            if run.done then finish("Intento completado.",true) return end
        elseif event=="PLAYER_ENTERING_WORLD" or (event=="PLAYER_SPECIALIZATION_CHANGED" and not specMatches()) then
            finish("Cuenta de banda interrumpida.",false)
        end
    end
    if event=="PLAYER_TARGET_CHANGED" or event=="ENCOUNTER_START" then
        if run and run.loop then
            finish("Bucle detenido al cambiar de objetivo o iniciar un encuentro.",true)
            return
        end
        if run and (run.pausedAt or now())<run.started then finish("Preparación cancelada.",false) return end
        stopPull()
        clockText()
        return
    end
    if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        if options then restorePosition() end
        return
    end
    if run and (event=="UNIT_SPELLCAST_SENT" or event=="UNIT_SPELLCAST_SUCCEEDED")
        and (run.pausedAt or (pullSeconds and now()<run.started)) then return end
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
        ensureMinimap()
    end
    if event=="PLAYER_REGEN_DISABLED" then
        if view=="filters" then go("setup") end
        if view=="form" then form:saveDraft() go("library") end
        if view=="export" then go("library") end
        if not run and db.auto and current and #events>0 and specMatches() then
            local open=pending
            start("auto")
            if run and open and now()-open.time<1000 then
                if open.hidden then hiddenCast()
                else onCast("player",open.guid,open.id,open.time) end
            end
        elseif not run and current and db.auto then
            status:SetText("Revisa la especialización y los filtros de la rotación.")
        end
        pending=nil
        render()
    elseif event=="PLAYER_REGEN_ENABLED" then
        if run and not run.pausedAt and not run.loop and (autoRun or run.data.last) then finish("Fin del combate.",true) end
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
    if view=="record" and cmd~="" and cmd~="center" and cmd~="minimap" then
        if cmd=="stop" then actions.stopRecording()
        else print("LogRotation: termina y guarda o descarta la grabación antes de continuar.") end
        return
    end
    if cmd=="test" or cmd=="pre" then f:Show() start(cmd,nil,section)
    elseif cmd=="stop" then finish("Test detenido.",true)
    elseif cmd=="next" then if f:IsShown() then skip() end
    elseif cmd=="reset" then f:Show() if run then restart() else view="setup" move(sectionFirst()) end
    elseif cmd=="stats" then f:Show() if run then finish("Test detenido.",false) end showReport()
    elseif cmd=="center" then
        center()
        f:Show()
    elseif cmd=="minimap" then
        ensureMinimap()
        if not LR.installMinimap then
            print("LogRotation: revisa Minimap.lua. Actualiza la carpeta LogRotation completa y reinicia WoW.")
        elseif not LR.resetMinimap then
            print("LogRotation: minimapa no disponible. Repite /logrot minimap cuando aparezca.")
        elseif LR.resetMinimap()=="grouped" then
            print("LogRotation: el botón está en el agrupador. Abre su barra para verlo.")
        else
            print("LogRotation: botón restablecido en el borde inferior izquierdo del minimapa.")
        end
    elseif cmd=="design" then
        if run then print("LogRotation: termina el intento para cambiar el diseño.") return end
        view="design"
        f:Show()
        render()
    elseif cmd=="auto" then
        db.auto=not db.auto
        updateRaidEvents()
        if not db.auto and run and run.raidPending then finish("Cuenta de banda desactivada.",false) end
        pending=nil
        print("LogRotation: inicio automático "..(db.auto and "activado." or "desactivado."))
        render()
    else f:SetShown(not f:IsShown()) end
end
