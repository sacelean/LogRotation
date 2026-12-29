local _, LR = ...

-- Marcadores LR1 sin referencias a un informe real.
LR.localReport="LogRotationLocal"
LR.sharedReport="LogRotationShare"

-- Solo datos. No evaluar nunca el texto recibido como Lua.
function LR.decode(text)
    if type(text) ~= "string" or #text > 65536 then return nil, "Tamaño no válido" end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    local spec, report, fight, source, count, data = text:match(
        "^LR1:(%d+):([A-Za-z0-9]+):(%d+):(%d+):(%d+):(.+)$")
    if not spec or #report ~= 16 then return nil, "Cabecera LR1 no válida" end
    spec, fight, source, count = tonumber(spec), tonumber(fight), tonumber(source), tonumber(count)
    if spec < 1 or spec > 9999 or fight < 1 or fight > 2147483647 or source < 1
        or source > 2147483647 or count < 1 or count > 3000 then
        return nil, "Cabecera fuera de rango"
    end
    local events, last = {}, -60000
    for part in (data .. ";"):gmatch("([^;]*);") do
        local t, id, d, target, group = part:match("^(%-?%d+),(%d+),(%d+),([BAXFS]),([RUI])$")
        if not t then return nil, "Entrada incorrecta en la posición " .. (#events+1) end
        t, id, d = tonumber(t), tonumber(id), tonumber(d)
        if t < last or t > 86400000 or id < 1 or id > 2147483647 or d > 60000 or #events >= count then
            return nil, "Tiempo, ID o cantidad incorrectos en la posición " .. (#events+1)
        end
        events[#events+1] = {time=t, spellID=id, duration=d, target=target, group=group, start=t-d}
        last = t
    end
    if #events ~= count then return nil, "Código incompleto" end
    local origin="log"
    if fight==1 and source==1 then
        if report==LR.localReport then origin="opener"
        elseif report==LR.sharedReport then origin="shared" end
    end
    return {spec=spec,report=report,fight=fight,source=source,events=events,origin=origin}
end

-- Exportar solo campos de la secuencia validada. Los dos unos son
-- marcadores fijos del formato LR1 y nunca se leen del informe original.
function LR.exportCode(text)
    local r,err=LR.decode(text)
    if not r then return nil,err end
    local tag=r.origin=="opener" and LR.localReport or LR.sharedReport
    local parts={}
    for i,e in ipairs(r.events) do
        parts[i]=string.format("%d,%d,%d,%s,%s",e.time,e.spellID,e.duration,e.target,e.group)
    end
    local code="LR1:"..r.spec..":"..tag..":1:1:"..#parts..":"..table.concat(parts,";")
    return code,{spec=r.spec,opener=r.origin=="opener",count=#parts,
        first=r.events[1].time,last=r.events[#parts].time}
end

local base = { [1242173]=228260, [391403]=15407 }
local bars = {"ActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton",
              "MultiBarRightButton","MultiBarLeftButton","MultiBar5Button","MultiBar6Button","MultiBar7Button"}
local function lookup(id)
    local matches = {}
    for _, slot in ipairs(C_ActionBar.FindSpellActionButtons(id) or {}) do matches[slot]=true end
    for _, prefix in ipairs(bars) do
        for i=1,12 do
            local b = _G[prefix .. i]
            if b and b.action and matches[b.action] then
                local cmd = b.bindingAction
                local key = cmd and GetBindingKey(cmd)
                if not key then key = GetBindingKey("CLICK " .. prefix .. i .. ":LeftButton") end
                if key and key ~= "" then return GetBindingText(key, 1) end
            end
        end
    end
end
function LR.binding(id)
    if InCombatLockdown() then return end
    local ok, key = pcall(lookup, id)
    if ok and key then return key end
    if base[id] then
        ok, key = pcall(lookup, base[id])
        if ok then return key end
    end
end
