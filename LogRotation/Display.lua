local _,LR=...
local sizes={36,48,60,72,84}
local opacity={100,85,70,55,40}
local defaults={size=3,opacity=1,count=3,vertical=false,success=false,error=false}
local colors={anchor="76e5ac",ontime="76e5ac",early="ffdb59",late="ffab75",wrong="ff7979"}

-- Identificar al muñeco por el ID de criatura, sin depender del idioma ni del
-- tipo de objetivo del paso LR1. Algunos muñecos simulan el nivel de un jefe.
local dummies={
    -- Lunargenta y Dornogal
    [243166]=true,[243167]=true,[243168]=true,[243205]=true,[243206]=true,
    [243207]=true,[243208]=true,[243211]=true,[243214]=true,
    [219250]=true,[225976]=true,[225977]=true,[225978]=true,[225982]=true,
    [225983]=true,[225984]=true,[225985]=true,
    -- Valdrakken y otras zonas de entrenamiento
    [189617]=true,[189632]=true,[194643]=true,[194644]=true,[194648]=true,
    [194649]=true,[197833]=true,[198594]=true,[216458]=true,
    [31144]=true,[31146]=true,[32666]=true,[32667]=true,[46647]=true,[67127]=true,
    [87317]=true,[87318]=true,[87320]=true,[87760]=true,[87761]=true,[87762]=true,
    [88288]=true,[88289]=true,[88314]=true,[88316]=true,[92164]=true,[92165]=true,
    [92166]=true,[113964]=true,[113966]=true,[114832]=true,[126781]=true,
    [131983]=true,[131989]=true,[131992]=true,[144078]=true,[144081]=true,
    [144082]=true,[144085]=true,[144086]=true,[153285]=true,[153292]=true,
}

function LR.isTrainingDummy()
    if C_InstanceEncounter and C_InstanceEncounter.IsEncounterInProgress() then return false end
    local guid=UnitGUID and UnitGUID("target")
    if issecretvalue and issecretvalue(guid) then return false end
    if type(guid)~="string" then return false end
    local id=guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    return id~=nil and dummies[tonumber(id)]==true
end

function LR.displayOptions(saved)
    local opts=type(saved)=="table" and saved or {}
    for key,default in pairs(defaults) do
        local value=opts[key]
        if type(value)~=type(default) or
            (type(value)=="number" and (value<1 or value>5 or value%1~=0)) then
            opts[key]=default
        end
    end
    return opts
end

function LR.feedbackColor(kind,text)
    return "|cff"..colors[kind]..text.."|r"
end

function LR.playCue(opts,wrong)
    if not PlaySound or not SOUNDKIT then return end
    local sound
    if wrong then
        if opts.error then sound=SOUNDKIT.UI_BNET_TOAST end
    elseif opts.success then sound=SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON end
    if sound then PlaySound(sound,"SFX") end
end

local function place(obj,x,y,width)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",x,-y)
    if width then obj:SetWidth(width) end
end

-- El objetivo procede del paso LR1, incluso si se repite el mismo hechizo.
local targets={
    B={"JEFE",1,.8,.29},
    A={"ADD",.35,.76,1},
    F={"Aliado"},S={"Propio"},X={""},
}

-- Entrenar, Ajustes y el intento comparten las señales de cada habilidad.
function LR.newCard(parent,label,index,compact)
    local slot=CreateFrame("Frame",nil,parent)
    local icon=slot:CreateTexture(nil,"ARTWORK")
    icon:SetTexCoord(.07,.93,.07,.93)
    local edge=slot:CreateTexture(nil,"BACKGROUND")
    local thickness=index==1 and 3 or 2
    edge:SetPoint("TOPLEFT",icon,"TOPLEFT",-thickness,thickness)
    edge:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",thickness,-thickness)
    local target=label(slot,0,0,100,"GameFontNormalLarge")
    target:SetJustifyH("CENTER")
    local divider
    if index>1 then
        divider=slot:CreateTexture(nil,"ARTWORK")
        divider:Hide()
    end
    return {slot=slot,icon=icon,edge=edge,target=target,current=index==1,divider=divider,
        key=label(slot,0,0,100,compact and "GameFontNormal" or "GameFontNormalLarge"),
        name=label(slot,0,0,100,compact and "GameFontHighlightSmall" or "GameFontHighlight"),
        detail=label(slot,0,0,100,"GameFontHighlightSmall")}
