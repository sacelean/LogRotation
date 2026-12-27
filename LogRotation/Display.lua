local _,LR=...
local sizes={36,48,60,72,84}
local opacity={100,85,70,55,40}
local defaults={size=3,opacity=1,count=3,vertical=false,success=false,error=false}
local colors={anchor="76e5ac",ontime="76e5ac",early="ffdb59",late="ffab75",wrong="ff7979"}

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

-- El editor y el intento comparten las mismas tarjetas y medidas.
function LR.newDisplay(parent,label)
    local display={cards={}}
    for i=1,5 do
        local slot=CreateFrame("Frame",nil,parent)
        local icon=slot:CreateTexture(nil,"ARTWORK")
        icon:SetTexCoord(.07,.93,.07,.93)
        local edge=slot:CreateTexture(nil,"BACKGROUND")
        edge:SetPoint("TOPLEFT",icon,"TOPLEFT",-2,2)
        edge:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",2,-2)
        edge:SetColorTexture(.74,.59,1,.95)
        local card={slot=slot,icon=icon,edge=edge,
            key=label(slot,0,0,100,"GameFontNormalLarge"),
            name=label(slot,0,0,100,"GameFontHighlight"),
            detail=label(slot,0,0,100,"GameFontHighlightSmall")}
        display.cards[i]=card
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
        for i,c in ipairs(self.cards) do
            c.slot:SetShown(i<=n)
            if i<=n then
                local side=i==1 and size or math.floor(size*.76)
                local x=vertical and 16 or 16+(i-1)*cell
                local h=vertical and math.max(45,side)+8 or size+70
                c.slot:SetSize(vertical and width-32 or cell,h)
                place(c.slot,x,y)
                c.icon:SetSize(side,side)
                c.edge:SetShown(i==1)
                if vertical then
                    place(c.icon,0,0)
                    place(c.name,size+12,3,width-size-160)
                    place(c.detail,size+12,23,width-size-160)
                    place(c.key,width-140,7,105)
                    y=y+h
                else
                    local pad=math.floor((cell-side)/2)
                    place(c.icon,pad,math.floor((size-side)/2))
                    place(c.key,0,size+5,cell-4)
                    place(c.name,0,size+28,cell-4)
                    place(c.detail,0,size+45,cell-4)
                end
                for _,l in ipairs({c.name,c.detail,c.key}) do
                    l:SetJustifyH(vertical and "LEFT" or "CENTER")
                end
            end
        end
        if not vertical then y=y+size+70 end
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
