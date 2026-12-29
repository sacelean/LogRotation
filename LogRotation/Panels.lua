local _,LR=...
local UI={}
LR.ui=UI

-- Controles compartidos. Cada página crea sus propios widgets una sola vez.
local function fill(parent,x,y,w,h,r,g,b,a)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function label(parent,x,y,w,font)
    local l=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    l:SetPoint("TOPLEFT",x,-y)
    l:SetWidth(w)
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    return l
end
UI.label=label

local function button(parent,x,y,w,text,fn,style)
    local b=CreateFrame("Button",nil,parent)
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(w,style=="primary" and 40 or 26)
    local font=style=="primary" and "GameFontNormalLarge" or "GameFontHighlight"
    local l=b:CreateFontString(nil,"OVERLAY",font)
    l:SetPoint("CENTER")
    l:SetWidth(w-8)
    l:SetWordWrap(false)
    b:SetFontString(l)
    b:SetNormalFontObject(font)
    b:SetDisabledFontObject("GameFontDisable")
    b:SetHighlightFontObject("GameFontNormal")
    if style~="link" then
        local bg=b:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        if style=="primary" then bg:SetColorTexture(.38,.24,.66,1)
        else bg:SetColorTexture(.17,.16,.26,.95) end
    end
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(.7,.57,1,.16)
    b:SetText(text)
    b:SetScript("OnClick",fn)
    return b
end
UI.button=button

local function panel(parent)
    local p=CreateFrame("Frame",nil,parent)
    p:SetAllPoints(parent)
    return p
end
UI.panel=panel

function UI.header(parent,go)
    local bar=CreateFrame("Frame",nil,parent)
    bar:SetPoint("TOPLEFT")
    bar:SetSize(650,80)
    local icon=bar:CreateTexture(nil,"ARTWORK")
    icon:SetTexture([[Interface\AddOns\LogRotation\Icon.tga]])
    icon:SetSize(32,32)
    icon:SetPoint("TOPLEFT",18,-9)
    label(bar,62,15,320,"GameFontNormalLarge"):SetText("LogRotation")
    local tabs={}
    fill(bar,16,78,618,1,.24,.22,.33)
    for i,tab in ipairs({{"setup","Entrenar"},{"library","Rotaciones"},{"history","Historial"},{"design","Ajustes"}}) do
        local route=tab[1]
        local x,y=(i==4 and 506 or 16+(i-1)*122),i==4 and 12 or 47
        local b=button(bar,x,y,112,tab[2],function() go(route) end,"link")
        if i==4 then
            local gear=b:CreateTexture(nil,"ARTWORK")
            gear:SetTexture("Interface/Icons/INV_Misc_Gear_01")
            gear:SetSize(16,16)
            gear:SetPoint("LEFT",6,0)
        end
        tabs[route]=fill(bar,x+6,y+30,100,2,.75,.6,1)
    end
    function bar:select(route)
        for key,line in pairs(tabs) do line:SetShown(key==route) end
    end
    return bar
end

