local _,LR=...
local R={}
R.__index=R

-- Cabecera local reservada. No se asignan objetivos ni tiempos de inicio
-- a partir de SENT. El reloj de LR1 mide el éxito del lanzamiento.
local function entry(ms,id)
    return ms..","..id..",0,X,R"
end
local function header(spec,count)
    return "LR1:"..spec..":"..LR.localReport..":1:1:"..count..":"
end
function LR.newRecording(spec)
    return setmetatable({spec=spec,steps={},casts={},pending=0,
        bytes=#header(spec,3000)-1,page=1},R)
end

function R:stop(reason)
    if not self.casts then return end
    if self.pending>0 then self.incomplete=true end
    self.casts=nil
    self.reason=reason
end

-- El GUID solo vive durante la captura. false marca una acción ya confirmada.
function R:observe(unit,guid,id,at)
    if not self.casts then return end
    if issecretvalue and issecretvalue(unit) then self.incomplete=true return end
    if unit~="player" then return end
    if (issecretvalue and (issecretvalue(guid) or issecretvalue(id)))
        or type(guid)~="string" or guid=="" or type(id)~="number"
        or id<1 or id>2147483647 or id%1~=0 then
        self.incomplete=true
        return
    end
    local expected=self.casts[guid]
    if expected==false then return end
    if not at then
        if not expected then
            if self.pending>=3000 then self.incomplete=true return end
            self.casts[guid]=id
            self.pending=self.pending+1
        end
        return
    end
    if expected~=id then self.incomplete=true return end
    self.casts[guid]=false
    self.pending=self.pending-1
    self.zero=self.zero or at
    local ms=at-self.zero
    local size=#entry(ms,id)+1
    if ms>86400000 or self.bytes+size>65536 then
        self:stop("Límite de LR1 alcanzado. Se conserva la parte anterior.")
        return true
    end
    self.bytes=self.bytes+size
    self.steps[#self.steps+1]={time=ms,spellID=id}
    if #self.steps==3000 then self:stop("Límite de 3000 pasos alcanzado.") end
    return true
end

function R:encode()
    if self.casts or #self.steps==0 then return end
    local parts={}
    for i,step in ipairs(self.steps) do
        parts[i]=entry(step.time,step.spellID)
    end
    return header(self.spec,#parts)..table.concat(parts,";")
end
