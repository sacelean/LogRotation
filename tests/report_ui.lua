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
choose("Sin cuenta atrás","3 s")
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
assert(#sliders==3 and #checks==4)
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

Minimap:Hide()
resetMap("sigue oculto")
assert(not Minimap:IsShown() and LogRotationDB.list[7]==active)
login("Minimap.lua")
resetMap("Minimap.lua")
print=previousPrint
print("OK: recuperación con /logrot minimap, visibilidad e instalación incompleta")

Minimap:Show()
-- /reload con minimapa de Blizzard. Otros ajustes de la interfaz pueden
-- aplicarse una vez que ya se ha distribuido PLAYER_ENTERING_WORLD.
local function reloadMapTest()
    local after=C_Timer.After
    local callbacks={}
    C_Timer.After=function(delay,fn) callbacks[#callbacks+1]=fn end
    local function flush()
        local pending=callbacks
        callbacks={}
        for _,fn in ipairs(pending) do fn() end
    end
    local function enterWorld(addon)
        event("PLAYER_ENTERING_WORLD",false,true)
        local b=addon.minimapButton
        if b and b.scripts.OnEvent then b.scripts.OnEvent(b,"PLAYER_ENTERING_WORLD",false,true) end
    end
    function methods:SetFrameStrata(value) self.strata=value end
    function methods:SetFrameLevel(value) self.level=value end
    function methods:SetAlpha(value) self.alpha=value end
    function methods:SetScale(value) self.scale=value end
    function methods:SetPoint(_,relative,_,x,y)
        if relative==Minimap and Minimap then self.mapX,self.mapY=x,y end
    end
    local level=5
    function Minimap:GetFrameLevel() return level end
    function Minimap:GetFrameStrata() return "MEDIUM" end
    local saved={x=1,y=0}
    LogRotationDB.minimap=saved
    local reload=login()
    enterWorld(reload)
    local b=reload.minimapButton
    local count=#widgets
    level=22
    b:Hide()
    b:SetAlpha(0)
    b:SetScale(.1)
    flush()
    assert(b:IsVisible() and b.alpha==1 and b.scale==1,"Botón oculto tras /reload")
    assert(b.strata=="HIGH" and b.level==30)
    assert(LogRotationDB.minimap==saved and b.mapX==84 and b.mapY==0)
    assert(reload.minimapButton==b and #widgets==count and not b.scripts.OnUpdate)
    -- Si el minimapa se monta tarde, también debe aparecer sin usar /logrot minimap.
    local map=Minimap
    Minimap=nil
    reload=login()
    enterWorld(reload)
    assert(not reload.minimapButton)
    Minimap=map
    flush()
    assert(reload.minimapButton and reload.minimapButton:IsVisible())
    assert(reload.minimapButton.mapX==84 and LogRotationDB.minimap==saved)
    assert(#callbacks==0)
    -- Si la comprobación coincide con combate, esperar al evento de salida.
    reload=login()
    enterWorld(reload)
    b=reload.minimapButton
    b:Hide()
    combat=true
    flush()
    assert(not b:IsShown() and #callbacks==0)
    combat=false
    event("PLAYER_REGEN_ENABLED")
    assert(b:IsVisible() and LogRotationDB.minimap==saved)
    -- La comprobación de arranque no se repite al cambiar de zona.
    event("PLAYER_ENTERING_WORLD",false,false)
    b:Hide()
    flush()
    assert(not b:IsShown())
    C_Timer.After=after
end
reloadMapTest()
print("OK: recuperación automática después de /reload sin perder la posición")

-- Simular los contratos de LibDataBroker y LibDBIcon, incluida la captura
-- del botón por una barra cerrada durante Register.
local function testManager()
    local map=Minimap
    local bag=CreateFrame("Frame")
    bag:Hide()
    local broker,icons={},{}
    local launcher,settings,iconButton
    local registrations=0
    function LibStub(name,silent)
        assert(silent)
        if name=="LibDataBroker-1.1" then return broker end
        if name=="LibDBIcon-1.0" then return icons end
    end
    function broker:NewDataObject(name,obj)
        assert(name=="LogRotation" and not launcher and obj.type=="launcher")
        assert(obj.icon==[[Interface\AddOns\LogRotation\Icon.tga]])
        launcher=obj
        return obj
    end
    function icons:IsRegistered(name) return iconButton~=nil end
    function icons:Register(name,obj,db)
        assert(name=="LogRotation" and obj==launcher)
        registrations=registrations+1
        settings=db
        iconButton=CreateFrame("Button","LibDBIcon10_"..name,bag)
        function iconButton:HookScript(event,fn) self.scripts[event]=fn end
    end
    function icons:GetMinimapButton(name)
        assert(name=="LogRotation")
        return iconButton
    end
    function icons:Show(name)
        assert(name=="LogRotation" and iconButton.parent==map)
        iconButton:Show()
    end
    local saved={x=0,y=10}
    LogRotationDB.minimap=saved
    local addon=login()
    event("PLAYER_ENTERING_WORLD",false,true)
    event("PLAYER_ENTERING_WORLD",false,false)
    assert(addon.minimapButton==iconButton and registrations==1 and settings.minimapPos==90)
    assert(not iconButton:IsVisible() and iconButton:IsShown())
    assert(addon.resetMinimap()=="grouped" and iconButton.parent==bag and LogRotationDB.minimap==saved)
    bag:Show()
    assert(iconButton:IsVisible())
    launcher.OnClick(iconButton,"LeftButton")
    assert(root:IsVisible())
    launcher.OnClick(iconButton,"RightButton")
    assert(menu["Entrenar"] and menu["Ajustes"])
    click("Empezar práctica")
    launcher.OnClick(iconButton,"RightButton")
    assert(menu["Volver al intento"] and not menu["Entrenar"])
    menu["Volver al intento"]()
    assert(visible("Terminar"))
    -- Tras excluir el botón del agrupador, la librería vuelve a manejar el arrastre.
    iconButton.parent=map
    settings.minimapPos=180
    iconButton.scripts.OnDragStop()
    assert(math.abs(LogRotationDB.minimap.x+1)<.0001)
    assert(addon.resetMinimap() and settings.minimapPos==225 and not LogRotationDB.minimap)
    -- Sin LibDBIcon se sigue exponiendo el lanzador y el minimapa usa el botón propio.
    icons,launcher=nil,nil
    addon=login()
    assert(launcher and addon.minimapButton~=iconButton and addon.minimapButton.parent==map)
    assert(registrations==1)
    LibStub=nil
end
testManager()
print("OK: registro único en el agrupador, barra cerrada, menús y posición")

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
