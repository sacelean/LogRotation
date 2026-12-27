-- Integración sin cliente: texlua tests/report_ui.lua desde la raíz.
-- Se ejecutan los módulos reales en orden de carga. El mock no simula el render de WoW.
local widgets,inputs,root
local methods={}
local function noop() end
local meta={__index=function(_,key)
    return methods[key] or (key:match("^[A-Z]") and noop)
end}
function CreateFrame(kind,name,parent)
    local self=setmetatable({kind=kind,parent=parent,shown=true,scripts={},text=""},meta)
    widgets[#widgets+1]=self
    if name=="LogRotationPreview" then root=self end
    if kind=="EditBox" then inputs[#inputs+1]=self end
    return self
end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:SetText(text) self.text=tostring(text) end
function methods:GetText() return self.text end
function methods:SetEnabled(enabled) self.disabled=not enabled end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetShown(shown)
    if shown==self.shown then return end
    self.shown=shown
    local fn=self.scripts[shown and "OnShow" or "OnHide"]
    if fn then fn(self) end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end

local seconds,hidden,combat=0,{},false
function GetTime() return seconds end
function GetServerTime() return 1700000000+math.floor(seconds) end
time,date=GetServerTime,os.date
function InCombatLockdown() return combat end
function issecretvalue(value) return value==hidden end
C_ActionBar={FindSpellActionButtons=function() return {} end}
C_SpecializationInfo={
    GetSpecialization=function() return 1 end,
    GetSpecializationInfo=function() return 256 end,
}
C_Spell={GetSpellInfo=function(id)
    assert(type(id)=="number")
    return {name="Spell"..id,iconID=id}
end}
C_Timer={After=function(_,fn) fn() end}
local function event(key,...) root.scripts.OnEvent(root,key,...) end
local function login()
    local LR={}
    UISpecialFrames,SlashCmdList,widgets,inputs={},{},{},{}
    UIParent=CreateFrame("Frame")
    for line in io.lines("LogRotation/LogRotation.toc") do
        local file=line:match("^(%S+%.lua)%s*$")
        if file then assert(loadfile("LogRotation/"..file))("LogRotation",LR) end
    end
    event("PLAYER_LOGIN")
end
local function click(label)
    for _,w in ipairs(widgets) do
        if w.kind=="Button" and w:IsVisible() and not w.disabled and w.text==label then
            return w.scripts.OnClick(w,"LeftButton")
        end
    end
    error("Botón no visible: "..label)
end
local function visible(text)
    for _,w in ipairs(widgets) do
        if w:IsVisible() and w.text:find(text,1,true) then return true end
    end
end
local function cast(t,id,guid)
    seconds=t
    event("UNIT_SPELLCAST_SENT","player","",guid,id)
    event("UNIT_SPELLCAST_SUCCEEDED","player",guid,id)
end

login()
SlashCmdList.LOGROTATION("")
inputs[1]:SetText("Prueba")
inputs[2]:SetText("LR1:256:0123456789abcdef:1:1:4:0,101,0,B,R;500,202,0,S,U;1000,303,0,B,R;2000,404,0,B,R")
click("Importar")
local profile=LogRotationDB.list[1]
assert(profile.name=="Prueba")
inputs[2]:SetText("LR1:incompleto")
click("Importar")
assert(#LogRotationDB.list==1 and LogRotationDB.list[1]==profile)

-- Una utilidad filtrada, un evento ajeno y un GUID repetido no deben sumar errores.
SlashCmdList.LOGROTATION("test")
cast(1,101,"a")
cast(1.5,202,"utilidad")
event("UNIT_SPELLCAST_SUCCEEDED","party1","otro",404)
cast(1.75,505,"fallo")
event("UNIT_SPELLCAST_SUCCEEDED","player","fallo",505)
cast(2,303,"b")
cast(3.5,404,"c")
local attempts=profile.history.hybrid1.attempts
local first=attempts[1]
assert(first.complete and first.hits==3 and first.measured==2)
assert(#first.errors==1 and first.errors[1].step==2)
assert(first.errors[1].actual==505 and first.errors[1].expected==303)
assert(first.errors[1].at==1750 and first.endedAt==GetServerTime())
assert(first.metrics.firstTry==2 and first.metrics.score==60)
assert(not root.scripts.OnUpdate)
click("Errores")
assert(visible("Spell505") and visible("Spell303"))
click("Pasos")
assert(visible("Spell303") and not visible("Spell505"))
seconds=64
click("Repetir intento")
cast(65,101,"d")
cast(66,303,"e")
cast(67,404,"f")
assert(#attempts==2 and attempts[2]==first and attempts[1].metrics.score==100)
assert(attempts[1].metrics.streak==3)
assert(visible("0.25 s más cerca") and visible("100/100"))

-- Recargar los módulos conserva los datos y permite volver al intento anterior.
login()
SlashCmdList.LOGROTATION("stats")
click("Historial")
local format="%d/%m/%y %H:%M:%S"
assert(visible(date(format,attempts[1].endedAt)))
click(date(format,first.endedAt))
assert(visible("60/100"))
click("Errores")
assert(visible("Spell505"))

-- ID oculto con salto y unidad oculta sin confirmar. Ningún paso protegido penaliza.
click("Repetir intento")
cast(70,101,"g")
cast(71,hidden,"oculto")
click("Saltar")
event("UNIT_SPELLCAST_SENT",hidden,"","unidad",404)
event("UNIT_SPELLCAST_SUCCEEDED",hidden,"unidad",404)
SlashCmdList.LOGROTATION("stats")
local partial=attempts[1]
assert(not partial.complete and partial.metrics.unknown==2 and partial.hits==1)
assert(partial.metrics.evaluable==1 and partial.metrics.firstTry==1)
assert(#partial.errors==0 and not root.scripts.OnUpdate)
assert(visible("Sin evaluar") and visible("Nota Sin datos"))

-- La misma rotación con utilidades conserva un historial separado.
click("Rotaciones")
click("Rotación")
SlashCmdList.LOGROTATION("test")
cast(75,101,"h")
cast(75.5,202,"i")
click("Terminar")
assert(profile.history.hybrid2.attempts[1].hits==2)
assert(#attempts==3 and attempts[1]==partial)

-- El primer hechizo puede llegar antes de entrar en combate. Debe contarse una vez.
cast(80,101,"pull")
combat=true
event("PLAYER_REGEN_DISABLED")
event("UNIT_SPELLCAST_SUCCEEDED","player","pull",101)
cast(80.5,202,"utilidad2")
combat=false
event("PLAYER_REGEN_ENABLED")
local auto=profile.history.hybrid2.attempts[1]
assert(auto.clock=="pull" and not auto.complete and auto.hits==2)
assert(auto.measured==2 and #auto.errors==0 and auto.metrics.score==100)
assert(not root.scripts.OnUpdate)

-- Más de diez errores en un paso: revisar ambas páginas y volver al detalle.
click("Repetir intento")
for i=1,11 do cast(81+i,500+i,"error"..i) end
click("Terminar")
click("Errores")
assert(visible("Spell501") and not visible("Spell511"))
click(">")
assert(visible("Spell511") and not visible("Spell501"))
root.scripts.OnMouseWheel(root,1)
assert(visible("Spell501") and not visible("Spell511"))
click("Pasos")
assert(visible("Spell101") and not visible("Spell501"))

-- Cerrar y volver a abrir no duplica el registro ni recrea el panel.
local n=#widgets
SlashCmdList.LOGROTATION("")
assert(not root:IsShown())
SlashCmdList.LOGROTATION("stats")
click("Errores")
assert(#widgets==n and visible("Spell501") and #profile.history.hybrid2.attempts==3)
-- Un primer lanzamiento oculto anterior al pull tampoco puede penalizar un salto.
seconds=95
event("UNIT_SPELLCAST_SUCCEEDED","player",hidden,hidden)
combat=true
event("PLAYER_REGEN_DISABLED")
click("Saltar")
combat=false
event("PLAYER_REGEN_ENABLED")
local protected=profile.history.hybrid2.attempts[1]
assert(protected.clock=="pull" and protected.metrics.unknown==1 and protected.skipped==0)
assert(protected.metrics.evaluable==0 and not protected.metrics.score)
-- Si el lanzamiento visible ya identifica la apertura, un evento oculto no lo sustituye.
cast(98,101,"primero")
event("UNIT_SPELLCAST_SUCCEEDED","player",hidden,hidden)
combat=true
event("PLAYER_REGEN_DISABLED")
combat=false
event("PLAYER_REGEN_ENABLED")
assert(profile.history.hybrid2.attempts[1].hits==1)
-- Los informes antiguos siguen navegables, sin deducir una nota ni cambiar el original.
local old={mode="hybrid",clock="first",first=2,last=2,hits=1,skipped=0,missing=0,
    onTime=0,early=0,late=0,measured=0,abs=0,rows={[2]={result="anchor"}}}
local saved=profile.history.hybrid2
saved.latest=old
login()
SlashCmdList.LOGROTATION("stats")
click("Historial")
click("Sin fecha")
assert(visible("Nota Sin datos") and visible("Referencia"))
click("Errores")
assert(visible("Sin datos de errores"))
click("Repetir intento")
cast(110,202,"antiguo")
click("Terminar")
assert(saved.attempts[1].first==2 and saved.attempts[1].clock=="first")
assert(saved.latest==old and old.metrics==nil)
print("OK: importación, errores, informe, historial, filtros y datos ocultos")
