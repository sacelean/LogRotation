local _, LR = ...
local f = CreateFrame("Frame", "LogRotationPreview", UIParent, "BackdropTemplate")
f:Hide()
f:SetSize(640, 364)
f:SetPoint("CENTER")
f:SetFrameStrata("DIALOG")
f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8", edgeFile="Interface/Buttons/WHITE8X8",edgeSize=1})
f:SetBackdropColor(.045,.047,.085,.99)
f:SetBackdropBorderColor(.38,.34,.61)
f:EnableMouse(true)
f:SetMovable(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", function(self) self:StartMoving() end)
f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
table.insert(UISpecialFrames, "LogRotationPreview")
local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
close:SetPoint("TOPRIGHT",-4,-4)
local function label(x,y,w,font,txt)
    local l=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetWidth(w)
    l:SetJustifyH("LEFT")
    l:SetText(txt or "")
    return l
end
local function button(x,y,w,text,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,26)
    b:SetText(text)
    b:SetScript("OnClick",fn)
    return b
end
local title=label(20,18,310,"GameFontNormalLarge","LogRotation   /   Vista previa")
local info=label(334,20,260,"GameFontHighlightSmall")
local edit=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
edit:SetAutoFocus(false)
edit:SetMaxLetters(65537)
edit:SetSize(332,27)
edit:SetPoint("TOPLEFT",26,-50)
edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
edit:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
local status=label(20,86,602,"GameFontHighlightSmall","Pega un código LR1 y pulsa Importar para ver la rotación.")
local cards={}
for i,x in ipairs({20,249,440}) do
    local size=i==1 and 66 or 48
    local icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetSize(size,size)
    icon:SetPoint("TOPLEFT",x,-141)
    icon:SetTexCoord(.07,.93,.07,.93)
    label(x,117,166,"GameFontNormal",({"Actual","Siguiente","Después"})[i])
    cards[i]={icon=icon, key=label(x+size+8,151,115,"GameFontNormalLarge"),
        name=label(x,215,i==1 and 217 or 179,"GameFontHighlight"),
        detail=label(x,251,178,"GameFontHighlightSmall")}
end
local current,events,pos,extras=nil,{},1,false
local testing, lastCast, finished=false,nil,false
local testButton, nextButton, importButton
local keys={}
-- Consultar las barras fuera de combate, una vez por cada hechizo distinto.
local function cacheBindings()
    if not current or InCombatLockdown() then return end
    keys={}
    for _,e in ipairs(current.events) do
        if keys[e.spellID]==nil then
            keys[e.spellID]=LR.binding(e.spellID) or ""
        end
    end
end
local counter=label(20,294,125,"GameFontNormal")
local targets={B="Jefe",A="Add",F="Aliado",S="Propio",X=""}
local function render()
    if not f:IsShown() then return end
    title:SetText(testing and "LogRotation   /   Test activo" or "LogRotation   /   Vista previa")
    testButton:SetText(testing and "Detener test" or "Iniciar test")
    nextButton:SetText(testing and "Saltar" or "Siguiente")
    local editable=not testing and not InCombatLockdown()
    if not editable then edit:ClearFocus() end
    edit:SetShown(editable)
    importButton:SetShown(editable)
    counter:SetText(#events>0 and (pos .. " / " .. #events) or "Sin pasos")
    for i,c in ipairs(cards) do
        local e=events[pos+i-1]
        local spell=e and C_Spell.GetSpellInfo(e.spellID)
        c.icon:SetTexture(e and (spell and spell.iconID or 134400) or nil)
        c.key:SetText(e and keys[e.spellID] or "")
        c.name:SetText(e and (spell and spell.name or ("ID "..e.spellID)) or "")
        if e then
            local m=math.abs(e.start)
            c.detail:SetText(string.format("%s%02d:%02d.%03d  %s%s",e.start<0 and "-" or "",
                math.floor(m/60000), math.floor(m/1000)%60,m%1000,e.duration>0 and "~ " or "",targets[e.target]))
        else c.detail:SetText("") end
    end
end
local function stopTest(message)
    testing=false
    f:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    status:SetText(message)
    render()
end
local function startTest(restart)
    if #events==0 then
        status:SetText(current and "Activa los extras para ver los pasos de esta rotación."
            or "Importa un código LR1 fuera de combate para iniciar el test.")
        return
    end
    if restart or finished then pos=1 end
    cacheBindings()
    if not testing then f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player") end
    testing,lastCast,finished=true,nil,false
    status:SetText("Lanza la habilidad actual. Usa Saltar si no puedes lanzarla en el muñeco.")
    render()
end
local function advance()
    if pos<#events then
        pos=pos+1
        if testing then status:SetText("Paso siguiente. Lanza la habilidad actual o pulsa Saltar.") end
        render()
    elseif testing then
        finished=true
        stopTest("Test completado. Pulsa Iniciar test para volver al primer paso.")
    end
end
local function onCast(unit, guid, spellID)
    if not testing or not f:IsShown() or not events[pos] then return end
    -- El evento se registra solo para el jugador. Nunca comparar valores secretos.
    if not (issecretvalue and issecretvalue(unit)) and unit~="player" then return end
    if issecretvalue and issecretvalue(spellID) then
        status:SetText("WoW oculta este lanzamiento. Usa Saltar para avanzar manualmente.")
        return
    end
    if issecretvalue and issecretvalue(guid) then guid=nil end
    if guid and guid==lastCast then return end
    if spellID~=events[pos].spellID then return end
    lastCast=guid
    advance()
end
local function rebuild(anchor)
    events={}
    pos=1
    if current then
        for _,e in ipairs(current.events) do
            if extras or e.group=="R" then
                events[#events+1]=e
                if anchor and e.index<anchor then pos=#events+1 end
            end
        end
    end
    pos=math.max(1,math.min(pos,#events))
    render()
end
local function loadCode(code,save)
    local r,err=LR.decode(code)
    if not r then status:SetText("|cffff8989"..err.."|r") return end
    current=r
    for i,e in ipairs(r.events) do e.index=i end
    finished=false
    keys={}
    cacheBindings()
    if save then LogRotationCode=code end
    edit:SetText(code)
    edit:SetCursorPosition(0)
    edit:ClearFocus()
    info:SetText("Spec "..r.spec.."    Pull "..r.fight.."    Actor "..r.source)
    status:SetText(#r.events.." entradas    ·    "..(save and "Rotación guardada" or "Rotación cargada"))
    rebuild()
end
local function import()
    if not testing and not InCombatLockdown() then loadCode(edit:GetText(),true) end
end
edit:SetScript("OnEnterPressed",import)
importButton=button(370,50,100,"Importar",import)
testButton=button(480,50,138,"Iniciar test",function()
    if testing then stopTest("Test detenido. Puedes reanudarlo desde el paso actual.")
    else startTest(false) end
end)
local function moveTo(index)
    pos=math.max(1,math.min(#events,index))
    finished=false
    if testing then status:SetText("Lanza la habilidad actual o pulsa Saltar.") end
    render()
end
button(145,286,70,"Inicio",function() moveTo(1) end)
button(220,286,95,"Anterior",function() moveTo(pos-1) end)
nextButton=button(320,286,100,"Siguiente",advance)
button(440,286,180,"Ver también extras",function(self)
    extras=not extras
    self:SetText(extras and "Solo rotación" or "Ver también extras")
    rebuild(events[pos] and events[pos].index)
    if testing and #events==0 then stopTest("Sin pasos visibles. Activa los extras.") end
end)
label(20,332,605,"GameFontHighlightSmall","~ Inicio estimado    ·    Teclas de tus barras    ·    /logrot test para reiniciar")
f:SetScript("OnMouseWheel",function(_,d)
    moveTo(pos+(d>0 and -1 or 1))
end)
f:EnableMouseWheel(true)
f:SetScript("OnHide",function()
    edit:ClearFocus()
    if testing then stopTest("Test detenido al cerrar la ventana.") end
end)
f:SetScript("OnShow",function()
    if not current and LogRotationCode then
        loadCode(LogRotationCode,false)
    else
        cacheBindings()
        render()
    end
    if not current and InCombatLockdown() then
        status:SetText("Importa un código LR1 cuando salgas de combate.")
    end
end)
for _,event in ipairs({"UPDATE_BINDINGS","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED",
    "PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD","SPELLS_CHANGED"}) do f:RegisterEvent(event) end
local queued=false
f:SetScript("OnEvent",function(self,event,...)
    if event=="UNIT_SPELLCAST_SUCCEEDED" then onCast(...) return end
    if event=="PLAYER_REGEN_DISABLED" then
        if not current then status:SetText("Importa un código LR1 cuando salgas de combate.") end
        render()
        return
    end
    if event=="PLAYER_ENTERING_WORLD" and not current and LogRotationCode then
        loadCode(LogRotationCode,false)
        return
    end
    if event=="PLAYER_REGEN_ENABLED" then
        if not current then status:SetText("Pega un código LR1 y pulsa Importar para ver la rotación.") end
        cacheBindings()
        render()
        return
    end
    if not current or queued or InCombatLockdown() then return end
    queued=true
    C_Timer.After(.1,function() queued=false cacheBindings() render() end)
end)
SLASH_LOGROTATION1="/logrotation"
SLASH_LOGROTATION2="/logrot"
SlashCmdList.LOGROTATION=function(msg)
    local cmd=(msg or ""):lower():match("^%s*(%S*)")
    if cmd=="test" then
        f:Show()
        startTest(true)
    elseif cmd=="stop" then
        if testing then stopTest("Test detenido.") end
    elseif cmd=="next" then
        if f:IsShown() then advance() end
    elseif cmd=="reset" then
        f:Show()
        moveTo(1)
    else
        f:SetShown(not f:IsShown())
    end
end
