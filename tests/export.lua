local LR={}
assert(loadfile("LogRotation/Import.lua"))("LogRotation",LR)
-- Debe conservar simultáneos, prepull, duraciones, grupos y todos los objetivos.
local body="-850,987,275,B,R;0,2,0,A,U;0,3,300,X,I;499,4,0,F,R;1500,5,0,S,R"
local original="LR1:257:ABCDEF0123456789:481:521:5:"..body
local masked="LR1:257:LogRotationShare:1:1:5:"..body
local code,summary=assert(LR.exportCode(original))
assert(not summary.report and not summary.source and not summary.fight)
assert(summary.count==5 and summary.first==-850 and summary.last==1500)
assert(code==masked and LR.exportCode(code)==masked)
assert(LR.decode(code).origin=="shared" and LR.decode(original).origin=="log")
assert(LR.decode(original).report=="ABCDEF0123456789" and LR.decode(original).source==521)
assert(LR.exportCode("LR1:257:LogRotationLocal:481:521:5:"..body)==masked)
assert(LR.exportCode("LR1:257:LogRotationLocal:1:1:5:"..body)=="LR1:257:LogRotationLocal:1:1:5:"..body)
assert(not LR.exportCode(original..";") and not LR.exportCode("") and not LR.exportCode(nil))
-- Verificar ambos límites LR1 sin depender del portapapeles de WoW.
local parts={}
for i=1,3000 do parts[i]=i..",1234567,0,X,R" end
local large="LR1:256:AaBbCcDdEeFfGgHh:10:77:3000:"..table.concat(parts,";")
local shared=assert(LR.exportCode(large))
assert(#shared<=65536 and #LR.decode(shared).events==3000 and not shared:find("AaBbCcDdEeFfGgHh"))
local prefix="LR1:256:AaBbCcDdEeFfGgHh:1:1:3000:"
local remaining=65536-#prefix-#table.concat(parts,";")
for i in ipairs(parts) do
    local extra=math.min(4,remaining)
    parts[i]=parts[i]:gsub(",0,X,R$",","..(extra==0 and "0" or "1"..string.rep("0",extra))..",X,R")
    remaining=remaining-extra
    if remaining==0 then break end
end
local full=prefix..table.concat(parts,";")
assert(#full==65536 and #assert(LR.exportCode(full))==65536)
assert(not LR.exportCode(full.." "))
print("OK: exportación sin IDs de origen, LR1 completo, códigos dañados y reexportación")
