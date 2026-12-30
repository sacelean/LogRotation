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
function methods:SetChecked(checked) self.checked=checked end
function methods:GetChecked() return self.checked end
function methods:SetValue(value)
    if self.value==value then return end
    self.value=value
    local fn=self.scripts.OnValueChanged
    if fn then fn(self,value) end
end
function methods:GetValue() return self.value end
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
local menu
MenuUtil={CreateContextMenu=function(owner,generate)
    assert(owner:IsVisible())
    menu={}
    local description={CreateTitle=noop,CreateDivider=noop}
    function description:CreateButton(label,action) menu[label]=action end
    generate(owner,description)
end}
local function event(key,...) root.scripts.OnEvent(root,key,...) end
local function login(skipFile)
    local LR={}
    UISpecialFrames,SlashCmdList,widgets,inputs={},{},{},{}
    UIParent=CreateFrame("Frame")
    for line in io.lines("LogRotation/LogRotation.toc") do
        local file=line:match("^(%S+%.lua)%s*$")
        if file and file~=skipFile then assert(loadfile("LogRotation/"..file))("LogRotation",LR) end
    end
    event("PLAYER_LOGIN")
    return LR
end
local function click(label)
    for _,w in ipairs(widgets) do
        if w.kind=="Button" and w:IsVisible() and not w.disabled and w.text==label then
            return w.scripts.OnClick(w,"LeftButton")
        end
    end
    error("Botón no visible: "..label)
end
local function choose(label,option)
    menu=nil
    click(label)
    assert(menu and menu[option],"Falta la opción "..option)()
end
local function visible(text)
    for _,w in ipairs(widgets) do
        if w:IsVisible() and w.text:find(text,1,true) then return true end
    end
