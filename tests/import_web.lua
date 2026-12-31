-- El test de Node pasa la cadena LR1 por stdin. La suite Lua también
-- funciona sola, sin red ni Node, usando la misma muestra de referencia.
local LR={}
for _,file in ipairs({"Import","Filters"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local expected="LR1:257:LogRotationShare:1:1:4:-2000,101,1234,B,R;0,101,0,A,U;0,101,0,X,I;0,101,0,B,R"
local code=arg[1]=="--stdin" and io.read("*a") or expected
assert(code==expected)
local r=assert(LR.decode(code))
assert(r.origin=="shared" and r.events[1].start==-3234 and r.events[2].target=="A")
for i,n in ipairs({2,3,3,4}) do
    assert(#LR.filterSteps(r.events,i)==n)
end
assert(LR.exportCode(code)==code)
-- Las rotaciones de versiones anteriores siguen abriéndose y se anonimizan al compartir.
local legacy=code:gsub("LogRotationShare:1:1:", "AbCdEf1234567890:2:11:")
assert(LR.decode(legacy).origin=="log")
assert(LR.exportCode(legacy)==code)
print("OK: importación web, tiempos, grupos y privacidad")
