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
label(20,18,330,"GameFontNormalLarge","LogRotation   /   Vista previa")
local info=label(334,20,260,"GameFontHighlightSmall")
local edit=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
edit:SetAutoFocus(false)
edit:SetMaxLetters(65537)
edit:SetSize(477,27)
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
local counter=label(20,294,125,"GameFontNormal")
local targets={B="Jefe",A="Add",F="Aliado",S="Propio",X=""}
local function render()
    if not f:IsShown() or InCombatLockdown() then return end
    counter:SetText(#events>0 and (pos .. " / " .. #events) or "Sin pasos")
    for i,c in ipairs(cards) do
        local e=events[pos+i-1]
        local spell=e and C_Spell.GetSpellInfo(e.spellID)
        c.icon:SetTexture(e and (spell and spell.iconID or 134400) or nil)
        c.key:SetText(e and LR.binding(e.spellID) or "")
        c.name:SetText(e and (spell and spell.name or ("ID "..e.spellID)) or "")
        if e then
            local m=math.abs(e.start)
            c.detail:SetText(string.format("%s%02d:%02d.%03d  %s%s",e.start<0 and "-" or "",
                math.floor(m/60000), math.floor(m/1000)%60,m%1000,e.duration>0 and "~ " or "",targets[e.target]))
        else c.detail:SetText("") end
    end
end
local function rebuild(anchor)
    events={}
    pos=1
    if current then
        for _,e in ipairs(current.events) do
            if extras or e.group=="R" then
                events[#events+1]=e
                if anchor and e.time<anchor then pos=#events+1 end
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
    if save then LogRotationCode=code end
    edit:SetText(code)
    edit:SetCursorPosition(0)
    edit:ClearFocus()
    info:SetText("Spec "..r.spec.."    Pull "..r.fight.."    Actor "..r.source)
    status:SetText(#r.events.." entradas    ·    "..(save and "Rotación guardada" or "Rotación cargada"))
    rebuild()
end
local function import() loadCode(edit:GetText(),true) end
edit:SetScript("OnEnterPressed",import)
button(518,50,100,"Importar",import)
button(145,286,70,"Inicio",function() pos=1 render() end)
button(220,286,95,"Anterior",function() pos=math.max(1,pos-1) render() end)
button(320,286,100,"Siguiente",function() pos=math.max(1,math.min(#events,pos+1)) render() end)
button(440,286,180,"Ver también extras",function(self)
    extras=not extras
    self:SetText(extras and "Solo rotación" or "Ver también extras")
    rebuild(events[pos] and events[pos].time)
end)
label(20,332,605,"GameFontHighlightSmall","~ Inicio estimado    ·    Teclas de tus barras    ·    Avance manual fuera de combate")
f:SetScript("OnMouseWheel",function(_,d)
    pos=math.max(1,math.min(#events,pos+(d>0 and -1 or 1)))
    render()
end)
f:EnableMouseWheel(true)
f:SetScript("OnHide",function() edit:ClearFocus() end)
f:SetScript("OnShow",function()
    if not current and LogRotationCode then
        loadCode(LogRotationCode,false)
    else
        render()
    end
end)
for _,event in ipairs({"UPDATE_BINDINGS","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED",
    "PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_DISABLED","SPELLS_CHANGED"}) do f:RegisterEvent(event) end
local queued=false
f:SetScript("OnEvent",function(self,event)
    if event=="PLAYER_REGEN_DISABLED" then self:Hide() return end
    if not self:IsShown() or queued then return end
    queued=true
    C_Timer.After(.1,function() queued=false render() end)
end)
SLASH_LOGROTATION1="/logrotation"
SLASH_LOGROTATION2="/logrot"
SlashCmdList.LOGROTATION=function()
    if InCombatLockdown() then print("LogRotation: abre la vista previa fuera de combate.") return end
    f:SetShown(not f:IsShown())
end