end

function LR.setCardTarget(card,kind,previous)
    local style=targets[kind] or targets.X
    local changed=(previous=="B" and kind=="A") or (previous=="A" and kind=="B")
    -- El paso anterior puede cambiar aunque se repita el objetivo de esta tarjeta.
    if card.divider then card.divider:SetShown(changed) end
    if card.notice then card.notice:SetShown(changed) end
    if card.style==style then return end
    card.style=style
    card.target:SetText(style[1])
    if style[2] then
        if card.divider then card.divider:SetColorTexture(style[2],style[3],style[4],1) end
        if card.notice then
            card.notice:SetText(kind=="A" and "CAMBIA AL ADD" or "CAMBIA AL JEFE")
            card.notice:SetTextColor(style[2],style[3],style[4])
        end
        card.target:SetTextColor(style[2],style[3],style[4])
        card.edge:SetColorTexture(style[2],style[3],style[4],1)
        card.edge:Show()
    else
        card.target:SetTextColor(.85,.84,.93)
        card.edge:SetColorTexture(.74,.59,1,.95)
        card.edge:SetShown(card.current)
    end
end

function LR.newDisplay(parent,label)
    local display={cards={}}
    for i=1,5 do
        display.cards[i]=LR.newCard(parent,label,i)
    end
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:SetStatusBarTexture("Interface/Buttons/WHITE8X8")
    bar:SetStatusBarColor(.66,.49,1,1)
    bar:SetMinMaxValues(0,1)
    bar:SetHeight(6)
    local bg=bar:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetColorTexture(.19,.17,.27,1)
    display.bar=bar

    function display:layout(options)
        local size,n,vertical=sizes[options.size],options.count,options.vertical
        local width=math.max(500,vertical and 500 or 30+n*math.max(132,size+62))
        local cell=(width-30)/n
        local y=43
        local targetHeight=25
        local rowHeight=size+70+targetHeight
        for i,c in ipairs(self.cards) do
            c.slot:SetShown(i<=n)
            if i<=n then
                local side=i==1 and size or math.floor(size*.76)
                local x=vertical and 16 or 16+(i-1)*cell
                local h=vertical and math.max(45,side)+8 or rowHeight
                c.slot:SetSize(vertical and width-32 or cell,h)
                place(c.slot,x,y)
                c.icon:SetSize(side,side)
                if vertical then
                    if c.divider then
                        place(c.divider,size+8,-5,width-size-44)
                        c.divider:SetHeight(3)
                    end
                    place(c.icon,0,0)
                    place(c.target,size+8,math.floor((math.max(45,side)-18)/2),76)
                    place(c.name,size+92,3,width-size-240)
                    place(c.detail,size+92,23,width-size-240)
                    place(c.key,width-140,7,105)
                    y=y+h
                else
                    local pad=math.floor((cell-side)/2)
                    if c.divider then
                        place(c.divider,-2,0,3)
                        c.divider:SetHeight(targetHeight+size)
                    end
                    place(c.target,0,0,cell-4)
                    place(c.icon,pad,targetHeight+math.floor((size-side)/2))
                    local bottom=targetHeight+size
                    place(c.key,0,bottom+6,cell-4)
                    place(c.name,0,bottom+28,cell-4)
                    place(c.detail,0,bottom+45,cell-4)
                end
                for _,l in ipairs({c.name,c.detail,c.key}) do
                    l:SetJustifyH(vertical and "LEFT" or "CENTER")
                end
            end
        end
        if not vertical then y=y+rowHeight end
        place(bar,16,y,width-32)
        return width,y
    end
    return display
end

function LR.optionText(o)
    return {"Icono: "..sizes[o.size].." px", "Opacidad: "..opacity[o.opacity].."%",
        "Iconos: "..o.count, o.vertical and "Vertical" or "Horizontal",
        "Sonido de acierto: "..(o.success and "sí" or "no"),
        "Sonido de error: "..(o.error and "sí" or "no")}
end
function LR.displayAlpha(o) return opacity[o.opacity]/100 end
