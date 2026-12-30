local _, LR = ...

local base = { [1242173]=228260, [391403]=15407 }
local bars = {"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton",
              "MultiBarRightButton","MultiBarLeftButton","MultiBar5Button","MultiBar6Button","MultiBar7Button"}
local function secret(v)
    return issecretvalue and issecretvalue(v)
end
local function text(v)
    return not secret(v) and type(v)=="string" and v~=""
end
local function validID(v)
    return not secret(v) and type(v)=="number" and v>0 and v%1==0
end

-- Solo identificar un lanzamiento. No evaluar condiciones ni ejecutar la macro.
local function castID(body)
    if not text(body) then return end
    local spell
    for line in body:gmatch("[^\r\n]+") do
        local command,rest=line:match("^%s*(%S+)%s*(.-)%s*$")
        if command then
            command=command:lower()
            if command~="#show" and command~="#showtooltip" then
                if spell or (command~="/cast" and command~="/lanzar" and
                    command~=SLASH_CAST1 and command~=SLASH_CAST2) then return end
                if rest:find(";",1,true) then return end
                -- Sin [] la tecla podría no hacer nada (p. ej. [mod:alt] o [button:2]).
                local fallback=rest:sub(1,1)~="["
                while rest:sub(1,1)=="[" do
                    local conditions,tail=rest:match("^(%b[])%s*(.*)$")
                    if not conditions then return end
                    if conditions=="[]" then fallback=true end
                    rest=tail
                end
                if not fallback then return end
                spell=rest:gsub("^!","")
                if spell=="" or spell:find("[%[%]]") or tonumber(spell) then return end
            end
        end
    end
    if spell then return C_Spell.GetSpellIDForSpellIdentifier(spell) end
end

-- En Retail, el subtipo "spell" da el ID del hechizo, no el índice de macro.
-- Construir el mapa solo si hay una macro con tecla. Un nombre repetido es ambiguo.
local function macroNames()
    local names={}
    local account,character=GetNumMacros()
    if secret(account) or secret(character) then return names end
    local offset=Constants.MacroConsts.MAX_ACCOUNT_MACROS
    local getName=C_Macro and C_Macro.GetMacroName or GetMacroInfo
    for i=1,account+character do
        local index=i<=account and i or offset+i-account
        local name=getName(index)
        if secret(name) then return {} end
        if text(name) then
            if names[name]==nil then names[name]=index else names[name]=false end
        end
    end
    return names
end

local function macroSpell(index,slot,id,subtype)
    local macro=id
    if subtype=="spell" then
        local name=(C_ActionBar.GetActionText or GetActionText)(slot)
        if not text(name) then return end
        index.names=index.names or macroNames()
        macro=index.names[name]
    elseif subtype and subtype~="" then
        return
    end
    if not validID(macro) then return end
    local _,_,body=GetMacroInfo(macro)
    local spell=castID(body)
    if validID(spell) and (subtype~="spell" or spell==id) then return spell end
end

local function activeKey(command,name,click,...)
    for i=1,select("#",...) do
        local key=select(i,...)
        if text(key) then
            -- Otra barra puede haber redirigido la misma tecla a una página distinta.
            local active=command
            if GetBindingAction then active=GetBindingAction(key,true) end
            if text(active) and (active==command or active==click or
                active=="CLICK "..name.."Hotkey:HOTKEY") then
                local label=GetBindingText(key,1)
                if text(label) then return label end
            end
        end
    end
end

local function boundKey(command,name,click)
    if text(command) then return activeKey(command,name,click,GetBindingKey(command)) end
end

local function inspect(index,b,name,provider)
    local command,slot,click
    if provider then
        -- LibActionButton (ElvUI, Bartender4) refleja la página del botón en _state_action.
        if secret(b._state_type) or (b._state_type and b._state_type~="action") then return end
        if secret(b.config) or secret(b.keyBoundTarget) then return end
        local config=b.config or {}
        if secret(config.keyBoundClickButton) then return end
        command=b.keyBoundTarget or config.keyBoundTarget
        click=config.keyBoundClickButton or provider
        slot=b._state_action
        if not secret(slot) and slot==nil then
            if b.GetAttribute then slot=b:GetAttribute("action") end
            if not secret(slot) and slot==nil then slot=b.action end
        end
    else
        -- Dominos también reutiliza botones de Blizzard. Su atributo prevalece sobre .action.
        command=b.GetAttribute and b:GetAttribute("commandName")
        if secret(command) then return end
        if text(command) then
            slot=b:GetAttribute("action")
            click="HOTKEY"
        else
            command,slot,click=b.bindingAction,b.action,"LeftButton"
        end
    end
    if not validID(slot) or not text(click) or secret(command) then return end
    local target="CLICK "..name..":"..click
    local key=boundKey(command,name,target)
    if not key and command~=target then key=boundKey(target,name,target) end
    if not key and provider and click~="LeftButton" then
        local left="CLICK "..name..":LeftButton"
        key=boundKey(left,name,left)
    end
    if not key then return end
    local kind,id,subtype=GetActionInfo(slot)
    if secret(kind) or secret(subtype) or not validID(id) then return end
    if kind=="spell" then
        index.slots[slot]=index.slots[slot] or key
        index.spells[id]=index.spells[id] or key
    elseif kind=="macro" then
        local spell=macroSpell(index,slot,id,subtype)
        if spell then index.macros[spell]=index.macros[spell] or key end
    end
end

local function scan(index,prefix,count,provider)
    for i=1,count do
        local name=prefix..i
        local button=_G[name]
        -- Aislar botones de terceros que estén restringidos o aún sin inicializar.
        if not secret(button) and button then pcall(inspect,index,button,name,provider) end
    end
end

local function loaded(name)
    if not C_AddOns or not C_AddOns.IsAddOnLoaded then return true end
    local ok,enabled=pcall(C_AddOns.IsAddOnLoaded,name)
    return ok and not secret(enabled) and enabled
end

function LR.bindingIndex()
    if InCombatLockdown() then return end
    local index={slots={},spells={},macros={}}
    for _,prefix in ipairs(bars) do scan(index,prefix,12) end
    if loaded("ElvUI") then
        for bar=1,15 do scan(index,"ElvUI_Bar"..bar.."Button",12,"LeftButton") end
    end
    if loaded("Bartender4") then scan(index,"BT4Button",180,"Keybind") end
    if loaded("Dominos") then scan(index,"DominosActionButton",168) end
    return index
end

local function lookup(index,id)
    if index.spells[id] then return index.spells[id] end
    -- Conservar las variantes que reconoce WoW, solo en casillas de hechizo directo.
    if next(index.slots) and C_ActionBar and C_ActionBar.FindSpellActionButtons then
        local ok,slots=pcall(C_ActionBar.FindSpellActionButtons,id)
        if ok and not secret(slots) and type(slots)=="table" then
            for _,slot in ipairs(slots) do
                if validID(slot) and index.slots[slot] then return index.slots[slot] end
            end
        end
    end
    return index.macros[id]
end

function LR.binding(id,index)
    if InCombatLockdown() or not validID(id) then return end
    index=index or LR.bindingIndex()
    return lookup(index,id) or (base[id] and lookup(index,base[id]))
end
