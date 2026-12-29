local _,LR=...

-- Un mismo ID puede aparecer en varios grupos de un LR1. Sin una regla
-- individual, cada aparición debe conservar la decisión del filtro básico.
local function basic(group,filter)
    return group=="R" or filter==4 or (group=="U" and filter==2) or (group=="I" and filter==3)
end

function LR.includeStep(step,filter,rules)
    local id=step.spellID
    local default=basic(step.group,filter)
    if rules then
        local choice=rules.spells[id]
        if choice~=nil then return choice,default end
        local category=rules.categories[id]
        if category and rules.excluded[category] then return false,default end
    end
    return default,default
end

-- Borrador independiente hasta pulsar Aplicar. Las categorías se conservan
-- al restaurar la secuencia completa, pero dejan de excluir pasos.
function LR.filterDraft(saved)
    local draft={spells={},categories={},excluded={}}
    if saved then
        for key,dest in pairs(draft) do
            for id,value in pairs(saved[key] or {}) do dest[id]=value end
        end
    end
    return draft
end

function LR.listSkills(steps)
    local list,byID={},{}
    for _,step in ipairs(steps) do
        local id=step.spellID
        local row=byID[id]
        if not row then
            row={id=id,count=0}
            list[#list+1]=row
            byID[id]=row
        end
        row.count=row.count+1
    end
    return list,byID
end

-- Mantener las referencias originales y la posición exacta de cada cambio.
-- La selección efectiva es independiente del orden en que se editaron las reglas.
function LR.filterSteps(steps,filter,rules)
    local events,active,excluded={},{},{}
    -- Cuatro posiciones por dígito hexadecimal, hasta 750 caracteres por LR1.
    local changes,mask,bit={},0,1
    local changed=false
    for i,step in ipairs(steps) do
        local include,default=LR.includeStep(step,filter,rules)
        if include~=default then mask=mask+bit changed=true end
        bit=bit*2
        if bit==16 or i==#steps then
            if rules then changes[#changes+1]=string.format("%x",mask) end
            mask,bit=0,1
        end
        if include then
            events[#events+1]=step
            active[step.spellID]=true
        else
            excluded[step.spellID]=true
        end
    end
    return events,active,excluded,changed and table.concat(changes) or ""
end

-- Las selecciones básicas mantienen sus claves antiguas. Solo un intento
-- con datos abre un historial nuevo. El número identifica la selección al verla.
function LR.filterHistory(profile,selection,create)
    if not profile then return end
    local key=profile.mode..profile.filter
    if selection~="" then key=key..":"..selection end
    local h=profile.history[key]
    if not h and create then
        h={other={}}
        if selection~="" then
            profile.nextSelection=(profile.nextSelection or 0)+1
            h.selection=profile.nextSelection
        end
        profile.history[key]=h
    end
    return h
end

-- Recuperar la cola exacta de un historial sin duplicar la rotación ni
-- sobrescribir las categorías actuales. Solo cambian las excepciones por ID.
function LR.restoreSelection(steps,filter,selection,categories)
    local rules={categories=categories,spells={},excluded={}}
    if selection=="" then return rules end
    if #selection~=math.ceil(#steps/4) then return end
    local mask
    for i,step in ipairs(steps) do
        if i%4==1 then
            local digit=math.ceil(i/4)
            mask=tonumber(selection:sub(digit,digit),16)
            if not mask then return end
        end
        if mask%2==1 then rules.spells[step.spellID]=not basic(step.group,filter) end
        mask=math.floor(mask/2)
    end
    if select(4,LR.filterSteps(steps,filter,rules))==selection then return rules end
end
