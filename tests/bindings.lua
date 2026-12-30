-- Simula los campos de los botones en Retail. No requiere instalar los addons.
local LR={}
assert(loadfile("LogRotation/Bindings.lua"))("LogRotation",LR)
local secret,combat={},false
function issecretvalue(value) return value==secret end
function InCombatLockdown() return combat end
local commands,active,actions,names,macros,variants={},{},{},{},{},{}
local reads,lists=0,0
function GetBindingKey(command)
    reads=reads+1
    return commands[command],commands[command.."#2"],commands[command.."#3"]
end
function GetBindingAction(key,overrides)
    assert(overrides)
    return active[key]
end
function GetBindingText(key,short)
    assert(short==1)
    return key=="BUTTON4" and "M4" or key
end
function GetActionInfo(slot)
    local a=actions[slot]
    return a[1],a[2],a[3]
end
C_ActionBar={
    GetActionText=function(slot) return names[slot] end,
    FindSpellActionButtons=function(id) return variants[id] end
}
C_Spell={GetSpellIDForSpellIdentifier=function(name)
    return ({Sanar=101,["Fuego sagrado"]=202,Oculto=secret})[name]
end}
Constants={MacroConsts={MAX_ACCOUNT_MACROS=120}}
function GetNumMacros() lists=lists+1 return 2,1 end
function GetMacroInfo(i) return macros[i][1],1,macros[i][2] end
C_Macro={GetMacroName=function(i) return macros[i][1] end}
macros[1]={"Primera","/cast Sanar"}
macros[2]={"Otra","/cast [help] Sanar; Fuego sagrado"}
macros[121]={"Personaje","#showtooltip\r\n /lanzar [@mouseover,help,nodead][] !Fuego sagrado  "}
local function attr(b,key) return b.attrs[key] end
local providers={
    {"ActionButton1",{action=7,bindingAction="ACTIONBUTTON1"},"ACTIONBUTTON1"},
    {"ElvUI_Bar14Button2",{_state_type="action",_state_action=7,action=8,keyBoundTarget="MULTIACTIONBAR6BUTTON2"},"MULTIACTIONBAR6BUTTON2"},
    {"BT4Button180",{_state_type="action",_state_action=7,config={keyBoundClickButton="Keybind"}},"CLICK BT4Button180:Keybind"},
    {"DominosActionButton80",{GetAttribute=attr,attrs={action=7,commandName="CLICK DominosActionButton80:HOTKEY"}},"CLICK DominosActionButton80:HOTKEY"}
}
for _,p in ipairs(providers) do
    local name,b,command=p[1],p[2],p[3]
    _G[name]=b
    commands[command],active.BUTTON4="BUTTON4",command
    actions[7]={"spell",228260}
    variants[42]={7}
    local before=lists
    local index=LR.bindingIndex()
    local calls=reads
    assert(lists==before and LR.binding(228260,index)=="M4" and LR.binding(1242173,index)=="M4",name)
    assert(LR.binding(42,index)=="M4" and not LR.binding(202,index) and reads==calls)
    actions[7],names[7]={"macro",202,"spell"},"Personaje"
    variants[101]={7}
    assert(LR.binding(202)=="M4" and not LR.binding(101),name)
    commands[command]=nil
    assert(not LR.binding(202))
    _G[name]=nil
end

ActionButton1={action=1,bindingAction="ACTIONBUTTON1"}
commands.ACTIONBUTTON1,active.F1="F1","ACTIONBUTTON1"
actions[1],names[1]={"macro",101,"spell"},"Primera"
variants[101]={1}
assert(LR.binding(101)=="F1")
for _,body in ipairs({"/cast [help] Sanar; Fuego sagrado","/castsequence Sanar","/use Sanar",
    "#showtooltip Sanar\n/cast [mod:alt] Sanar","/cast [button:2] Sanar",
    "/click ActionButton2","/cast Sanar\n/cast Sanar","/run error()\n/cast Sanar","/cast [help Sanar",
    "#showtooltip Sanar","/cast Fuego sagrado","/cast Oculto",secret}) do
    macros[1][2]=body
    assert(not LR.binding(101) and not LR.binding(202))
end
macros[1][2]="/cast Sanar"
macros[121][1]="Primera"
assert(not LR.binding(101))
macros[121][1]="Personaje"
actions[1]={"macro",1}
assert(LR.binding(101)=="F1")
actions[1]={"macro",101,"item"}
assert(not LR.binding(101))

-- Las macros no deben ganar a los hechizos directos ni colarse como variantes.
actions[1],actions[2]={"macro",101,"spell"},{"spell",101}
ActionButton2={action=2}
commands["CLICK ActionButton2:LeftButton"],active.F2="F2","CLICK ActionButton2:LeftButton"
assert(LR.binding(101)=="F2")
macros[1][2]="/cast [help] Sanar; Fuego sagrado"
actions[2]={"spell",202}
assert(not LR.binding(101) and LR.binding(202)=="F2")
actions[1]={"spell",101}
BT4Button1={_state_action=2,config={keyBoundTarget="ACTIONBUTTON1"}}
active.F1="CLICK BT4Button1:Keybind"
ActionButton2=nil
C_AddOns={IsAddOnLoaded=function() return false end}
assert(not LR.binding(202))
C_AddOns.IsAddOnLoaded=function(name) return name=="Bartender4" end
assert(not LR.binding(101) and LR.binding(202)=="F1")
commands["ACTIONBUTTON1#2"],active.F3="F3","ACTIONBUTTON1"
assert(LR.binding(101)=="F3")
active.F3="CLICK Otro:LeftButton"
commands["ACTIONBUTTON1#3"],active.F4="F4","ACTIONBUTTON1"
assert(LR.binding(101)=="F4")
commands["ACTIONBUTTON1#2"],commands["ACTIONBUTTON1#3"]=nil,nil
BT4Button1=nil

-- Dominos puede reutilizar un botón nativo con un proxy para la pulsación.
ActionButton1.GetAttribute=attr
ActionButton1.attrs={commandName="ACTIONBUTTON1",action=2}
active.F1="CLICK ActionButton1Hotkey:HOTKEY"
assert(LR.binding(202)=="F1" and not LR.binding(101))
ActionButton1.attrs.action=1
assert(LR.binding(101)=="F1" and not LR.binding(202))
ActionButton2={GetAttribute=function() error("restringido") end}
ActionButton3={action=secret,bindingAction="ACTIONBUTTON1"}
assert(LR.binding(101)=="F1")
actions[1]={"spell",secret}
assert(not LR.binding(101))
actions[1]={"spell",101}
active.F1=secret
assert(not LR.binding(101))
active.F1="CLICK ActionButton1Hotkey:HOTKEY"
local snapshot=LR.bindingIndex()
local before=reads
combat=true
assert(not LR.bindingIndex() and not LR.binding(101,snapshot) and reads==before)
print("OK: atajos de cuatro proveedores, páginas, macros, conflictos, variantes y restricciones")