end
local function controls(kind)
    local list={}
    for _,w in ipairs(widgets) do
        if w.kind==kind and w:IsVisible() then list[#list+1]=w end
    end
    return list
end
local function cast(t,id,guid)
    seconds=t
    event("UNIT_SPELLCAST_SENT","player","",guid,id)
    event("UNIT_SPELLCAST_SUCCEEDED","player",guid,id)
end

login()
SlashCmdList.LOGROTATION("")
click("Importar rotación")
assert(inputs[1]:IsVisible() and inputs[2]:IsVisible())
inputs[1]:SetText("Prueba")
inputs[2]:SetText("LR1:256:0123456789abcdef:1:1:4:0,101,0,B,R;500,202,0,S,U;1000,303,0,B,R;2000,404,0,B,R")
click("Importar")
local profile=LogRotationDB.list[1]
assert(profile.name=="Prueba" and visible("Empezar práctica"))
click("Rotaciones")
click("Importar rotación")
inputs[2]:SetText("LR1:incompleto")
click("Importar")
assert(#LogRotationDB.list==1 and LogRotationDB.list[1]==profile)
click("Entrenar")
choose("Híbrido","Secuencial")
assert(profile.mode=="step")
choose("Secuencial","Cronológico")
assert(profile.mode=="chrono")
choose("Cronológico","Híbrido")
assert(profile.mode=="hybrid")

-- Una utilidad filtrada, un evento ajeno y un GUID repetido no deben sumar errores.
click("Empezar práctica")
assert(not visible("Empezar práctica") and visible("Terminar"))
cast(1,101,"a")
cast(1.5,202,"utilidad")
event("UNIT_SPELLCAST_SUCCEEDED","party1","otro",404)
cast(1.75,505,"fallo")
event("UNIT_SPELLCAST_SUCCEEDED","player","fallo",505)
cast(2,303,"b")
cast(3.5,404,"c")
local attempts=profile.history.hybrid1.attempts
local first=attempts[1]
assert(first.clock=="first" and first.complete and first.hits==3 and first.measured==2)
assert(#first.errors==1 and first.errors[1].step==2)
assert(first.errors[1].actual==505 and first.errors[1].expected==303)
assert(first.errors[1].at==1750 and first.endedAt==GetServerTime())
assert(first.metrics.firstTry==2 and first.metrics.score==60)
assert(not root.scripts.OnUpdate)
assert(visible("Nota 60/100") and not visible("Spell505"))
local summaryCount=#widgets
click("Ver errores")
assert(#widgets>summaryCount and visible("Spell505") and visible("Spell303"))
click("Volver al resumen")
click("Ver tiempos")
assert(visible("Spell303") and not visible("Spell505"))
seconds=64
click("Repetir intento")
cast(65,101,"d")
cast(66,303,"e")
cast(67,404,"f")
assert(#attempts==2 and attempts[2]==first and attempts[1].metrics.score==100)
assert(attempts[1].metrics.streak==3)
assert(visible("0.25 s más cerca") and visible("100/100"))
click("Ver errores")
assert(visible("Sin errores identificados") and not visible("Spell505"))

-- Recargar los módulos conserva los datos y permite volver al intento anterior.
login()
SlashCmdList.LOGROTATION("stats")
click("Historial")
local format="%d/%m/%y %H:%M:%S"
assert(visible(date(format,attempts[1].endedAt)))
click(date(format,first.endedAt))
assert(visible("60/100"))
click("Ver errores")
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
assert(visible("Nota Sin datos"))
click("Ver tiempos")
assert(visible("Sin evaluar"))

-- La misma rotación con utilidades conserva un historial separado.
click("Entrenar")
click("Opciones de práctica")
choose("Rotación principal","Con utilidades")
assert(profile.filter==2)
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
click("Ver errores")
assert(visible("Spell501") and not visible("Spell511"))
click(">")
assert(visible("Spell511") and not visible("Spell501"))
root.scripts.OnMouseWheel(root,1)
assert(visible("Spell501") and not visible("Spell511"))
click("Volver al resumen")
click("Ver tiempos")
assert(visible("Spell101") and not visible("Spell501"))

-- Cerrar y volver a abrir no duplica el registro ni recrea el panel.
local n=#widgets
SlashCmdList.LOGROTATION("")
assert(not root:IsShown())
SlashCmdList.LOGROTATION("stats")
click("Ver errores")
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
assert(visible("Nota Sin datos"))
click("Ver tiempos")
assert(visible("Referencia"))
click("Volver al resumen")
click("Ver errores")
assert(visible("Sin datos de errores"))
click("Repetir intento")
cast(110,202,"antiguo")
click("Terminar")
assert(saved.attempts[1].first==2 and saved.attempts[1].clock=="first")
assert(saved.latest==old and old.metrics==nil)

-- Una cuenta atrás elegida explícitamente debe cambiar la referencia del reloj.
SlashCmdList.LOGROTATION("reset")
click("Opciones de práctica")
choose("Preparación (3 s)","Prepull 3 s")
seconds=120
click("Empezar práctica")
cast(123,101,"pre")
click("Terminar")
local prepull=saved.attempts[1]
assert(prepull.clock=="count" and prepull.measured==1 and prepull.rows[1].delta==0)

-- Reiniciar y salir sin lanzamientos no debe guardar intentos vacíos.
SlashCmdList.LOGROTATION("test")
choose("...","Reiniciar intento")
assert(visible("Saltar") and visible("Terminar"))
choose("...","Salir del entrenamiento")
assert(saved.attempts[1]==prepull and not root.scripts.OnUpdate)

-- Renombrar y cancelar un borrado deben conservar el perfil y su historial.
click("Rotaciones")
choose("...","Renombrar")
local fields=controls("EditBox")
assert(#fields==1 and fields[1]:GetText()=="Prueba")
fields[1]:SetText("Mi rotación")
click("Guardar nombre")
assert(profile.name=="Mi rotación")
choose("...","Borrar")
assert(visible("Confirmar borrado"))
click("Cancelar")
assert(LogRotationDB.list[1]==profile and profile.history.hybrid2==saved)
click("Mi rotación")
assert(visible("Empezar práctica"))

-- Cambiar tamaño, opacidad, número de iconos y orientación desde Ajustes.
click("Ajustes")
local sliders,checks=controls("Slider"),controls("CheckButton")
assert(#sliders==3 and #checks==5)
sliders[1]:SetValue(4)
sliders[2]:SetValue(2)
sliders[3]:SetValue(1)
checks[1]:SetChecked(true)
checks[1].scripts.OnClick(checks[1],"LeftButton")
local display=LogRotationDB.display
assert(display.size==4 and display.opacity==4 and display.count==1 and display.vertical)
login()
SlashCmdList.LOGROTATION("design")
sliders,checks=controls("Slider"),controls("CheckButton")
assert(sliders[1]:GetValue()==4 and sliders[2]:GetValue()==2 and sliders[3]:GetValue()==1)
assert(checks[1]:GetChecked())
-- Un cambio de pantalla por combate no debe perder un código en edición.
click("Rotaciones")
click("Importar rotación")
local draft="LR1:256:0123456789abcdef:2:1:1:0,505,0,B,R"
inputs[1]:SetText("Borrador")
inputs[2]:SetText(draft)
combat=true
event("PLAYER_REGEN_DISABLED")
assert(not inputs[2]:IsVisible() and visible("Terminar"))
combat=false
event("PLAYER_REGEN_ENABLED")
click("Rotaciones")
click("Importar rotación")
assert(inputs[1]:GetText()=="Borrador" and inputs[2]:GetText()==draft)
click("Importar")
local second=LogRotationDB.list[2]
assert(second and second.code==draft and LogRotationDB.selected==2)
click("Historial")
assert(visible("Aún no hay intentos"))
click("Ir a entrenar")
click("Cambiar")
choose("...","Borrar")
click("Confirmar borrado")
assert(#LogRotationDB.list==1 and LogRotationDB.selected==1)
assert(LogRotationDB.list[1]==second and LogRotationCode==draft)

-- Lista paginada, cambio de perfil, historial de la activa y reutilización de vistas.
for i=3,9 do
    click("Rotaciones")
    click("Importar rotación")
    inputs[1]:SetText("Ejemplo "..i)
    inputs[2]:SetText((draft:gsub(":2:1:1:",":"..i..":1:1:")))
    click("Importar")
end
click("Rotaciones")
assert(visible("Ejemplo 3") and not visible("Ejemplo 9"))
click(">")
click("Ejemplo 9")
click("Empezar práctica")
cast(150,505,"último")
local active=LogRotationDB.list[8]
assert(active.history.hybrid1.attempts[1].hits==1)
click("Rotaciones")
click("<")
choose("...","Borrar")
click("Confirmar borrado")
assert(LogRotationDB.selected==7 and LogRotationDB.list[7]==active)
click("Historial")
assert(visible(date(format,active.history.hybrid1.attempts[1].endedAt)))
click("Entrenar")
local widgetsBefore=#widgets
for i=1,25 do
    click("Rotaciones")
    click("Ajustes")
    click("Historial")
    click("Entrenar")
end
assert(#widgets==widgetsBefore and not root.scripts.OnUpdate)
print("OK: rotaciones, práctica, informe, historial, datos ocultos y ajustes")

-- El panel funciona aunque el minimapa no exista todavía al entrar al mundo.
local LR=login()
event("PLAYER_ENTERING_WORLD")
SlashCmdList.LOGROTATION("")
assert(root:IsVisible() and not LR.minimapButton)
local output,previousPrint={},print
print=function(msg) output[#output+1]=msg end
local function resetMap(message)
    local n=#output
    SlashCmdList.LOGROTATION("minimap")
    assert(#output==n+1 and output[n+1]:find(message,1,true))
end
resetMap("no disponible")
GameTooltip=CreateFrame("Frame")
Minimap=CreateFrame("Frame")
function Minimap:GetFrameLevel() return 5 end
function Minimap:GetWidth() return 160 end
Minimap.GetHeight=Minimap.GetWidth
methods.CreateMaskTexture=methods.CreateTexture
function methods:GetParent() return self.parent end
resetMap("restablecido")
local button=LR.minimapButton
assert(button:IsVisible() and button.parent==Minimap)
button:Hide()
local count=#widgets
resetMap("restablecido")
event("PLAYER_ENTERING_WORLD")
assert(#widgets==count and LR.minimapButton==button and button:IsVisible())
button.scripts.OnClick(button,"LeftButton")
assert(not root:IsVisible())
button.scripts.OnClick(button,"LeftButton")
assert(root:IsVisible())

login("Minimap.lua")
resetMap("Minimap.lua")
print=previousPrint
print("OK: recuperación con /logrot minimap e instalación incompleta")

-- El botón original se crea una sola vez. Un agrupador puede recogerlo entre
-- PLAYER_LOGIN y PLAYER_ENTERING_WORLD, antes de que termine el /reload.
local function reloadMapTest()
    local saved={x=1,y=0}
    LogRotationDB.minimap=saved
    LibStub=function() error("El botón nativo no necesita librerías") end
    local addon=login()
    local b=addon.minimapButton
    assert(b and b:IsVisible() and b:GetParent()==Minimap)
    function b:SetPoint(_,relative,_,x,y) self.anchor,self.x,self.y=relative,x,y end
    local function enter()
        event("PLAYER_ENTERING_WORLD",false,true)
        b.scripts.OnEvent(b,"PLAYER_ENTERING_WORLD",false,true)
        assert(addon.minimapButton==b and LogRotationDB.minimap==saved)
    end
    enter()
    assert(b.anchor==Minimap and b.x==84 and b.y==0 and not b.scripts.OnUpdate)
    local bar=CreateFrame("Frame")
    bar:Hide()
    b.parent=bar
    b:SetPoint("CENTER",bar,"CENTER",12,0)
    enter()
    assert(not b:IsVisible() and b.anchor==bar and b.x==12)
    assert(addon.resetMinimap()=="grouped" and LogRotationDB.minimap==saved)
    bar:Show()
    assert(b:IsVisible() and b.anchor==bar)
    b.scripts.OnClick(b,"LeftButton")
    assert(root:IsVisible())
    b.scripts.OnClick(b,"RightButton")
    assert(menu["Entrenar"] and menu["Ajustes"])
    LibStub=nil
end
reloadMapTest()
print("OK: botón nativo tras /reload y anclaje de la barra del agrupador")

-- Un mismo hechizo cambia de objetivo. La tarjeta debe seguir el paso del LR1.
Minimap,LogRotationCode,LogRotationDB=nil,nil,nil
local addon=login()
local cards={}
local newCard=addon.newCard
function addon.newCard(parent,label,index,compact)
    local card=newCard(parent,label,index,compact)
    cards[index]=card
    return card
end
function methods:SetTextColor(r,g,b) self.rgb={r,g,b} end
methods.SetColorTexture=methods.SetTextColor
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:SetSize(w,h) self.width,self.height=w,h end
local function checkDivider(index,vertical)
    local card=cards[index]
    local line=card.divider
    assert(line:IsVisible() and (line.width>line.height)==vertical)
    for i=1,3 do assert(line.rgb[i]==card.target.rgb[i]) end
end
local function checkTarget(index,text,time)
    local card=cards[index]
    assert(card.slot:IsVisible() and card.target:GetText()==text)
    assert(card.detail:GetText()==time)
    local rgb=card.target.rgb
    if text=="JEFE" or text=="ADD" then
        assert(card.edge:IsVisible())
        for i=1,3 do assert(card.edge.rgb[i]==rgb[i]) end
        if text=="JEFE" then assert(rgb[1]>rgb[2] and rgb[2]>rgb[3])
        else assert(rgb[3]>rgb[2] and rgb[2]>rgb[1]) end
    else
        assert(card.edge:IsVisible()==(index==1))
        if index==1 then assert(card.edge.rgb[1]==.74 and card.edge.rgb[3]==1) end
    end
end
SlashCmdList.LOGROTATION("")
click("Importar rotación")
inputs[2]:SetText("LR1:256:0123456789abcdef:3:1:5:0,101,0,B,R;1000,101,0,A,R;2000,101,0,X,R;3000,101,0,F,R;4000,101,0,S,R")
click("Importar")
checkTarget(1,"JEFE","0:00.00")
checkTarget(2,"ADD","0:01.00")
checkDivider(2,false)
click("Ajustes")
sliders,checks=controls("Slider"),controls("CheckButton")
local existing=#widgets
for _,vertical in ipairs({false,true}) do
    checks[1]:SetChecked(vertical)
    checks[1].scripts.OnClick(checks[1],"LeftButton")
    for size=1,5 do
        sliders[1]:SetValue(size)
        for n=1,5 do
            sliders[3]:SetValue(n)
            checkTarget(1,"JEFE","0:00.00")
            if n>1 then
                checkTarget(2,"ADD","0:01.00")
                checkDivider(2,vertical)
            end
            if n<5 then assert(not cards[n+1].slot:IsVisible()) end
        end
    end
end
assert(#widgets==existing)
click("Entrenar")
click("Empezar práctica")
checkTarget(1,"JEFE","0:00.00")
checkTarget(2,"ADD","0:01.00")
checkDivider(2,true)
assert(not visible("CAMBIA"))
cast(200,101,"jefe")
checkTarget(1,"ADD","0:01.00")
checkTarget(2,"","0:02.00")
assert(visible("CAMBIA AL ADD") and not cards[2].divider:IsVisible())
assert(not cards[5].slot:IsVisible())
cast(201,101,"add")
checkTarget(1,"","0:02.00")
assert(not visible("CAMBIA"))
checkTarget(2,"Aliado","0:03.00")
checkTarget(3,"Propio","0:04.00")
assert(not visible("JEFE") and not visible("ADD"))
print("OK: objetivos por paso, bordes y reutilización en ambas orientaciones")

-- Solo cambios consecutivos del recorrido filtrado. No unir pasos a través de S, F o X.
click("Terminar")
click("Rotaciones")
click("Importar rotación")
inputs[2]:SetText("LR1:256:0123456789abcdef:4:1:10:0,101,0,B,R;1000,101,0,S,U;2000,101,0,A,R;3000,101,0,A,R;4000,101,0,B,R;5000,101,0,B,R;6000,101,0,F,R;7000,101,0,A,R;8000,101,0,X,R;9000,101,0,B,R")
click("Importar")
assert(visible("Empezar práctica"))
-- Con el filtro principal el paso propio queda fuera y JEFE y ADD son contiguos.
click("Opciones de práctica")
choose("Híbrido","Secuencial")
click("Empezar práctica")
checkDivider(2,true)
assert(not cards[3].divider:IsVisible())
checkDivider(4,true)
click("Saltar")
assert(visible("CAMBIA AL ADD"))
click("Saltar")
assert(not visible("CAMBIA"))
checkDivider(2,true)
click("Saltar")
assert(visible("CAMBIA AL JEFE") and not cards[2].divider:IsVisible())
click("Terminar")
click("Entrenar")
click("Inicio")
choose("Rotación principal","Con utilidades")
click("Ajustes")
sliders=controls("Slider")
sliders[3]:SetValue(1)
click("Entrenar")
click("Empezar práctica")
for i=1,10 do
    assert(not cards[2].slot:IsVisible() and not root.scripts.OnUpdate)
    if i==5 then assert(visible("CAMBIA AL JEFE"))
    else assert(not visible("CAMBIA")) end
    click("Saltar")
end
click("Entrenar")
for i=1,4 do click("Siguiente") end
click("Empezar práctica")
checkTarget(1,"JEFE","0:04.00")
assert(not visible("CAMBIA"))
print("OK: cambios directos, filtros, avisos con un icono e inicio intermedio")

-- En cronológico el paso puede seguir en pantalla después del acierto.
click("Saltar")
click("Terminar")
click("Entrenar")
click("Inicio")
choose("Con utilidades","Rotación principal")
choose("Secuencial","Cronológico")
seconds=300
click("Empezar práctica")
cast(300,101,"crono-jefe")
seconds=302
root.scripts.OnUpdate(root,.1)
assert(visible("CAMBIA AL ADD"))
cast(302,101,"crono-add")
assert(not visible("CAMBIA"))
print("OK: el aviso cronológico se retira al registrar el paso")

-- Cuenta atrás privada. Usar pasos marcados como JEFE para comprobar que
-- el aviso depende del objetivo del jugador y no del tipo importado.
do
    local guid,encounter
    local dummy="Creature-0-123-456-789-243207-ABCDEF"
    local boss="Creature-0-123-456-789-999999-ABCDEF"
    function UnitGUID(unit) assert(unit=="target") return guid end
    C_InstanceEncounter={IsEncounterInProgress=function() return encounter end}
    C_PartyInfo={DoCountdown=function() error("No enviar una cuenta atrás de grupo") end}
    local registered={}
    function methods:RegisterEvent(key) registered[key]=true end
    function methods:UnregisterEvent(key) registered[key]=nil end
    LogRotationDB,LogRotationCode=nil,nil
    login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    inputs[2]:SetText("LR1:256:0123456789abcdef:5:1:2:0,101,0,B,R;1000,102,0,A,R")
    click("Importar")
    click("Opciones de práctica")
    -- Preparación predeterminada. Ningún evento previo al cero debe evaluar
    -- un paso, arrancar otra práctica ni generar historial al cancelar.
    guid=dummy
    seconds=320
    click("Empezar práctica")
    local banner
    for _,w in ipairs(widgets) do if w.number then banner=w end end
    local function expect(n)
        assert(banner and banner:IsVisible()==(n~=nil))
        assert((registered.PLAYER_TARGET_CHANGED or false)==(n~=nil))
        assert((registered.ENCOUNTER_START or false)==(n~=nil))
        if n then assert(banner.number:GetText()==tostring(n)) end
    end
    expect(3)
    cast(320.1,101,"antes")
    cast(320.2,102,"otro")
    cast(320.3,hidden,"oculto")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    SlashCmdList.LOGROTATION("next")
    seconds=321
    root.scripts.OnUpdate(root,1)
    expect(2)
    assert(visible("Paso 1 / 2") and not visible("Error"))
    seconds=322
    root.scripts.OnUpdate(root,1)
    expect(1)
    combat=false
    event("PLAYER_REGEN_ENABLED")
    click("Terminar")
    expect(nil)
    local profile=LogRotationDB.list[1]
    assert(not profile.history.hybrid1 or not profile.history.hybrid1.attempts)
    assert(not root.scripts.OnUpdate)

    seconds=330
    click("Empezar práctica")
    expect(3)
    cast(332.999,101,"antes-del-cero")
    assert(visible("Paso 1 / 2"))
    -- El evento puede llegar antes del primer refresco de pantalla en el cero.
    cast(333,101,"justo-en-cero")
    expect(nil)
    cast(334,102,"segunda")
    local attempt=profile.history.hybrid1.attempts[1]
    assert(attempt.clock=="first" and attempt.rows[1].result=="anchor")
    assert(attempt.measured==1 and attempt.metrics.score==100)
    click("Entrenar")
    for _,key in ipairs({"PLAYER_TARGET_CHANGED","ENCOUNTER_START"}) do
        click("Empezar práctica")
        expect(3)
        event(key)
        expect(nil)
        assert(not root.scripts.OnUpdate and visible("Empezar práctica"))
        assert(profile.history.hybrid1.attempts[1]==attempt)
    end
    for _,target in ipairs({boss,hidden}) do
        guid=target
        click("Empezar práctica")
        expect(nil)
        cast(seconds,101,"inmediato")
        assert(visible("Paso 2 / 2"))
        click("Terminar")
        click("Entrenar")
        click("Inicio")
    end
    guid=dummy
    choose("Híbrido","Cronológico")
    seconds=340
    click("Empezar práctica")
    expect(3)
    cast(342.99,101,"temprano")
    cast(343,101,"primera-crono")
    expect(nil)
    cast(344,102,"segunda-crono")
    local chrono=profile.history.chrono1.attempts[1]
    assert(chrono.clock=="timeline" and chrono.measured==2 and chrono.abs==0)
    click("Entrenar")
    choose("Cronológico","Secuencial")
    click("Empezar práctica")
    expect(3)
    seconds=347
    root.scripts.OnUpdate(root,3)
    expect(nil)
    assert(not root.scripts.OnUpdate)
    click("Saltar")
    assert(visible("Paso 2 / 2"))
    click("Terminar")
    click("Entrenar")
    click("Inicio")
    choose("Secuencial","Híbrido")
    choose("Preparación (3 s)","Sin cuenta atrás")
    click("Empezar práctica")
    expect(nil)
    click("Terminar")
    choose("Sin cuenta atrás","Preparación (3 s)")
    click("Empezar práctica")
    expect(3)
    root:Hide()
    expect(nil)
    assert(not root.scripts.OnUpdate)
    SlashCmdList.LOGROTATION("")
    choose("Preparación (3 s)","Prepull 3 s")
    seconds=400
    click("Empezar práctica")
    expect(3)
    for i=1,3 do
        seconds=400+i
        root.scripts.OnUpdate(root,1)
        expect(i<3 and 3-i or nil)
    end
    cast(403,101,"cero")
    click("Terminar")
    local history=LogRotationDB.list[1].history.hybrid1
    assert(history.attempts[1].rows[1].delta==0 and history.attempts[1].clock=="count")
    click("Entrenar")
    choose("Híbrido","Secuencial")
    choose("Prepull 3 s","Prepull 5 s")
    SlashCmdList.LOGROTATION("test")
    expect(5)
    seconds=408
    root.scripts.OnUpdate(root,5)
    expect(nil)
    assert(not root.scripts.OnUpdate)
    click("Terminar")
    click("Empezar práctica")
    expect(5)
    guid=boss
    event("PLAYER_TARGET_CHANGED")
    expect(nil)
    assert(not root.scripts.OnUpdate)
    click("Terminar")
    for _,target in ipairs({boss,"Player-123-243207","",hidden}) do
        guid=target
        click("Empezar práctica")
        expect(nil)
        click("Terminar")
    end
    guid=nil
    SlashCmdList.LOGROTATION("pre")
    expect(nil)
    click("Terminar")
    guid=dummy
    encounter=true
    click("Empezar práctica")
    expect(nil)
    click("Terminar")
    encounter=false
    choose("Prepull 5 s","Prepull 10 s")
    choose("Secuencial","Cronológico")
    click("Empezar práctica")
    expect(10)
    event("ENCOUNTER_START")
    expect(nil)
    click("Terminar")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Terminar"))
    expect(nil)
    combat=false
    event("PLAYER_REGEN_ENABLED")
    SlashCmdList.LOGROTATION("pre")
    expect(10)
    root:Hide()
    expect(nil)
    assert(not root.scripts.OnUpdate)
    -- Con cinco segundos de prepull y tres elegidos se avisa en los tres finales.
    SlashCmdList.LOGROTATION("")
    click("Rotaciones")
    click("Importar rotación")
    inputs[2]:SetText("LR1:256:0123456789abcdef:6:1:2:-5000,101,0,B,R;0,102,0,B,R")
    click("Importar")
    choose("Prepull 10 s","Prepull 3 s")
    seconds=500
    click("Empezar práctica")
    assert(not banner:IsVisible())
    cast(500,101,"antes")
    seconds=502
    root.scripts.OnUpdate(root,2)
    expect(3)
    cast(505,102,"después")
    expect(nil)
    local result=LogRotationDB.list[2].history.hybrid1.attempts[1]
    assert(result.rows[1].delta==0 and result.rows[2].delta==0)
    print("OK: cuenta local de 3/5/10 s, cero, jefe, inicio automático, cancelación y prepull")
end

-- RF-17. La captura vive aparte de la rotación seleccionada y su historial.
do
    local guid
    function UnitGUID(unit) assert(unit=="target") return guid end
    Minimap=CreateFrame("Frame")
    function Minimap:GetFrameLevel() return 5 end
    function Minimap:GetWidth() return 160 end
    Minimap.GetHeight=Minimap.GetWidth
    LogRotationDB,LogRotationCode=nil,nil
    local lr=login()
    SlashCmdList.LOGROTATION("")
    click("Grabar opener")
    assert(visible("Selecciona un muñeco"))
    guid="Creature-0-123-456-789-243207-ABCDEF"
    click("Grabar opener")
    assert(visible("Listo para grabar") and not root.scripts.OnUpdate)
    event("UNIT_SPELLCAST_SUCCEEDED","player","pasivo",404)
    cast(510,hidden,"oculto")
    click("Detener")
    assert(visible("Captura incompleta") and visible("No hay pasos"))
    assert(not pcall(click,"Guardar y practicar"))
    click("Descartar")
    assert(#LogRotationDB.list==0 and not LogRotationCode)
    click("Grabar opener")
    seconds=520
    event("UNIT_SPELLCAST_SENT","player",hidden,"a",101)
    seconds=522
    event("UNIT_SPELLCAST_SUCCEEDED","player","a",101)
    event("UNIT_SPELLCAST_SUCCEEDED","player","a",101)
    combat=true
    event("PLAYER_REGEN_DISABLED")
    cast(523.25,101,"b")
    event("UNIT_SPELLCAST_SENT","player","","sin-confirmar",102)
    assert(visible("Grabando   ·   2 pasos") and not root.scripts.OnUpdate)
    lr.minimapButton.scripts.OnClick(lr.minimapButton,"RightButton")
    assert(menu["Detener grabación"] and not menu["Iniciar test"])
    menu["Detener grabación"]()
    cast(525,102,"tras-detener")
    assert(visible("Revisar opener   ·   2 pasos") and visible("+1.250 s") and visible("Captura incompleta"))
    assert(not pcall(click,"Guardar y practicar"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    inputs[1]:SetText("  Mi |prueba  ")
    root:Hide()
    SlashCmdList.LOGROTATION("")
    click("Revisar opener")
    assert(inputs[1]:GetText()=="  Mi |prueba  ")
    click("Guardar y practicar")
    local saved=LogRotationDB.list[1]
    local code=saved.code
    assert(saved.name=="Mi prueba" and saved.recorded and visible("Opener propio"))
    assert(LogRotationCode==code and LogRotationDB.auto and not next(saved.history))
    local decoded=assert(lr.decode(code))
    assert(#decoded.events==2 and decoded.events[2].time==1250)
    lr=login()
    SlashCmdList.LOGROTATION("")
    click("Rotaciones")
    click("Mi prueba")
    click("Opciones de práctica")
    choose("Preparación (3 s)","Sin cuenta atrás")
    for i=1,2 do
        click("Empezar práctica")
        cast(530+i*5,101,"inicio")
        cast(531.25+i*5,101,"fin")
        assert(visible("100/100"))
        if i==2 then assert(visible("respecto al anterior")) end
        click("Entrenar")
    end
    local history=saved.history.hybrid1.attempts
    assert(#history==2 and saved.code==code)
    click("Rotaciones")
    click("Grabar opener")
    cast(550,101,"abrir")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Detener") and not visible("Terminar") and LogRotationDB.auto)
    for i=2,7 do cast(549+i,100+i,"paso"..i) end
    combat=false
    event("PLAYER_REGEN_ENABLED")
    SlashCmdList.LOGROTATION("stop")
    assert(visible("Revisar opener   ·   7 pasos") and not visible("Captura incompleta"))
    click(">")
    assert(visible("Spell107") and visible("+1.000 s"))
    click("<")
    assert(visible("Spell101"))
    click("Descartar")
    assert(#LogRotationDB.list==1 and LogRotationDB.auto and #history==2 and LogRotationCode==code)
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Terminar"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    LogRotationDB.auto=false
    click("Rotaciones")
    click("Grabar opener")
    cast(560,101,"x")
    cast(561.25,101,"y")
    root:Hide()
    event("UNIT_SPELLCAST_SUCCEEDED","player","tarde",101)
    SlashCmdList.LOGROTATION("")
    click("Rotaciones")
    click("Revisar opener")
    assert(visible("Revisar opener   ·   2 pasos"))
    click("Guardar y practicar")
    assert(#LogRotationDB.list==2 and LogRotationDB.list[2].code==code)
    assert(LogRotationDB.list[1]==saved and #history==2 and not next(LogRotationDB.list[2].history))
    assert(not LogRotationDB.auto and not root.scripts.OnUpdate)
    click("Rotaciones")
    click("Grabar opener")
    cast(570,101,"inicio")
    event("UNIT_SPELLCAST_SENT","player","","pendiente",102)
    event("ENCOUNTER_START")
    assert(visible("Ha empezado un encuentro") and visible("Captura incompleta"))
    click("Descartar")
    click("Grabar opener")
    event("PLAYER_SPECIALIZATION_CHANGED","party2")
    assert(visible("Listo para grabar"))
    cast(580,101,"inicio")
    C_SpecializationInfo.GetSpecializationInfo=function() return 257 end
    event("PLAYER_SPECIALIZATION_CHANGED","player")
    cast(581,102,"otro-spec")
    assert(visible("Ha cambiado tu especialización") and visible("Revisar opener   ·   1 paso"))
    click("Descartar")
    assert(#LogRotationDB.list==2 and #history==2)
    print("OK: alta sin LR1, borrador, interacción con combate, revisión, recarga y comparación")
end

-- RF-14. Dos personajes simulados. Solo el texto seleccionado cambia de sesión.
do
    Minimap,LogRotationCode,LogRotationDB=nil,nil,nil
    C_SpecializationInfo.GetSpecializationInfo=function() return 256 end
    function UnitGUID() return "Creature-0-123-456-789-243207-ABCDEF" end
    function methods:SetFocus() self.focused=true end
    function methods:ClearFocus() self.focused=false end
    function methods:HighlightText() self.highlighted=true end
    local lr=login()
    SlashCmdList.LOGROTATION("")
    click("Grabar opener")
    cast(609,401,"guid-privado")
    cast(609.5,402,"guid-privado2")
    click("Detener")
    inputs[1]:SetText("Nombre privado")
    click("Guardar y practicar")
    SlashCmdList.LOGROTATION("test")
    cast(610,401,"first")
    cast(610.5,402,"last")
    local original=LogRotationDB.list[1]
    assert(original.history.hybrid1.attempts[1].metrics.score==100)
    click("Rotaciones")
    choose("...","Exportar")
    local field=controls("EditBox")[1]
    click("Seleccionar código")
    assert(field.focused and field.highlighted)
    local code=field:GetText()
    assert(code==original.code and not code:find("privado") and visible("Sin identificadores"))
    field:SetText("edición accidental")
    field.scripts.OnTextChanged(field,true)
    assert(field:GetText()==code)
    click("Volver")
    assert(not field.focused and field:GetText()=="" and visible("Mis rotaciones"))
    LogRotationCode,LogRotationDB=nil,nil
    lr=login()
    lr.binding=function(id) return "F"..id end
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    inputs[2]:SetText(code)
    click("Importar")
    local receiver=LogRotationDB.list[1]
    assert(receiver.code==code and not receiver.recorded and not next(receiver.history))
    assert(visible("Opener compartido") and not visible("Pull 1") and visible("F401"))
    SlashCmdList.LOGROTATION("test")
    cast(620,401,"primera")
    cast(620.5,402,"segunda")
    assert(receiver.history.hybrid1.attempts[1].metrics.score==100)
    assert(#original.history.hybrid1.attempts==1)
    click("Rotaciones")
    choose("...","Exportar")
    assert(controls("EditBox")[1]:GetText()==code)
    click("Volver")
    click("Importar rotación")
    inputs[2]:SetText(code)
    click("Importar")
    assert(#LogRotationDB.list==1 and LogRotationDB.list[1]==receiver and #receiver.history.hybrid1.attempts==1)
    print("OK: exportación de opener, copia manual, segundo personaje, atajos e historial propio")
end

-- Exportar una fila distinta de la activa conserva ambas aunque empiece un combate.
do
    LogRotationCode,LogRotationDB=nil,nil
    local lr=login()
    SlashCmdList.LOGROTATION("")
    local function import(name,code)
        click("Importar rotación")
        local fields=controls("EditBox")
        fields[1]:SetText(name)
        fields[2]:SetText(code)
        click("Importar")
    end
    local body="-1000,101,300,B,R;0,102,0,A,U;1000,103,0,S,I"
    local original="LR1:256:ABCDEF0123456789:233:488:3:"..body
    import("Privada",original)
    click("Rotaciones")
    local other="LR1:256:abcde0123456789X:15:16:1:0,111,0,F,R"
    import("Otra",other)
    click("Rotaciones")
    choose("...","Exportar")
    local field=controls("EditBox")[1]
    local code=field:GetText()
    assert(code=="LR1:256:LogRotationShare:1:1:3:"..body and visible("Sin identificadores"))
    assert(visible("3 pasos") and LogRotationDB.selected==2 and LogRotationCode==other)
    assert(LogRotationDB.list[1].code==original and not next(LogRotationDB.list[1].history))
    click("Seleccionar código")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Terminar") and not field.focused and field:GetText()=="")
    combat=false
    event("PLAYER_REGEN_ENABLED")
    click("Rotaciones")
    import("",code)
    assert(visible("Rotación compartida") and not visible("Pull 1") and not visible("Actor 1"))
    local dest=LogRotationDB.list[3]
    assert(not next(dest.history) and dest.code==code)
    click("Rotaciones")
    LogRotationDB.list[1].code="dañado"
    choose("...","Exportar")
    assert(visible("Cabecera LR1 no válida") and not field:IsVisible() and field:GetText()=="")
    assert(LogRotationCode==code and LogRotationDB.list[3]==dest)
    print("OK: exportar otra fila, filtros, privacidad, cierre por combate y error sin pérdida")
end

-- RF-13. El selector usa segundos de éxito del LR1 y deja los pasos intactos.
do
    local guid,registered=nil,{}
    function methods:RegisterEvent(key) registered[key]=true end
    function methods:UnregisterEvent(key) registered[key]=nil end
    local dummy="Creature-0-123-456-789-243207-ABCDEF"
    function UnitGUID() return guid end
    C_InstanceEncounter={IsEncounterInProgress=function() return false end}
    LogRotationCode,LogRotationDB=nil,nil
    login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    local code="LR1:256:ABCDEF0123456789:1:1:7:-1500,110,0,B,R;0,111,0,B,R;30000,112,0,A,R;31000,112,0,A,R;32000,113,0,B,U;60000,114,0,B,R;90000,115,0,B,R"
    inputs[2]:SetText(code)
    click("Importar")
    local profile=LogRotationDB.list[1]
    click("Opciones de práctica")
    click("Tramo de práctica")
    choose("Rotación completa","Personalizado")
    local fields=controls("EditBox")
    local function apply(lo,hi,loop)
        fields[1]:SetText(lo)
        fields[2]:SetText(hi)
        controls("CheckButton")[1]:SetChecked(loop)
        click("Aplicar tramo")
    end
    apply("a","11",false)
    assert(visible("tres decimales"))
    apply("30","30",false)
    assert(visible("anterior al final"))
    apply("1","2",false)
    assert(visible("No hay pasos en ese tramo"))
    apply("30,000","32",true)
    assert(visible("30–32 s") and visible("Spell112") and not visible("Spell114") and not visible("CAMBIA"))
    click("Empezar práctica")
    assert(visible("Selecciona un muñeco reconocido") and not visible("Terminar"))
    guid=dummy
    seconds=700
    click("Empezar práctica")
    assert(visible("Vuelta 1") and visible("Prepárate"))
    cast(702,112,"durante")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    cast(703,112,"a")
    cast(704,112,"b")
    local attempts=profile.history.hybrid1.attempts
    assert(#attempts==1 and attempts[1].metrics.score==100 and attempts[1].lap==1)
    assert(visible("Vuelta 2") and visible("Prepárate") and registered.PLAYER_TARGET_CHANGED)
    combat=false
    event("PLAYER_REGEN_ENABLED")
    cast(706,112,"durante2")
    seconds=707
    root.scripts.OnUpdate(root,3)
    assert(visible("Paso 1 / 2") and registered.ENCOUNTER_START)
    cast(707,112,"b")
    assert(visible("Paso 1 / 2"))
    cast(707,112,"c")
    cast(708,112,"d")
    assert(#attempts==2 and visible("Vuelta 3"))
    click("Terminar")
    assert(visible("Vuelta 2") and visible("2/2 aciertos") and visible("Sin cambio"))
    assert(not root.scripts.OnUpdate and not registered.PLAYER_TARGET_CHANGED and not registered.ENCOUNTER_START)
    assert(#attempts==2 and attempts[1].rows~=attempts[2].rows)
    click("Ver tiempos")
    assert(visible("Spell112") and not visible("Spell114"))
    click("Entrenar")
    click("Tramo de práctica")
    choose("Personalizado","Primeros 30 s")
    click("Aplicar tramo")
    assert(visible("Prepull + 30 s") and visible("Spell110") and visible("Spell111") and not visible("Spell112"))
    assert(not pcall(click,"Siguiente"))
    root.scripts.OnMouseWheel(root,-1)
    assert(visible("Spell110"))
    choose("Preparación (3 s)","Prepull 3 s")
    seconds=710
    click("Empezar práctica")
    cast(711.5,110,"pre1")
    cast(713,111,"pull1")
    assert(visible("Vuelta 2") and attempts[1].clock=="count" and attempts[1].abs==0)
    cast(714.5,110,"pre2")
    cast(716,111,"pull2")
    assert(visible("Vuelta 3") and attempts[1].lap==2 and attempts[1].abs==0)
    guid=nil
    event("PLAYER_TARGET_CHANGED")
    assert(#attempts==4 and not root.scripts.OnUpdate and not registered.ENCOUNTER_START)
    assert(visible("2/2 aciertos") and visible("Prepull + 30 s"))
    click("Entrenar")
    click("Tramo de práctica")
    choose("Primeros 30 s","Personalizado")
    apply("30","31",true)
    choose("Prepull 3 s","Sin cuenta atrás")
    choose("Híbrido","Secuencial")
    guid=dummy
    click("Empezar práctica")
    assert(not root.scripts.OnUpdate)
    for i=1,12 do
        cast(720+i,112,"uno"..i)
        event("UNIT_SPELLCAST_SUCCEEDED","player","uno"..i,112)
        assert(visible("Vuelta "..(i+1)))
    end
    event("UNIT_SPELLCAST_SUCCEEDED","player","uno1",112)
    assert(visible("Vuelta 13"))
    local step=profile.history.step1.attempts
    assert(#step==10 and step[1].lap==12 and step[10].lap==3)
    event("ENCOUNTER_START")
    assert(not root.scripts.OnUpdate and not registered.PLAYER_TARGET_CHANGED and visible("1/1 aciertos"))
    click("Entrenar")
    choose("Secuencial","Híbrido")
    click("Tramo de práctica")
    apply("30","32",false)
    click("Empezar práctica")
    cast(740,114,"fuera")
    cast(741,112,"inicio")
    click("Terminar")
    assert(visible("1/2 aciertos") and attempts[1].first==3 and attempts[1].limit==4)
    assert(not attempts[1].complete and #attempts[1].errors==0)
    -- El historial reconstruye el tramo incluso después de una recarga.
    login()
    SlashCmdList.LOGROTATION("")
    click("Historial")
    assert(visible("30–32 s") and visible("Prepull + 30 s"))
    click(date("%d/%m/%y %H:%M:%S",attempts[1].endedAt))
    click("Repetir intento")
    assert(visible("Paso 1 / 2") and visible("Spell112") and not visible("Spell114"))
    cast(750,112,"bis1")
    cast(751,112,"bis2")
    assert(visible("2/2 aciertos") and attempts[1].limit==4 and #attempts==6)
    click("Entrenar")
    click("Opciones de práctica")
    choose("Rotación principal","Con utilidades")
    click("Tramo de práctica")
    fields=controls("EditBox")
    apply("32","33",true)
    assert(visible("Spell113"))
    choose("Con utilidades","Rotación principal")
    assert(visible("deja vacío el tramo") and visible("Spell110"))
    click("Tramo de práctica")
    choose("Rotación completa","Primeros 30 s")
    controls("CheckButton")[1]:SetChecked(true)
    click("Aplicar tramo")
    -- El inicio automático ignora el tramo y el bucle de entrenamiento.
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Paso 2 / 6") and not visible("Vuelta") and visible("Spell112"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(visible("Prepull + 30 s") and profile.code==code)
    click("Empezar práctica")
    root:Hide()
    assert(not root.scripts.OnUpdate and not registered.PLAYER_TARGET_CHANGED and #attempts==6)
    -- Repetir desde el informe usa la espera original, aunque cambie la elegida.
    SlashCmdList.LOGROTATION("")
    choose("Preparación (3 s)","Prepull 10 s")
    click("Historial")
    click(date("%d/%m/%y %H:%M:%S",attempts[3].endedAt))
    assert(visible("Prepull + 30 s"))
    seconds=800
    click("Repetir intento")
    assert(visible("3") and not visible("Vuelta"))
    cast(801.5,110,"pre-resumen")
    cast(803,111,"pull-resumen")
    assert(attempts[1].abs==0 and attempts[1].leadSeconds==3 and visible("100/100"))
    click("Historial")
    click(date("%d/%m/%y %H:%M:%S",attempts[6].endedAt))
    click("Repetir intento")
    assert(visible("Prepárate"))
    cast(805,112,"espera")
    assert(visible("Paso 1 / 2"))
    click("Terminar")
    -- Cronológico sin cuenta, también cuando el último paso vence por reloj.
    choose("Prepull 10 s","Sin cuenta atrás")
    choose("Híbrido","Cronológico")
    click("Tramo de práctica")
    apply("30","31",true)
    seconds=820
    click("Empezar práctica")
    cast(820,112,"crono")
    assert(visible("Vuelta 2"))
    seconds=821.1
    root.scripts.OnUpdate(root,1.1)
    assert(visible("Vuelta 3") and profile.history.chrono1.attempts[1].missing==1)
    SlashCmdList.LOGROTATION("stop")
    assert(not registered.ENCOUNTER_START and not root.scripts.OnUpdate and visible("0/1 aciertos"))
    click("Entrenar")
    C_SpecializationInfo.GetSpecializationInfo=function() return 257 end
    click("Opciones de práctica")
    assert(visible("Especialización distinta") and visible("30–31 s"))
    click("Historial")
    SlashCmdList.LOGROTATION("reset")
    assert(visible("Empezar práctica") and visible("30–31 s"))
    click("Opciones de práctica")
    click("Tramo de práctica")
    choose("Personalizado","Rotación completa")
    click("Aplicar tramo")
    assert(visible("Spell110") and visible("6 pasos") and not visible("Bucle"))
    print("OK: selector, avisos, vueltas, cancelación, diez intentos, filtros, historial y combate")
end

-- RF-13. El reloj se detiene incluso durante la preparación y el prepull.
do
    function UnitGUID() return "Creature-0-123-456-789-243207-ABCDEF" end
    C_SpecializationInfo.GetSpecializationInfo=function() return 256 end
    LogRotationCode,LogRotationDB,Minimap=nil,nil,nil
    login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    local code="LR1:256:ABCDEF0123456789:1:1:4:0,101,0,B,R;500,202,0,S,U;1000,102,0,A,R;2000,103,0,A,R"
    inputs[2]:SetText(code)
    click("Importar")
    local profile=LogRotationDB.list[1]
    seconds=900
    click("Empezar práctica")
    seconds=901
    click("Pausar")
    assert(visible("En pausa") and not root.scripts.OnUpdate)
    cast(906,101,"pausa")
    SlashCmdList.LOGROTATION("next")
    assert(visible("Paso 1 / 3") and not pcall(click,"Saltar"))
    click("Reanudar")
    assert(visible("Prepárate") and root.scripts.OnUpdate)
    cast(907,101,"espera")
    assert(visible("Paso 1 / 3"))
    cast(908,101,"primero")
    seconds=908.25
    click("Pausar")
    event("PLAYER_REGEN_ENABLED")
    cast(910,102,"acierto-en-pausa")
    event("UNIT_SPELLCAST_SUCCEEDED","player",hidden,hidden)
    assert(visible("Paso 2 / 3") and not root.scripts.OnUpdate)
    seconds=918.25
    click("Reanudar")
    cast(919,102,"segundo")
    cast(920,103,"tercero")
    local attempts=profile.history.hybrid1.attempts
    assert(attempts[1].abs==0 and attempts[1].warmup and attempts[1].metrics.score==100)
    click("Entrenar")
    click("Opciones de práctica")
    choose("Preparación (3 s)","Prepull 3 s")
    click("Empezar práctica")
    seconds=921
    click("Pausar")
    seconds=926
    click("Reanudar")
    cast(928,101,"pre")
    assert(visible("Paso 2 / 3"))
    click("Pausar")
    click("Terminar")
    assert(attempts[1].abs==0 and not attempts[1].complete and not root.scripts.OnUpdate)
    click("Entrenar")
    choose("Prepull 3 s","Sin cuenta atrás")
    choose("Híbrido","Secuencial")
    click("Inicio")
    click("Empezar práctica")
    click("Pausar")
    click("Reanudar")
    assert(not root.scripts.OnUpdate)
    click("Saltar")
    assert(visible("Paso 2 / 3"))
    click("Terminar")
    print("OK: pausa en preparación, prepull, combate y secuencial sin actualizaciones")
end

do
    LogRotationCode,LogRotationDB=nil,nil
    login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    local code="LR1:256:ABCDEF0123456789:1:1:4:0,101,0,B,R;500,202,0,S,U;1000,102,0,A,R;2000,103,0,A,R"
    inputs[2]:SetText(code)
    click("Importar")
    local profile=LogRotationDB.list[1]
    click("Opciones de práctica")
    click("Ritmo y errores")
    assert(not controls("CheckButton")[1]:GetChecked())
    choose("100 %","90 %")
    choose("90 %","125 %")
    choose("125 %","75 %")
    click("Cancelar")
    click("Ritmo y errores")
    choose("100 %","50 %")
    controls("CheckButton")[1]:SetChecked(true)
    click("Aplicar ritmo")
    assert(visible("50 %") and visible("Reinicio activo") and visible("0:04.00"))
    seconds=1000
    click("Empezar práctica")
    cast(1003,101,"a")
    cast(1003.1,202,"utilidad")
    event("UNIT_SPELLCAST_SUCCEEDED","player","efecto",999)
    assert(visible("Paso 2 / 3") and visible("Inicio 0:02.00"))
    cast(1004,103,"incorrecta")
    local history=profile.history.hybrid1.attempts
    local partial=history[1]
    assert(#history==1 and partial.speed==50 and not partial.complete and partial.warmup)
    assert(#partial.errors==1 and partial.errors[1].actual==103 and partial.rows[2].result=="wrong")
    assert(visible("Paso 1 / 3") and visible("Prepárate"))
    cast(1006,101,"temprano")
    seconds=1007
    root.scripts.OnUpdate(root,1)
    assert(visible("Reinicio") and visible("Se esperaba Spell102"))
    event("UNIT_SPELLCAST_SUCCEEDED","player","incorrecta",103)
    assert(#history==1)
    cast(1007,101,"b")
    cast(1009,102,"c")
    cast(1011.4,103,"d")
    assert(#history==2 and history[1].complete and history[1].late==1 and history[1].abs==400)
    assert(visible("50 %") and visible("Intento completo"))
    click("Ver tiempos")
    assert(visible("0:04.00") and visible("0:04.40") and visible("Objetivo"))
    click("Repetir intento")
    assert(visible("Prepárate") and visible("50 %"))
    click("Terminar")
    click("Ritmo y errores")
    choose("50 %","125 %")
    click("Aplicar ritmo")
    choose("Preparación (3 s)","Sin cuenta atrás")
    click("Empezar práctica")
    cast(1012,101,"rapido1")
    cast(1012.8,102,"rapido2")
    cast(1013.6,103,"rapido3")
    assert(history[1].abs==0 and history[1].speed==125 and visible("Sin intento anterior"))
    click("Entrenar")
    -- El combate automático conserva el reloj, incluso si hay reinicio configurado.
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(not visible("Pausar") and not visible("125 %") and visible("0:01.00"))
    cast(1014,103,"otro")
    assert(visible("Error") and not visible("Reinicio"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(history[1].speed==100 and history[1].clock=="pull" and #history[1].errors==1)
    click("Entrenar")
    choose("Híbrido","Cronológico")
    seconds=1020
    click("Empezar práctica")
    seconds=1020.81
    root.scripts.OnUpdate(root,1)
    assert(visible("Paso 2 / 3"))
    event("UNIT_SPELLCAST_SUCCEEDED","player",hidden,hidden)
    click("Saltar")
    assert(visible("Paso 3 / 3"))
    click("Saltar")
    local last=profile.history.chrono1.attempts[1]
    assert(last.complete and last.missing==1 and last.skipped==1 and last.metrics.unknown==1)
    click("Entrenar")
    choose("Cronológico","Híbrido")
    click("Tramo de práctica")
    choose("Rotación completa","Primeros 30 s")
    controls("CheckButton")[1]:SetChecked(true)
    click("Aplicar tramo")
    choose("Sin cuenta atrás","Prepull 3 s")
    seconds=1030
    click("Empezar práctica")
    cast(1033,102,"reinicio")
    assert(history[1].lap==1 and not history[1].complete and history[1].leadSeconds==3)
    assert(visible("Vuelta 1") and visible("125 %"))
    cast(1036,101,"uno")
    cast(1036.8,102,"dos")
    cast(1037.6,103,"tres")
    assert(history[1].abs==0 and history[1].lap==1 and visible("Vuelta 2"))
    click("Terminar")
    assert(not root.scripts.OnUpdate and profile.code==code)
    login()
    SlashCmdList.LOGROTATION("")
    assert(not visible("125 %") and not visible("Reinicio activo"))
    click("Historial")
    assert(visible("50 %") and visible("125 %") and visible("100 %"))
    click(date("%d/%m/%y %H:%M:%S",history[1].endedAt))
    click("Repetir intento")
    assert(visible("125 %") and not visible("Vuelta"))
    click("Terminar")
    print("OK: ritmo, parciales por error, duplicados, exclusiones, bucle, inicio automático y recarga")
end

-- RF-06. Cuenta nativa de banda, independiente de la cuenta local del muñeco.
do
    local registered={}
    function methods:RegisterEvent(key) registered[key]=true end
    function methods:UnregisterEvent(key) registered[key]=nil end
    local raid,encounter,spec=true,false,256
    function IsInRaid() return raid end
    C_InstanceEncounter.IsEncounterInProgress=function() return encounter end
    C_SpecializationInfo.GetSpecializationInfo=function() return spec end
    Enum={StartTimerType={PlayerCountdown=2,ChallengeModeCountdown=1}}
    local function countdown(left)
        event("START_PLAYER_COUNTDOWN",hidden,left,10,true,hidden)
    end
    local function enter()
        combat=true
        event("PLAYER_REGEN_DISABLED")
    end
    local function leave()
        combat=false
        event("PLAYER_REGEN_ENABLED")
    end
    local function cancel()
        event("CANCEL_PLAYER_COUNTDOWN",hidden,true,hidden)
    end
    LogRotationCode,LogRotationDB=nil,nil
    login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    local code="LR1:256:ABCDEF0123456789:1:1:4:-5000,100,0,B,R;-1500,101,1000,B,R;0,102,0,A,R;1000,103,0,A,R"
    inputs[2]:SetText(code)
    click("Importar")
    local profile=LogRotationDB.list[1]
    countdown(10)
    assert(not registered.START_PLAYER_COUNTDOWN and visible("Empezar práctica"))
    click("Ajustes")
    local settings=controls("CheckButton")
    local function toggle(i,value)
        assert(not settings[i].disabled)
        settings[i]:SetChecked(value)
        settings[i].scripts.OnClick(settings[i],"LeftButton")
    end
    assert(not settings[5]:GetChecked() and visible("Seguir la cuenta atrás de banda"))
    toggle(2,false)
    assert(settings[5].disabled)
    toggle(2,true)
    toggle(5,true)
    assert(registered.START_PLAYER_COUNTDOWN and LogRotationDB.raidCountdown)
    toggle(5,false)
    assert(not registered.START_PLAYER_COUNTDOWN and not registered.CANCEL_PLAYER_COUNTDOWN)
    toggle(5,true)
    click("Restaurar diseño")
    assert(settings[5]:GetChecked())
    login()
    assert(registered.START_PLAYER_COUNTDOWN and registered.CANCEL_PLAYER_COUNTDOWN and registered.STOP_TIMER_OF_TYPE)
    seconds=1300
    countdown(hidden)
    countdown(0)
    countdown(-1)
    countdown("10")
    raid=false
    countdown(3)
    raid=hidden
    countdown(3)
    raid=true
    spec=257
    countdown(3)
    spec=256
    encounter=true
    countdown(3)
    encounter=false
    assert(not root:IsShown() and not root.scripts.OnUpdate)
    countdown(2)
    assert(visible("Banda") and visible("Paso 2 / 4") and visible("-0:02.00"))
    assert(not visible("Pausar") and not visible("Spell100") and registered.ENCOUNTER_START)
    event("STOP_TIMER_OF_TYPE",hidden)
    event("STOP_TIMER_OF_TYPE",Enum.StartTimerType.ChallengeModeCountdown)
    assert(visible("Banda"))
    cancel()
    assert(not root.scripts.OnUpdate and not next(profile.history) and not registered.ENCOUNTER_START)
    assert(visible("Cuenta de banda cancelada"))
    -- Una cancelación pendiente no puede afectar a la cuenta que la sustituye.
    local after,callback=C_Timer.After
    countdown(10)
    C_Timer.After=function(t,fn) assert(t==0) callback=fn end
    cancel()
    C_Timer.After=after
    countdown(3)
    callback()
    assert(visible("Paso 2 / 4") and not next(profile.history))
    cast(1301.5,101,"pre")
    countdown(1.5)
    assert(visible("Paso 3 / 4") and not next(profile.history))
    seconds=1302.9
    event("ENCOUNTER_START")
    cancel()
    cast(1303,102,"pull")
    enter()
    cast(1303,102,"pull")
    countdown(5)
    cancel()
    assert(visible("Paso 4 / 4") and not registered.ENCOUNTER_START)
    cast(1304,103,"final")
    local history=profile.history.hybrid1.attempts
    local d=history[1]
    assert(#history==1 and d.clock=="raid" and d.leadSeconds==3 and d.first==2)
    assert(d.complete and d.hits==3 and d.metrics.score==100 and d.abs==0 and #d.errors==0)
    leave()
    assert(not root.scripts.OnUpdate and visible("Banda"))
    click("Entrenar")
    -- Se conserva el parcial con actividad. Una espera vacía no ocupa plaza.
    countdown(2)
    cast(1304.5,101,"parcial")
    countdown(5)
    assert(#history==2 and history[1].hits==1 and not history[1].complete and visible("Paso 1 / 4"))
    event("STOP_TIMER_OF_TYPE",Enum.StartTimerType.PlayerCountdown)
    assert(not root.scripts.OnUpdate and #history==2)
    choose("Híbrido","Cronológico")
    countdown(5)
    seconds=1308.5
    root.scripts.OnUpdate(root,4)
    assert(visible("Paso 2 / 4"))
    cancel()
    assert(not profile.history.chrono1 and not root.scripts.OnUpdate)
    countdown(2)
    seconds=1312
    root.scripts.OnUpdate(root,3.5)
    assert(not profile.history.chrono1 and not root.scripts.OnUpdate)
    -- En secuencial el refresco temporal desaparece al comenzar el combate.
    choose("Cronológico","Secuencial")
    countdown(1)
    assert(visible("Cuenta de banda"))
    seconds=1313
    enter()
    root.scripts.OnUpdate(root,1)
    assert(not root.scripts.OnUpdate and visible("Paso 3 / 4"))
    leave()
    -- El último acierto puede llegar antes que el evento de combate.
    countdown(1)
    cast(1314,102,"primero")
    cast(1315,103,"ultimo")
    enter()
    leave()
    assert(profile.history.step1.attempts[1].complete and visible("Intento completo"))
    click("Entrenar")
    choose("Secuencial","Híbrido")
    -- Preservar el intento manual incluso si está pausado.
    click("Empezar práctica")
    click("Pausar")
    countdown(3)
    cancel()
    assert(visible("En pausa") and not visible("Banda") and not root.scripts.OnUpdate)
    click("Terminar")
    countdown(3)
    SlashCmdList.LOGROTATION("auto")
    assert(not root.scripts.OnUpdate and not registered.START_PLAYER_COUNTDOWN)
    SlashCmdList.LOGROTATION("auto")
    assert(registered.START_PLAYER_COUNTDOWN)
    countdown(2)
    spec=257
    event("PLAYER_SPECIALIZATION_CHANGED")
    assert(not root.scripts.OnUpdate and not registered.ENCOUNTER_START)
    spec=256
    -- Una cuenta ilegible posterior retira la referencia obsoleta.
    countdown(3)
    countdown(hidden)
    assert(not root.scripts.OnUpdate and #history==2)
    -- Una cancelación pendiente tampoco interrumpe el encuentro del mismo fotograma.
    seconds=1320
    countdown(1)
    C_Timer.After=function(t,fn) callback=fn end
    cancel()
    C_Timer.After=after
    encounter=true
    event("ENCOUNTER_START")
    callback()
    seconds=1322.1
    root.scripts.OnUpdate(root,2.1)
    assert(visible("Banda") and visible("Paso 3 / 4"))
    enter()
    encounter=false
    leave()
    assert(#history==2)
    -- Sin segundos legibles sigue disponible el inicio automático habitual.
    countdown(hidden)
    enter()
    assert(visible("Paso 3 / 4") and not visible("Banda"))
    cast(1322.1,102,"normal")
    leave()
    assert(history[1].clock=="pull" and #history==3)
    assert(profile.code==code)
    click("Rotaciones")
    click("Importar rotación")
    inputs[2]:SetText("borrador")
    countdown(3)
    cancel()
    click("Rotaciones")
    click("Importar rotación")
    assert(inputs[2]:GetText()=="borrador")
    click("Rotaciones")
    click("Grabar opener")
    countdown(3)
    assert(visible("Listo para grabar") and not visible("Banda"))
    print("OK: eventos de banda, sustitución, cancelación, combate, parciales y protección del test manual")
end

-- RF-04. Una ráfaga de cambios actualiza la vista previa una vez. En combate se usa la última lectura.
do
    local registered,reads,queued={},0,nil
    function methods:RegisterEvent(key) registered[key]=true end
    local key="CTRL-F7"
    ActionButton1={action=1,bindingAction="ACTIONBUTTON1"}
    function GetBindingKey(command)
        reads=reads+1
        if command=="ACTIONBUTTON1" then return key end
    end
    function GetBindingText(value) return value end
    function GetActionInfo(slot) return "spell",slot==1 and 101 or 404 end
    LogRotationCode,LogRotationDB=nil,nil
    combat=false
    login()
    assert(registered.UPDATE_MACROS and registered.UPDATE_SHAPESHIFT_FORM)
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    inputs[2]:SetText("LR1:256:0123456789abcdef:1:1:3:0,101,0,B,R;500,101,0,B,R;1000,303,0,B,R")
    click("Importar")
    assert(visible("CTRL-F7"))
    C_Timer.After=function(_,fn) assert(not queued) queued=fn end
    local function flush()
        local fn=queued
        queued=nil
        fn()
    end
    local before=reads
    key="SHIFT-F8"
    event("UPDATE_BINDINGS")
    event("ACTIONBAR_SLOT_CHANGED")
    event("UPDATE_MACROS")
    assert(reads==before)
    flush()
    assert(reads==before+1 and visible("SHIFT-F8") and not visible("CTRL-F7"))
    ActionButton1.action=2
    event("ACTIONBAR_PAGE_CHANGED")
    flush()
    assert(not visible("SHIFT-F8"))
    ActionButton1.action=1
    event("UPDATE_SHAPESHIFT_FORM")
    flush()
    assert(visible("SHIFT-F8"))
    SlashCmdList.LOGROTATION("test")
    before=reads
    key="ALT-F9"
    event("UPDATE_BINDINGS")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    flush()
    event("UPDATE_MACROS")
    assert(reads==before and not queued and visible("SHIFT-F8") and not visible("ALT-F9"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(reads==before+1 and visible("ALT-F9") and not visible("SHIFT-F8"))
    print("OK: atajos en vista previa y práctica, cambios agrupados y caché en combate")
end

-- RF-07. Editar las reglas de una rotación, practicar y recuperar sus selecciones.
do
    LogRotationCode,LogRotationDB=nil,nil
    ActionButton1=nil
    C_Timer.After=function(_,fn) fn() end
    combat,seconds=false,1500
    local info=C_Spell.GetSpellInfo
    C_Spell.GetSpellInfo=function(id)
        if id==107 then return {name="Éxtasis",iconID=id} end
        return info(id)
    end
    local lr=login()
    SlashCmdList.LOGROTATION("")
    click("Importar rotación")
    local code="LR1:256:ABCDEF0123456789:1:1:8:0,101,0,B,R;100,102,0,A,U;200,103,0,A,I;300,104,0,A,R;400,105,0,A,R;500,106,0,A,R;600,107,0,A,I;1000,101,0,B,R"
    inputs[2]:SetText(code)
    click("Importar")
    local profile=LogRotationDB.list[1]
    click("Opciones de práctica")
    click("Filtros avanzados")
    local search=controls("EditBox")[1]
    local function find(text)
        search:SetText(text)
        search.scripts.OnTextChanged(search,true)
    end
    local function toggle(i)
        local b=controls("CheckButton")[i]
        b:SetChecked(not b:GetChecked())
        b.scripts.OnClick(b)
    end
    click("Según filtro")
    local exclude=menu.Excluir
    root.scripts.OnMouseWheel(root,-1)
    assert(visible("ID 107") and not visible("ID 101"))
    exclude()
    find("extasis")
    assert(visible("Éxtasis") and visible("Según filtro"))
    find("101")
    assert(visible("Excluir") and visible("3 de 8 pasos"))
    choose("Excluir","Según filtro")
    find("9999")
    assert(visible("No hay habilidades"))
    find("SPELL101")
    choose("Según filtro","Excluir")
    assert(visible("3 de 8 pasos"))
    click("Cancelar")
    assert(not profile.rules and visible("5 pasos"))
    click("Filtros avanzados")
    assert(search:GetText()=="" and visible("ID 101"))
    choose("Rotación principal","Todo")
    for i,category in ipairs({"Defensivo","Interrupción","Poción","Abalorio"}) do
        find(tostring(i+101))
        choose("Sin categoría",category)
        toggle(i)
    end
    find("106")
    choose("Según filtro","Excluir")
    find("107")
    choose("Según filtro","Excluir")
    assert(visible("2 de 8 pasos"))
    find("101")
    choose("Según filtro","Excluir")
    assert(visible("Sin pasos. Incluye"))
    choose("Excluir","Según filtro")
    click("Aplicar filtros")
    assert(profile.rules.categories[102]=="defensive" and profile.code==code and profile.filter==4)
    assert(visible("2 pasos") and visible("Todo *") and not visible("Spell104"))
    click("Ritmo y errores")
    controls("CheckButton")[1]:SetChecked(true)
    click("Aplicar ritmo")
    choose("Preparación (3 s)","Sin cuenta atrás")
    click("Empezar práctica")
    cast(1500,101,"inicio")
    cast(1500.2,103,"objeto")
    cast(1500.4,105,"abalorio")
    cast(1500.6,107,"excluido")
    cast(1501,101,"fin")
    assert(visible("Nota 100/100") and visible("Selección 1") and visible("2/2 aciertos"))
    local h=lr.filterHistory(profile,select(4,lr.filterSteps(lr.decode(code).events,4,profile.rules)))
    assert(h.attempts[1].missing==0 and #h.attempts[1].errors==0 and h.attempts[1].selection==1)
    click("Ver tiempos")
    assert(visible("Spell101") and not visible("Éxtasis"))
    login()
    SlashCmdList.LOGROTATION("")
    assert(visible("2 pasos"))
    click("Opciones de práctica")
    click("Filtros avanzados")
    search=controls("EditBox")[1]
    find("102")
    assert(visible("Defensivo") and controls("CheckButton")[1]:GetChecked())
    choose("Según filtro","Incluir")
    click("Aplicar filtros")
    assert(visible("3 pasos"))
    click("Historial")
    assert(visible("Aún no hay intentos"))
    click("Entrenar")
    click("Filtros avanzados")
    click("Restaurar todos los pasos")
    click("Aplicar filtros")
    assert(visible("8 pasos") and profile.rules.categories[102]=="defensive" and profile.code==code)
    click("Filtros avanzados")
    choose("Selecciones previas","Todo · Selección 1")
    assert(visible("2 de 8 pasos"))
    click("Aplicar filtros")
    click("Historial")
    assert(visible("Selección 1") and visible("100/100"))
    click("Entrenar")
    click("Filtros avanzados")
    click("Restaurar todos los pasos")
    combat=true
    event("PLAYER_REGEN_DISABLED")
    assert(visible("Paso 1 / 2") and not visible("Aplicar filtros"))
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(not visible("Terminar") and profile.code==code and #h.attempts==1)
    print("OK: filtros por ID, búsqueda, categorías, cancelación, exclusiones, informe, recarga y combate")
end
