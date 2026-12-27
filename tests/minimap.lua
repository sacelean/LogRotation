-- Ejecutar desde la raíz con "lua tests/minimap.lua" o "texlua tests/minimap.lua".
local function noop() end
local function frame()
    return setmetatable({scripts={}}, {__index=function() return noop end})
end
local size,mouseX,mouseY=160,400,160
Minimap={
    GetFrameLevel=function() return 5 end,
    GetWidth=function() return size end,
    GetHeight=function() return size end,
    GetCenter=function() return 120,80 end,
    GetEffectiveScale=function() return 2 end,
    HookScript=function(self,event,fn) self[event]=fn end
}
function GetCursorPosition() return mouseX,mouseY end
local missingIcon=false
function CreateFrame(kind,name,parent)
    assert(kind=="Button" and parent==Minimap and name=="LogRotationMinimapButton")
    local b=frame()
    function b:GetParent() return parent end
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
        assert(relative==Minimap)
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
local b=install()
assert(install()==b)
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
missingIcon=true
b=install()
assert(b.x==104 and b.y==0 and b.icon==136106)
LR.resetMinimap()
assert(not db.minimap and b.x<0 and b.y<0)
print("OK: menú, intento activo, arrastre, posición guardada y restauración")
