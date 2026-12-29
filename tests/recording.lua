local LR={}
for _,file in ipairs({"Import","Recording"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local hidden={}
function issecretvalue(value) return value==hidden end
local function cast(r,guid,id,at)
    r:observe("player",guid,id)
    r:observe("player",guid,id,at)
end
local r=LR.newRecording(257)
r:observe("party1","other",100)
r:observe("party1","other",100,1)
assert(not r.incomplete and not r.zero)
r:observe("player","proc",100,2)
assert(r.incomplete and not r.zero)
for _,data in ipairs({{hidden,"x",101},{"player",hidden,101},{"player","x",hidden},
    {"player",nil,101},{"player","",101},{"player","x",0},{"player","x",1.3}}) do
    local bad=LR.newRecording(257)
    bad:observe(data[1],data[2],data[3])
    bad:observe(data[1],data[2],data[3],500)
    bad:stop()
    assert(bad.incomplete and not bad:encode() and not bad.zero)
end
r=LR.newRecording(257)
r:observe("player","first",101)
cast(r,"first",101,12500)
cast(r,"first",101,13000)
cast(r,"other",101,13000)
cast(r,"again",102,13000)
assert(#r.steps==3 and not r.incomplete and not r:encode())
r:stop()
cast(r,"after",102,15000)
assert(not r.incomplete and not r.casts)
local code=r:encode()
local ref=assert(LR.decode(code))
assert(ref.spec==257 and #ref.events==3 and ref.events[1].time==0)
assert(ref.events[2].time==500 and ref.events[3].time==500)
assert(ref.events[2].spellID==101 and ref.events[3].spellID==102)
assert(ref.events[1].target=="X" and ref.events[1].duration==0)
assert(not code:find("first",1,true))
for _,id in ipairs({102,hidden}) do
    local bad=LR.newRecording(257)
    bad:observe("player","a",101)
    bad:observe("player","a",id,10)
    bad:stop()
    assert(bad.incomplete and not bad:encode())
end
local cancelled=LR.newRecording(257)
cancelled:observe("player","cancelled",100)
cancelled:stop()
assert(cancelled.incomplete and not cancelled:encode())
for _,id in ipairs({1,2147483647}) do
    r=LR.newRecording(257)
    for i=1,3010 do cast(r,"cast"..i,id,i*1000) end
    local saved=assert(LR.decode(r:encode()))
    assert(not r.casts and r.reason and #saved.events==#r.steps)
    assert(id==1 and #r.steps==3000 or id~=1 and #r.steps<3000)
end
print("OK: confirmación, duplicados, simultáneos, datos ocultos y límites LR1")
