-- Ejecutar desde la raíz con "lua tests/minimap.lua" o "texlua tests/minimap.lua".
local function noop() end
local function frame()
    return setmetatable({scripts={}}, {__index=function() return noop end})
end
local size,mouseX,mouseY=160,400,160
local map={
    GetFrameStrata=function() return "HIGH" end,
    GetFrameLevel=function() return 5 end,
    GetWidth=function() return size end,
    GetHeight=function() return size end,
    GetCenter=function() return 120,80 end,
    GetEffectiveScale=function() return 2 end,
    HookScript=function(self,event,fn) self[event]=fn end
}
local missingIcon,combat=false,false
function InCombatLockdown() return combat end
function GetCursorPosition() return mouseX,mouseY end
function CreateFrame(kind,name,parent)
    assert(kind=="Button" and parent==map and name=="LogRotationMinimapButton")
    local b=frame()
    b.parent=parent
    function b:GetParent() return self.parent end
    function b:SetParent(p) self.parent=p end
    function b:SetFrameStrata(s) self.strata=s end
    function b:SetAlpha(v) self.alpha=v end
    function b:Show() self.shown=true end
    b.CreateMaskTexture=frame
    function b:CreateTexture(_,layer)
        local texture=frame()
        if layer=="ARTWORK" then
            function texture:SetTexture(path)
                if missingIcon and type(path)=="string" then return false end
                b.icon=path
                return true
            end
        end
        return texture
    end
    function b:SetScript(event,fn) self.scripts[event]=fn end
    function b:SetPoint(_,relative,_,x,y)
        assert(relative==map)
        self.x,self.y=x,y
    end
    return b
end
GameTooltip=frame()
local menu
MenuUtil={CreateContextMenu=function(owner,generate)
    local root=frame()
    menu={}
    function root:CreateButton(label,action) menu[label]=action end
    generate(owner,root)
end}

local LR,db={},{}
assert(loadfile("LogRotation/Minimap.lua"))("LogRotation",LR)
local action,attempt
local function install()
    LR.installMinimap(db,function(a) action=a end,function() return attempt end)
    return LR.minimapButton
end
assert(not install())
MinimapCluster={MinimapContainer={Minimap=map}}
local b=install()
Minimap=map
assert(install()==b and b.shown and b.strata=="HIGH")
local toc=assert(io.open("LogRotation/LogRotation.toc","r"))
local icon=toc:read("*a"):match("## IconTexture: ([^\r\n]+)")
toc:close()
assert(icon==[[Interface\AddOns\LogRotation\Icon.tga]] and b.icon==icon)
local texture=assert(io.open("LogRotation/Icon.tga","rb"))
assert(texture:seek("end")>18)
texture:close()
local function click(key)
    b.scripts.OnMouseDown(b,key)
    b.scripts.OnClick(b,key)
end
click("LeftButton")
assert(action=="toggle")
click("RightButton")
local routes={Entrenar="setup",Rotaciones="library",Historial="history",Ajustes="design",
    ["Iniciar test"]="test",["Cuenta atrás"]="pre"}
for label,route in pairs(routes) do
    action=nil
    menu[label]()
    assert(action==route)
end
attempt={}
click("RightButton")
for label in pairs(routes) do assert(not menu[label]) end
menu["Volver al intento"]()
assert(action=="resume")
attempt={} -- El menú anterior no debe terminar un intento nuevo.
menu["Terminar y ver resumen"]()
assert(action=="resume")
click("RightButton")
menu["Terminar y ver resumen"]()
assert(action=="finish")

action=nil
b.scripts.OnMouseDown()
b.scripts.OnDragStart()
b.scripts.OnUpdate()
b.scripts.OnDragStop()
b.scripts.OnClick(b,"LeftButton")
assert(not action and not b.scripts.OnUpdate)
assert(b.x==84 and b.y==0)
size=200
Minimap.OnSizeChanged()
assert(b.x==104 and b.y==0)
LR.minimapButton=nil
b=install()
assert(b.x==104 and b.y==0)
b.shown=false
b.scripts.OnEvent(b,"PLAYER_ENTERING_WORLD")
assert(b.shown and b.x==104 and b.y==0 and db.minimap)
-- Un gestor externo controla el botón hasta que el jugador pide recuperarlo.
b:SetParent(frame())
b.x,b.shown,b.alpha=25,false,0
map.OnSizeChanged()
b.scripts.OnEvent(b,"PLAYER_ENTERING_WORLD")
assert(b.x==25 and not b.shown)
combat=true
assert(LR.resetMinimap()=='combat' and b.parent~=map and db.minimap)
combat=false
missingIcon=true
assert(LR.resetMinimap()==false and b.icon==134400)
assert(b.parent==map and b.shown and b.alpha==1)
assert(not db.minimap and b.x<0 and b.y<0)
missingIcon=false
assert(LR.resetMinimap() and b.icon==icon and not b.scripts.OnUpdate)
print("OK: menú, intento activo, arrastre, posición guardada y restauración")