local function dropdown(parent,x,y,w,items,choose,context)
    local b=button(parent,x,y,w,"",function(owner)
        MenuUtil.CreateContextMenu(owner,function(_,root)
            local target=context and context()
            for _,item in ipairs(items) do
                local value=item[1]
                root:CreateButton(item[2],function() choose(value,target) end)
            end
        end)
    end)
    local arrow=b:CreateTexture(nil,"ARTWORK")
    arrow:SetTexture("Interface/ChatFrame/UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(16,16)
    arrow:SetPoint("RIGHT",-5,0)
    return b
end
local modes={{"hybrid","Híbrido"},{"step","Secuencial"},{"chrono","Cronológico"}}
local descriptions={
    hybrid="Espera tu acierto y mide cuánto te adelantas o te retrasas.",
    step="Espera a que aciertes para pasar a la siguiente habilidad.",
    chrono="Avanza al ritmo del registro, aunque omitas una habilidad.",
}
local function delayLabel(seconds)
    if not seconds then return "Preparación (3 s)" end
    return seconds==0 and "Sin cuenta atrás" or "Prepull "..seconds.." s"
end
local delays={{nil,delayLabel(nil)}}
for _,seconds in ipairs({0,3,5,10}) do delays[#delays+1]={seconds,delayLabel(seconds)} end

function UI.training(p,actions,groups)
    local self={}
    local empty,ready=panel(p),panel(p)
    local title=label(empty,25,84,600,"GameFontNormalLarge")
    title:SetJustifyH("CENTER")
    title:SetText("Tu primera rotación")
    local first=label(empty,25,122,600)
    first:SetJustifyH("CENTER")
    local add=button(empty,175,168,300,"Importar rotación",actions.importPage,"primary")

    local record=button(empty,175,218,300,"Grabar opener",actions.record)

    local spec=label(ready,26,22,475,"GameFontHighlightSmall")
    local name=label(ready,26,44,480,"GameFontNormalLarge")
    button(ready,520,38,108,"Cambiar",actions.library,"link")
    fill(ready,24,71,602,148,.1,.09,.16)
    local cards={}
    for i=1,5 do
        local c=LR.newCard(ready,label,i,true)
        local size=i==1 and 54 or 42
        c.slot:SetSize(114,136)
        c.target:SetWidth(114)
        if c.divider then
            c.divider:SetPoint("TOP",c.slot,"TOPLEFT",-2,0)
            c.divider:SetSize(3,79)
        end
        c.icon:SetPoint("TOP",0,-25)
        c.icon:SetSize(size,size)
        for _,text in ipairs({c.key,c.name,c.detail}) do
            text:ClearAllPoints()
            text:SetWidth(114)
            text:SetJustifyH("CENTER")
        end
        c.key:SetPoint("TOP",0,-85)
        c.name:SetPoint("TOP",0,-104)
        c.detail:SetPoint("TOP",0,-121)
        cards[i]=c
    end
    self.cards=cards
    label(ready,26,231,220,"GameFontNormal"):SetText("Modo de práctica")
    local mode=dropdown(ready,390,224,234,modes,actions.mode)
    local explanation=label(ready,26,258,600)
    button(ready,23,279,178,"Opciones de práctica",actions.expand,"link")
    local mark=label(ready,204,286,30,"GameFontNormal")
    local brief=label(ready,245,286,379,"GameFontHighlightSmall")
    brief:SetJustifyH("RIGHT")
    local advanced=panel(ready)
    local filters={}
    for i,t in ipairs(groups) do filters[i]={i,t} end
    label(advanced,26,323,116):SetText("Habilidades")
    local filter=dropdown(advanced,129,316,189,filters,actions.filter)
    label(advanced,347,323,70):SetText("Inicio")
    local delay=dropdown(advanced,435,316,189,delays,actions.delay)
    local step=label(advanced,26,366,244)
    local reset=button(advanced,283,359,105,"Inicio",actions.reset)
    local prev=button(advanced,396,359,110,"Anterior",actions.prev)
    local nextStep=button(advanced,514,359,110,"Siguiente",actions.next)
    button(advanced,25,399,176,"Tramo de práctica",actions.section)
    button(advanced,210,399,158,"Ritmo y errores",actions.pacing)
    local edit=button(advanced,378,399,246,"Filtros avanzados",actions.filters)
    local start=button(ready,25,320,600,"Empezar práctica",actions.start,"primary")
    function self:draw(s)
        empty:SetShown(not s.profile)
        ready:SetShown(s.profile~=nil)
        if not s.profile then
            first:SetText(InCombatLockdown() and "Sal de combate para importar o grabar." or "Importa un código LR1 o graba tu apertura en un muñeco.")
            add:SetEnabled(not InCombatLockdown())
            record:SetText(s.draft and "Revisar opener" or "Grabar opener")
            record:SetEnabled(not InCombatLockdown())
            return 302
        end
        local source=s.profile.recorded and "Opener propio"
            or s.origin=="opener" and "Opener compartido"
            or s.origin=="shared" and "Rotación compartida" or "Pull "..s.pull
        local selected=LR.sectionText(s.section)..(s.loop and "   ·   Bucle" or "")
        edit:SetEnabled(not InCombatLockdown())
        local pace=s.speed~=100 and ("   ·   "..LR.speedLabel(s.speed)) or ""
        local retry=s.restart and "   ·   Reinicio activo" or ""
        spec:SetText(s.spec.."   ·   "..source.."   ·   "..s.total.." pasos"..pace..retry)
        name:SetText(s.profile.name)
        mode:SetText(s.mode)
        explanation:SetText(descriptions[s.profile.mode])
        advanced:SetShown(s.expanded)
        mark:SetText(s.expanded and "−" or "+")
        local countdown=delayLabel(s.delay)
        local detail=s.section and selected or groups[s.profile.filter]
        if s.custom then detail=detail.." *" end
        brief:SetText(s.total==0 and "Sin pasos. Cambia el filtro." or (detail.."   ·   "..countdown.."   ·   Paso "..s.pos))
        filter:SetText(groups[s.profile.filter]..(s.custom and " *" or ""))
        delay:SetText(countdown)
        step:SetText(s.loop and "Desde el inicio del tramo" or s.total>0 and ("Empezar en el paso "..s.pos.." de "..s.total) or "Sin pasos para este filtro")
        reset:SetEnabled(s.pos>1)
        prev:SetEnabled(s.pos>1)
        nextStep:SetEnabled(not s.loop and s.pos<s.total)
        start:SetEnabled(s.total>0)
        start:ClearAllPoints()
        start:SetPoint("TOPLEFT",25,s.expanded and -441 or -321)
        local n=math.max(0,math.min(s.count,s.total-s.pos+1))
        for i,c in ipairs(cards) do
            c.slot:ClearAllPoints()
            c.slot:SetPoint("TOPLEFT",325+(i-1-n/2)*118+2,-78)
        end
        return s.expanded and 518 or 398
    end
    return self
end

function UI.library(p,actions)
    local self={page=1}
    label(p,24,25,210,"GameFontNormalLarge"):SetText("Mis rotaciones")
    local record=button(p,241,17,172,"Grabar opener",actions.record)
    local add=button(p,424,17,202,"Importar rotación",actions.importPage)
    local hint=label(p,24,58,602,"GameFontHighlightSmall")
    local rows={}
    for i=1,6 do
        local y=90+45*(i-1)
        local row={}
        local choose=button(p,24,y,469,"",function() actions.select(row.item) end)
        local active=label(p,505,y+6,63,"GameFontNormalSmall")
        local more=button(p,577,y,49,"...",function(owner)
            local target=row.item
            MenuUtil.CreateContextMenu(owner,function(_,root)
                root:CreateButton("Exportar",function() actions.manage(target,"export") end)
                root:CreateButton("Renombrar",function() actions.manage(target,"rename") end)
                root:CreateButton("Borrar",function() actions.manage(target,"delete") end)
            end)
        end)
        row.choose,row.active,row.more=choose,active,more
        rows[i]=row
    end
    local previous=button(p,210,368,60,"<",function() actions.scroll(-1) end)
    local page=label(p,275,375,100)
    page:SetJustifyH("CENTER")
    local following=button(p,380,368,60,">",function() actions.scroll(1) end)
    function self:draw(list,selected,draft)
        local pages=math.max(1,math.ceil(#list/#rows))
        self.page=math.max(1,math.min(self.page,pages))
        local canEdit=not InCombatLockdown()
        add:SetEnabled(canEdit)
        record:SetText(draft and "Revisar opener" or "Grabar opener")
        record:SetEnabled(canEdit)
        hint:SetText(not canEdit and "Sal de combate para gestionar las rotaciones."
            or #list==0 and "Importa una rotación o selecciona un muñeco y graba tu opener."
            or "Elige una rotación para entrenar. Usa ... para exportar, renombrar o borrar.")
        for i,row in ipairs(rows) do
            local index=(self.page-1)*#rows+i
            local item=list[index]
            row.item=item
            row.choose:SetShown(item~=nil)
            row.more:SetShown(item~=nil)
            row.active:SetShown(item~=nil and selected==index)
            if item then
                row.choose:SetText(item.name)
                row.choose:SetEnabled(canEdit)
                row.more:SetEnabled(canEdit)
                row.active:SetText("Activa")
            end
        end
        page:SetText(self.page.." / "..pages)
        page:SetShown(pages>1)
        previous:SetShown(pages>1)
        following:SetShown(pages>1)
        previous:SetEnabled(self.page>1)
        following:SetEnabled(self.page<pages)
    end
    return self
end

local function input(parent,y,max)
    local b=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    b:SetPoint("TOPLEFT",34,-y)
    b:SetSize(580,28)
    b:SetMaxLetters(max)
    b:SetAutoFocus(false)
    b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    b:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
    return b
end

-- La captura solo redibuja el contador y la última habilidad confirmada.
-- La revisión reutiliza seis filas sean cuales sean los pasos grabados.
function UI.recording(p,actions,spellName)
    local live,review=panel(p),panel(p)
    local count=label(live,24,24,417,"GameFontNormalLarge")
    local latest=label(live,24,56,598)
    label(live,24,84,598,"GameFontHighlightSmall"):SetText("El primer lanzamiento confirmado marca el cero. Pulsa Detener al terminar.")
    button(live,436,19,165,"Detener",function() actions.stopRecording() end,"primary")

    local title=label(review,24,22,596,"GameFontNormalLarge")
    local reason=label(review,24,45,604,"GameFontHighlightSmall")
    local warning=label(review,24,61,604,"GameFontHighlightSmall")
    fill(review,24,80,602,28,.17,.16,.26)
    label(review,32,87,60):SetText("Paso")
    label(review,96,87,297):SetText("Habilidad")
    label(review,404,87,105):SetText("Tiempo")
    label(review,512,87,112):SetText("Intervalo")
    local rows={}
    for i=1,6 do
        local y=119+(i-1)*27
        rows[i]={label(review,32,y,60),label(review,96,y,301),
            label(review,404,y,104),label(review,512,y,112)}
    end
    local prev=button(review,205,284,60,"<",function() actions.recordPage(-1) end)
    local page=label(review,266,290,118)
    page:SetJustifyH("CENTER")
    local nextPage=button(review,385,284,60,">",function() actions.recordPage(1) end)
    label(review,26,325,590):SetText("Nombre del opener")
    local name=input(review,349,38)
    local message=label(review,24,390,602,"GameFontHighlightSmall")
    local save=button(review,316,420,310,"Guardar y practicar",actions.saveRecording,"primary")
    button(review,24,427,140,"Descartar",actions.discardRecording,"link")
    local self={name=name,message=message}
    function self:draw(r)
        local n=#r.steps
        local steps=n==1 and "1 paso" or n.." pasos"
        live:SetShown(r.casts~=nil)
        review:SetShown(not r.casts)
        if r.casts then
            count:SetText(n==0 and "Listo para grabar" or "Grabando   ·   "..steps)
            latest:SetText(n==0 and "Lanza tu primera habilidad en el muñeco."
                or string.format("%.3f s   ·   %s",r.steps[n].time/1000,spellName(r.steps[n].spellID)))
            return 121
        end
        title:SetText("Revisar opener   ·   "..steps)
        reason:SetText(r.reason or "")
        warning:SetText(r.incomplete and "|cffffbb66Captura incompleta. Se omitieron acciones ocultas o sin confirmar.|r"
            or (n==0 and "No se registraron lanzamientos." or "Tiempos desde el primer lanzamiento confirmado."))
        local pages=math.max(1,math.ceil(n/#rows))
        r.page=math.max(1,math.min(pages,r.page))
        for i,row in ipairs(rows) do
            local index=(r.page-1)*#rows+i
            local step=r.steps[index]
            for _,cell in ipairs(row) do cell:SetShown(step~=nil) end
            if step then
                row[1]:SetText(index)
                row[2]:SetText(spellName(step.spellID))
                row[3]:SetText(string.format("%.3f s",step.time/1000))
                row[4]:SetText(index==1 and "—" or string.format("+%.3f s",(step.time-r.steps[index-1].time)/1000))
            end
        end
        page:SetText(r.page.." / "..pages)
        prev:SetEnabled(r.page>1)
        nextPage:SetEnabled(r.page<pages)
        local combat=InCombatLockdown()
        save:SetEnabled(n>0 and not combat)
        message:SetText(n==0 and "No hay pasos para guardar. Descarta y vuelve a grabar."
            or combat and "Sal de combate para guardar la grabación."
            or "Se guardará como una rotación nueva. Después podrás elegir el modo.")
        return 480
    end
    return self
end

function UI.form(p,submit,cancel)
    local title=label(p,26,26,596,"GameFontNormalLarge")
    local prompt=label(p,26,82,596)
    local name=input(p,109,38)
    local lr=label(p,26,162,595)
    lr:SetText("Código LR1")
    local code=input(p,188,65537)
    local message=label(p,26,236,600,"GameFontHighlightSmall")
    local save=button(p,320,280,300,"Importar",submit,"primary")
    button(p,25,287,156,"Cancelar",cancel,"link")
    local self={name=name,code=code,message=message}
    local titles={import="Importar rotación",rename="Renombrar rotación",delete="Borrar rotación"}
    local actions={import="Importar",rename="Guardar nombre",delete="Confirmar borrado"}
    function self:open(kind,item)
        self.kind,self.item=kind,item
        title:SetText(titles[kind])
        save:SetText(actions[kind])
        prompt:SetText(kind=="delete" and ("¿Borrar «"..item.name.."» y todos sus intentos?")
            or kind=="import" and "Nombre de la rotación (opcional)" or "Nuevo nombre")
        name:SetShown(kind~="delete")
        name:SetText(kind=="rename" and item.name or kind=="import" and self.draftName or "")
        lr:SetShown(kind=="import")
        code:SetShown(kind=="import")
        code:SetText(kind=="import" and self.draftCode or "")
        message:SetText(kind=="delete" and "Esta acción no se puede deshacer." or "")
    end
    function self:saveDraft()
        if self.kind=="import" then self.draftName,self.draftCode=name:GetText(),code:GetText() end
    end
    function self:clear()
        name:ClearFocus()
        code:ClearFocus()
        name:SetText("")
        code:SetText("")
        self.item=nil
    end
    name:SetScript("OnEnterPressed",function()
        if self.kind=="import" then code:SetFocus() else submit() end
    end)
    code:SetScript("OnEnterPressed",submit)
    return self
end

local function slider(p,x,y,onChange)
    local s=CreateFrame("Slider",nil,p)
    s:EnableMouse(true)
    s:SetPoint("TOPLEFT",x,-y)
    s:SetSize(168,22)
    s:SetOrientation("HORIZONTAL")
    s:SetMinMaxValues(1,5)
    s:SetValueStep(1)
    s:SetObeyStepOnDrag(true)
    fill(s,0,9,168,4,.37,.31,.52)
    local thumb=s:CreateTexture(nil,"ARTWORK")
    thumb:SetSize(14,18)
    thumb:SetColorTexture(.8,.68,1,1)
    s:SetThumbTexture(thumb)
    s:SetScript("OnValueChanged",function(_,v) onChange(math.floor(v+.5)) end)
    return s
end

local function check(p,x,y,text,fn)
    local b=CreateFrame("CheckButton",nil,p,"UICheckButtonTemplate")
    b:SetPoint("TOPLEFT",x,-y)
    b:SetSize(26,26)
    label(p,x+35,y+6,250):SetText(text)
    b:SetHitRectInsets(0,-230,0,0)
    b:SetScript("OnClick",function(self) fn(self:GetChecked() and true or false) end)
    return b
end

-- El editor solo lee los nombres al verlos o buscarlos. Reutiliza seis filas y trabaja
-- sobre una copia para que Cancelar o un inicio automático descarte el borrador.
function UI.filters(p,actions,groups,spellName)
    local self={}
    local categories={{nil,"Sin categoría"},{"defensive","Defensivo"},{"interrupt","Interrupción"},
        {"potion","Poción"},{"trinket","Abalorio"}}
    local choices={{nil,"Según filtro"},{true,"Incluir"},{false,"Excluir"}}
    local checks,rows={},{}
    local accents={["Á"]="a",["á"]="a",["É"]="e",["é"]="e",["Í"]="i",["í"]="i",
        ["Ó"]="o",["ó"]="o",["Ú"]="u",["ú"]="u",["Ü"]="u",["ü"]="u",["Ñ"]="ñ"}
    local function normalize(s)
        return (s:lower():gsub("\195[\128-\191]",accents))
    end
    local function identify(skill)
        if not skill.name then
            skill.name=spellName(skill.id)
            skill.search=normalize(skill.name)
        end
        return skill.name
    end
    local function caption(items,value)
        for _,item in ipairs(items) do if item[1]==value then return item[2] end end
        return items[1][2]
    end
    label(p,24,16,293,"GameFontNormalLarge"):SetText("Filtros avanzados")
    local count=label(p,320,18,305,"GameFontNormal")
    count:SetJustifyH("RIGHT")
    label(p,25,53,60):SetText("Base")
    local bases={}
    for i,name in ipairs(groups) do bases[i]={i,name} end
    local base=dropdown(p,79,46,213,bases,function(value)
        if self.rules then self.filter=value self:refresh() end
    end)
    label(p,316,53,117):SetText("Nombre o ID")
    local search=input(p,46,64)
    search:ClearAllPoints()
    search:SetPoint("TOPLEFT",431,-46)
    search:SetWidth(185)
    label(p,24,89,600,"GameFontNormal"):SetText("Excluir categorías")
    for i,name in ipairs({"Defensivos","Interrupciones","Pociones","Abalorios"}) do
        local key=categories[i+1][1]
        local b=check(p,21+(i-1)*154,108,name,function(checked)
            if not self.rules then return end
            self.rules.excluded[key]=checked or nil
            self:refresh()
        end)
        b:SetHitRectInsets(0,-120,0,0)
        checks[key]=b
    end
    label(p,25,144,603,"GameFontHighlightSmall"):SetText("Incluir y Excluir se aplican a todas las apariciones y tienen prioridad sobre la base y la categoría.")
    fill(p,22,168,606,24,.17,.16,.26)
    label(p,29,173,201,"GameFontNormalSmall"):SetText("Habilidad e ID")
    label(p,237,173,65,"GameFontNormalSmall"):SetText("Pasos")
    label(p,308,173,140,"GameFontNormalSmall"):SetText("Categoría")
    label(p,477,173,142,"GameFontNormalSmall"):SetText("Selección")
    for i=1,6 do
        local y=198+(i-1)*34
        local row={}
        row.name=label(p,27,y,201)
        row.id=label(p,27,y+14,201,"GameFontHighlightSmall")
        row.count=label(p,238,y+6,63)
        -- La rueda puede cambiar las filas mientras el menú permanece abierto.
        local function target() return row.skill end
        row.category=dropdown(p,303,y,160,categories,function(value,skill)
            if skill and self.byID and self.byID[skill.id]==skill then
                self.rules.categories[skill.id]=value
                self:refresh()
            end
        end,target)
        row.choice=dropdown(p,473,y,151,choices,function(value,skill)
            if skill and self.byID and self.byID[skill.id]==skill then
                self.rules.spells[skill.id]=value
                self:refresh()
            end
        end,target)
        rows[i]=row
    end
    local saved={}
    local recover=dropdown(p,23,406,178,saved,function(item)
        if not self.rules then return end
        local rules=LR.restoreSelection(self.steps,item.filter,item.key,self.rules.categories)
        if rules then
            self.rules,self.filter=rules,item.filter
            self:refresh()
        end
    end)
    recover:SetText("Selecciones previas")
    local previous=button(p,212,406,60,"<",function() self:scroll(-1) end)
    local pages=label(p,275,412,100)
    pages:SetJustifyH("CENTER")
    local following=button(p,378,406,60,">",function() self:scroll(1) end)
    local empty=label(p,28,215,590)
    empty:SetText("No hay habilidades con ese nombre o ID.")
    button(p,22,453,105,"Cancelar",actions.cancelFilters,"link")
    button(p,139,453,220,"Restaurar todos los pasos",function()
        self.filter=4
        self.rules.excluded,self.rules.spells={},{}
        self:refresh()
    end)
    local apply=button(p,380,446,244,"Aplicar filtros",function()
        actions.applyFilters(self.filter,self.rules)
    end,"primary")
    function self:scroll(by)
        if not self.rules then return end
        local total=math.max(1,math.ceil(#self.matches/#rows))
        self.page=math.max(1,math.min(total,self.page+by))
        pages:SetText(self.page.." / "..total)
        previous:SetEnabled(self.page>1)
        following:SetEnabled(self.page<total)
        empty:SetShown(#self.matches==0)
        for i,row in ipairs(rows) do
            local skill=self.matches[(self.page-1)*#rows+i]
            row.skill=skill
            row.category:SetShown(skill~=nil)
            row.choice:SetShown(skill~=nil)
            row.name:SetText(skill and identify(skill) or "")
            row.id:SetText(skill and ("ID "..skill.id) or "")
            row.count:SetText(skill and (skill.kept.."/"..skill.count) or "")
            if skill then
                row.category:SetText(caption(categories,self.rules.categories[skill.id]))
                row.choice:SetText(caption(choices,self.rules.spells[skill.id]))
            end
        end
    end
    function self:refresh()
        base:SetText(groups[self.filter])
        for key,b in pairs(checks) do b:SetChecked(self.rules.excluded[key] or false) end
        local n=0
        for _,skill in ipairs(self.skills) do skill.kept=0 end
        for _,step in ipairs(self.steps) do
            if LR.includeStep(step,self.filter,self.rules) then
                local skill=self.byID[step.spellID]
                skill.kept=skill.kept+1
                n=n+1
            end
        end
        count:SetText(n==0 and "Sin pasos. Incluye alguna habilidad." or (n.." de "..#self.steps.." pasos"))
        apply:SetEnabled(n>0)
        self:scroll(0)
    end
    search:SetScript("OnTextChanged",function(field)
        if not self.rules then return end
        local query=normalize(field:GetText())
        local byID=query:match("^%d+$")
        local matches={}
        for _,skill in ipairs(self.skills) do
            if not byID and query~="" then identify(skill) end
            if query=="" or (byID and tostring(skill.id):find(query,1,true))
                or (not byID and skill.search:find(query,1,true)) then
                matches[#matches+1]=skill
            end
        end
        self.matches,self.page=matches,1
        self:scroll(0)
    end)
    function self:clear()
        self.steps,self.rules,self.matches,self.skills,self.byID=nil,nil,nil,nil,nil
        for i=#saved,1,-1 do saved[i]=nil end
        for _,row in ipairs(rows) do row.skill=nil end
        search:ClearFocus()
        search:SetText("")
    end
    function self:open(steps,profile)
        self.steps,self.filter,self.rules=steps,profile.filter,LR.filterDraft(profile.rules)
        -- Incluir las vistas básicas anteriores, incluso si hay exclusiones activas.
        for key,h in pairs(profile.history) do
            local baseID,mask=key:match("^"..profile.mode.."([1-4]):([0-9a-f]+)$")
            if not baseID then baseID,mask=key:match("^"..profile.mode.."([1-4])$"),"" end
            if baseID and (h.selection or #LR.attempts(h)>0) then
                local filter=tonumber(baseID)
                local text=groups[filter]..(h.selection and (" · Selección "..h.selection) or "")
                saved[#saved+1]={{filter=filter,key=mask,order=h.selection or 0},text}
            end
        end
        table.sort(saved,function(a,b)
            if a[1].order~=b[1].order then return a[1].order>b[1].order end
            return a[1].filter<b[1].filter
        end)
        recover:SetEnabled(#saved>0)
        self.skills,self.byID=LR.listSkills(steps)
        self.matches,self.page=self.skills,1
        self:refresh()
    end
    return self
end

function UI.pacing(p,actions)
    local self={}
    label(p,25,22,598,"GameFontNormalLarge"):SetText("Ritmo y errores")
    label(p,25,74,201):SetText("Velocidad de práctica")
    local items={}
    for i,value in ipairs({50,75,90,100,125}) do items[i]={value,LR.speedLabel(value)} end
    local picker=dropdown(p,402,67,222,items,function(value) self:choose(value) end)
    label(p,25,109,600,"GameFontHighlightSmall"):SetText("El ritmo cambia los avisos y los tiempos de referencia. Los tiempos de reutilización de WoW siguen igual.")
    local retry=check(p,24,148,"Reiniciar al equivocarme",function() end)
    label(p,25,184,600,"GameFontHighlightSmall"):SetText("Si lanzas otra habilidad, se guarda el parcial y vuelves al primer paso elegido con la misma preparación.")
    label(p,25,209,600,"GameFontHighlightSmall"):SetText("Los saltos, las omisiones y los desfases no reinician el intento.")
    label(p,25,254,600,"GameFontNormal"):SetText("El inicio automático en combate sigue al 100 % y sin reinicios.")
    button(p,25,302,140,"Cancelar",actions.cancelPacing,"link")
    button(p,320,295,304,"Aplicar ritmo",function()
        actions.applyPacing(self.speed,retry:GetChecked() and true or false)
    end,"primary")
    function self:choose(value)
        self.speed=value
        picker:SetText(LR.speedLabel(value))
    end
    function self:open(speed,restart)
        self:choose(speed)
        retry:SetChecked(restart)
    end
    return self
end

local lengths={{0,"Rotación completa"},{30,"Primeros 30 s"},{60,"Primeros 60 s"},
    {90,"Primeros 90 s"},{-1,"Personalizado"}}
function UI.section(p,actions)
    local self={}
    label(p,25,22,598,"GameFontNormalLarge"):SetText("Tramo de práctica")
    label(p,25,74,201):SetText("Duración")
    local picker=dropdown(p,300,67,324,lengths,function(value) self:choose(value) end)
    local hint=label(p,25,112,604,"GameFontHighlightSmall")
    local custom=panel(p)
    local function seconds(x,caption)
        label(custom,x,156,135):SetText(caption)
        local field=input(custom,0,12)
        field:ClearAllPoints()
        field:SetPoint("TOPLEFT",x+132,-148)
        field:SetSize(135,28)
        return field
    end
    local low=seconds(25,"Desde (s)")
    local high=seconds(331,"Hasta (s)")
    local repeatPanel=panel(p)
    local loop=check(repeatPanel,24,202,"Repetir en bucle",function() end)
    label(repeatPanel,25,237,600,"GameFontHighlightSmall"):SetText("En el muñeco, cada vuelta repite el inicio elegido. Pulsa Terminar para parar.")
    self.message=label(p,25,272,600,"GameFontHighlightSmall")
    button(p,25,318,140,"Cancelar",actions.cancelSection,"link")
    local function apply()
        actions.applySection(self.value,low:GetText(),high:GetText(),loop:GetChecked())
    end
    button(p,320,311,304,"Aplicar tramo",apply,"primary")
    low:SetScript("OnEnterPressed",function() high:SetFocus() end)
    high:SetScript("OnEnterPressed",apply)
    function self:clear()
        low:ClearFocus()
        high:ClearFocus()
    end
    function self:choose(value)
        self:clear()
        self.value=value
        for _,option in ipairs(lengths) do
            if option[1]==value then picker:SetText(option[2]) end
        end
        self.message:SetText("")
        custom:SetShown(value==-1)
        repeatPanel:SetShown(value~=0)
        hint:SetText(value==0 and "Practica la rotación completa con el filtro elegido."
            or value==-1 and "En segundos del registro. De 30 a 60 incluye el segundo 30 y excluye el 60."
            or "Incluye el prepull y los primeros "..value.." segundos desde el inicio del combate.")
    end
    function self:open(s,repeatOn)
        low:SetText(s and LR.seconds(s.fromMS) or "0")
        high:SetText(s and LR.seconds(s.toMS) or "30")
        loop:SetChecked(repeatOn and true or false)
        self:choose(s and (s.preset or -1) or 0)
    end
    return self
end

-- El portapapeles lo maneja el jugador. El campo solo contiene datos LR1.
function UI.export(p,back)
    local title=label(p,25,24,598,"GameFontNormalLarge")
    local summary=label(p,25,58,600)
    label(p,25,86,600,"GameFontHighlightSmall"):SetText("Secuencia completa con tiempos, habilidades, objetivos y grupos. Se ignoran los filtros.")
    label(p,25,107,600,"GameFontHighlightSmall"):SetText("Se excluyen nombre, historial, atajos y ajustes personales.")
    local origin=label(p,25,141,600,"GameFontNormal")
    label(p,25,166,600,"GameFontHighlightSmall"):SetText("Sin identificadores de informe, combate ni jugador de Warcraft Logs.")
    local size=label(p,25,209,600,"GameFontNormal")
    local field=input(p,234,65536)
    label(p,25,275,600,"GameFontHighlightSmall"):SetText("Usa el atajo de copiar y pega el código en Importar rotación del otro personaje.")
    local value
    local function selectAll()
        if not value or InCombatLockdown() then return end
        field:SetFocus()
        field:HighlightText()
    end
    button(p,25,313,155,"Volver",back,"link")
    button(p,326,306,300,"Seleccionar código",selectAll,"primary")
    field:SetScript("OnTextChanged",function(self,byUser)
        if byUser and value then self:SetText(value) self:HighlightText() end
    end)
    field:SetScript("OnEnterPressed",selectAll)
    local self={}
    function self:open(name,code,r)
        title:SetText("Exportar   ·   "..name)
        local n=r.count
        summary:SetText("Especialización "..r.spec.."   ·   "..(n==1 and "1 paso" or n.." pasos")
            ..string.format("   ·   %.3f s a %.3f s",r.first/1000,r.last/1000))
        value=code
        origin:SetText(r.opener and "Opener grabado en el muñeco" or "Rotación compartida")
        size:SetText("Código LR1   ·   "..#value.." caracteres")
        field:SetText(value)
    end
    function self:clear()
        value=nil
        field:ClearFocus()
        field:SetText("")
        title:SetText("")
    end
    return self
end

function UI.settings(p,actions)
    local self={}
    local sliders,labels,checks={},{},{}
    for i,field in ipairs({"size","opacity","count"}) do
        local key,x=field,28+(i-1)*207
        labels[i]=label(p,x,18,190,"GameFontNormal")
        sliders[i]=slider(p,x,43,function(v)
            if not self.syncing then actions.set(key,key=="opacity" and 6-v or v) end
        end)
    end
    for i,t in ipairs({{"vertical","Orientación vertical"},{"auto","Iniciar al entrar en combate"},
        {"success","Sonido de acierto"},{"error","Sonido de error"}}) do
        local field=t[1]
        checks[field]=check(p,25+(i-1)%2*306,79+math.floor((i-1)/2)*35,t[2],
            function(value) actions.set(field,value) end)
    end
    checks.raidCountdown=check(p,25,149,"Seguir la cuenta atrás de banda",function(value)
        actions.set("raidCountdown",value)
    end)
    label(p,331,155,288,"GameFontHighlightSmall"):SetText("Requiere iniciar al entrar en combate.")
    fill(p,26,187,598,1,.28,.24,.4)
    label(p,26,208,300,"GameFontNormal"):SetText("Vista previa")
    button(p,445,200,175,"Restaurar diseño",actions.restore,"link")
    local sample=CreateFrame("Frame",nil,p)
    self.display=LR.newDisplay(sample,label)
    function self:draw(o,auto,raidCountdown)
        self.syncing=true
        local text=LR.optionText(o)
        for i,v in ipairs({o.size,6-o.opacity,o.count}) do
            labels[i]:SetText(text[i])
            sliders[i]:SetValue(v)
        end
        for key,b in pairs(checks) do
            if key=="auto" then b:SetChecked(auto)
            elseif key=="raidCountdown" then
                b:SetChecked(raidCountdown or false)
                b:SetEnabled(auto)
            else b:SetChecked(o[key]) end
        end
        self.syncing=false
        local w,h=self.display:layout(o)
        local scale=math.min(1,606/w,273/(h+10))
        sample:ClearAllPoints()
        sample:SetSize(w,h+10)
        sample:SetScale(scale)
        sample:SetPoint("TOP",p,"TOP",0,-209/scale)
        sample:SetAlpha(LR.displayAlpha(o))
        self.display.bar:SetValue(.6)
        return math.max(392,math.ceil(233+(h+10)*scale))
    end
    return self
end
