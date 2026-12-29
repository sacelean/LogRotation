local LR={}
for _,file in ipairs({"Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local steps={}
for i,ms in ipairs({-1500,0,29000,29999,30000,30000,60000,90000}) do
    steps[i]={time=ms,start=ms,spellID=i}
end
steps[5].start=27000
local function part(a,b)
    return assert(LR.section(steps,a,b))
end
for _,t in ipairs({-60000,-1234,0,1,1000,1230,1234,60000,86401000}) do
    assert(LR.parseSeconds(LR.seconds(t))==t)
end
assert(LR.parseSeconds(" 30,125 ")==30125)
for _,bad in ipairs({"","a","-","10:31","1.0001","2e3","--5"}) do assert(not LR.parseSeconds(bad)) end
for _,pair in ipairs({{1000,1000},{30000,1},{1,1000},{-60001,1},{0,86401001}}) do
    assert(not LR.section(steps,pair[1],pair[2]))
end
for _,pair in ipairs({{30,4},{60,6},{90,7}}) do
    local s=part(-60000,pair[1]*1000)
    assert(s.first==1 and s.limit==pair[2] and s.ids[1] and not s.ids[8])
end
local inside=part(29000,30000)
assert(inside.first==3 and inside.limit==4)
for _,mode in ipairs({"hybrid","step","chrono"}) do
    local a=LR.newAttempt(steps,mode,inside.first,100,"count",3000,inside)
    assert(a.countEnd==3100 and a:elapsed(3100)==29000)
    assert(a:cast(3100,3))
    assert(a:cast(4099,4))
    assert(a.done and a.data.hits==2 and a.data.abs==0 and a.data.limit==4 and not a:progress(4200))
end
local one=part(29999,30000)
local a=LR.newAttempt(steps,"chrono",4,0,"timeline",0,one)
assert(not a:cast(0,5) and not a.data.rows[5])
assert(not a:tick(999) and a:tick(1000) and a.done and a.data.missing==1)
a=LR.newAttempt(steps,"step",4,0,"first",0,one)
a:skip()
assert(a.done and a.data.skipped==1)
a=LR.newAttempt(steps,"chrono",5,0,"count",1000,part(30000,31000))
assert(a.countEnd==3000 and a:cast(3000,6) and a:cast(3000,5))
a:tick(4000)
assert(a.done and a.data.abs==0 and a.data.hits==2 and not a.data.rows[7])
-- Mismo primer paso y último paso alcanzado, pero referencias de distinta longitud.
local function partial(s)
    local p=LR.newAttempt(steps,"hybrid",3,0,"first",0,s)
    p:cast(0,3)
    p:cast(999,4)
    return LR.saveAttempt({},p,100)
end
local saved=partial(inside)
local list={saved,partial(nil),partial(part(29000,30001)),partial(part(28999,30000)),partial(inside)}
for i=2,4 do assert(not LR.compare(saved,list[i])) end
assert(LR.previousAttempt(list,1)==list[5] and LR.compare(saved,list[5])==0)
assert(steps[5].start==27000 and #steps==8)
print("OK: límites por éxito, prepull, simultáneos, tres modos e historial por tramo")
