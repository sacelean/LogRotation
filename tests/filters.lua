local LR={}
for _,file in ipairs({"Import","Filters","Practice","Evaluation"}) do
    assert(loadfile("LogRotation/"..file..".lua"))("LogRotation",LR)
end
local code="LR1:256:ABCDEF0123456789:1:1:6:-500,101,0,B,R;0,102,0,A,U;0,103,0,A,I;500,101,0,B,U;700,104,0,B,R;1100,102,0,A,U"
local steps=assert(LR.decode(code)).events
local skills=LR.listSkills(steps)
assert(#skills==4 and skills[1].id==101 and skills[1].count==2 and skills[2].count==2)
local draft=LR.filterDraft()
draft.categories[101]="defensive"
draft.excluded.defensive=true
assert(not LR.includeStep(steps[1],1,draft) and not LR.includeStep(steps[4],4,draft))
local edit=LR.filterDraft(draft)
edit.spells[101]=true
edit.spells[102]=false
assert(LR.includeStep(steps[4],1,edit) and not LR.includeStep(steps[2],4,edit))
assert(not LR.includeStep(steps[4],1,draft) and LR.includeStep(steps[2],4,draft))
assert(LR.filterDraft(edit).spells[102]==false)
for i,n in ipairs({2,5,3,6}) do
    local count=0
    for _,step in ipairs(steps) do
        if LR.includeStep(step,i) then count=count+1 end
    end
    assert(count==n)
end
print("OK: filtros básicos, grupos mixtos, categorías, excepciones y borradores independientes")
local queue,active,excluded,key=LR.filterSteps(steps,4,draft)
assert(#queue==4 and queue[1]==steps[2] and queue[2]==steps[3] and queue[4].time==1100)
assert(not active[101] and excluded[101] and active[102] and key=="90")
local other=LR.filterDraft()
other.spells[102]=false
local sameSize,_,_,otherKey=LR.filterSteps(steps,4,other)
assert(#queue==#sameSize and key~=otherKey)
other.spells[102]=nil
other.spells[101]=false
assert(select(4,LR.filterSteps(steps,4,other))==key)
local original,_,_,unchanged=LR.filterSteps(steps,4)
assert(#original==6 and unchanged=="" and LR.exportCode(code):match("6:%-500,101,0,B,R;0,102"))
print("OK: selección efectiva, tiempos simultáneos, restauración y exportación completa")
local old={other={},latest={first=1,last=1}}
local profile={mode="hybrid",filter=4,history={hybrid4=old}}
assert(LR.filterHistory(profile,"")==old and not LR.filterHistory(profile,key))
local first=LR.filterHistory(profile,key,true)
local second=LR.filterHistory(profile,otherKey,true)
local function save(h,t)
    local a=LR.newAttempt(queue,"hybrid",1,0,"first",3000)
    a.data.selection=h.selection
    a:cast(0,102)
    return LR.saveAttempt(h,a,t)
end
local b=save(second,0)
for i=1,11 do save(first,i) end
assert(#first.attempts==10 and first.attempts[10].endedAt==2 and #second.attempts==1)
assert(LR.compatible(first.attempts[1],first.attempts[2]) and not LR.compatible(first.attempts[1],b))
assert(LR.filterHistory(profile,"")==old and old.latest.first==1)
profile.mode="step"
assert(not LR.filterHistory(profile,key))
-- Todos los patrones con grupos mixtos y última cifra incompleta.
for filter=1,4 do
    for _,id in ipairs({101,102,103,104}) do
        for _,value in ipairs({false,true}) do
            local draft=LR.filterDraft()
            draft.spells[id]=value
            local _,_,_,signature=LR.filterSteps(steps,filter,draft)
            local again=assert(LR.restoreSelection(steps,filter,signature,draft.categories))
            assert(select(4,LR.filterSteps(steps,filter,again))==signature)
        end
    end
end
local many={}
for i=1,3000 do many[i]=steps[1+(i-1)%6] end
local _,_,_,maxKey=LR.filterSteps(many,4,draft)
assert(#maxKey==750 and LR.restoreSelection(many,4,maxKey,draft.categories))
assert(not LR.restoreSelection(steps,4,"badkey",{}))
print("OK: diez por selección, modos, historial previo y recuperación de hasta 3000 pasos")
