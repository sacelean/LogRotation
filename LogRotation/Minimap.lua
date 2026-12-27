local _,LR=...
local default=-math.sqrt(.5)
local name="LogRotation"
local texture=[[Interface\AddOns\LogRotation\Icon.tga]]

-- Usar el registro compartido si ya está disponible. El agrupador decide
-- el anclaje y la visibilidad de su barra. No crear un segundo botón.
local function registerIcon(db,click,tooltip)
    if not LibStub then return false end
    local icons=LibStub("LibDBIcon-1.0",true)
    local broker=LibStub("LibDataBroker-1.1",true)
    if not broker then return false end
    local launcher=broker:NewDataObject(name,{
        type="launcher",label=name,icon=texture,OnClick=click,OnTooltipShow=tooltip,
    })
    -- Las barras que solo usan LibDataBroker leen el lanzador directamente.
    if not launcher or not Minimap or not icons or not icons.GetMinimapButton
        or icons:IsRegistered(name) then return false end
    -- Traducir la dirección al ángulo que usa LibDBIcon sin migrar los datos.
    local p=db.minimap
    local settings={minimapPos=225}
    if type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" and (p.x~=0 or p.y~=0) then
        settings.minimapPos=math.deg(math.atan2(p.y,p.x))%360
    end
    icons:Register(name,launcher,settings)
    local button=icons:GetMinimapButton(name)
    LR.minimapButton=button
    button:HookScript("OnDragStop",function()
        if button:GetParent()~=Minimap then return end
        local angle=math.rad(settings.minimapPos)
        if type(db.minimap)~="table" then db.minimap={} end
        db.minimap.x,db.minimap.y=math.cos(angle),math.sin(angle)
    end)
    function LR.resetMinimap()
        if button:GetParent()~=Minimap then return "grouped" end
        db.minimap=nil
        settings.minimapPos=225
        icons:Show(name)
        return true
    end
    return true
end

-- Guardar la dirección y calcular el radio con el tamaño actual del minimapa.
function LR.installMinimap(db,open,getAttempt)
    if LR.minimapButton then return end
    local container=MinimapCluster and MinimapCluster.MinimapContainer
    local map=Minimap or (container and container.Minimap)
    if not map then return end
    local function menu(_,root)
        root:CreateTitle("LogRotation")
        local attempt=getAttempt()
        if attempt then
            root:CreateButton("Volver al intento",function() open("resume") end)
            root:CreateButton("Terminar y ver resumen",function()
                if getAttempt()==attempt then open("finish") end
            end)
        else
            root:CreateButton("Entrenar",function() open("setup") end)
            root:CreateButton("Rotaciones",function() open("library") end)
            root:CreateButton("Historial",function() open("history") end)
            root:CreateButton("Ajustes",function() open("design") end)
            root:CreateDivider()
            root:CreateButton("Iniciar test",function() open("test") end)
            root:CreateButton("Cuenta atrás",function() open("pre") end)
        end
    end
    local function click(self,mouse)
        if mouse=="RightButton" then MenuUtil.CreateContextMenu(self,menu)
        elseif mouse=="LeftButton" then open("toggle") end
    end
    local function tooltip(tip)
        tip:SetText(name)
        tip:AddLine(getAttempt() and "Clic izquierdo para volver al intento"
            or "Clic izquierdo para abrir o cerrar Entrenar",1,1,1)
        tip:AddLine("Clic derecho para ver el menú",1,1,1)
    end
    if registerIcon(db,click,tooltip) then return end

    local button=CreateFrame("Button","LogRotationMinimapButton",map)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(21,21)
    icon:SetPoint("CENTER",0,0)
    local function loadIcon()
        local ok=icon:SetTexture(texture)
        if ok==false then icon:SetTexture(134400) end
        return ok~=false
    end
    local mask=button:CreateMaskTexture()
    if mask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMask")~=false then
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetTexture("Interface/Minimap/MiniMap-TrackingBorder")
    border:SetSize(53,53)
    border:SetPoint("TOPLEFT")

    local function position()
        local p=db.minimap
        local x,y=default,default
        if type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" then
            x,y=p.x,p.y
        end
        local length=math.sqrt(x*x+y*y)
        if length==0 then x,y,length=default,default,1 end
        if GetMinimapShape and GetMinimapShape()=="SQUARE" then
            length=math.max(math.abs(x),math.abs(y))
        end
        button:ClearAllPoints()
        button:SetPoint("CENTER",map,"CENTER",x/length*(map:GetWidth()/2+4),
            y/length*(map:GetHeight()/2+4))
    end
    local function drag()
        local cx,cy=map:GetCenter()
        if not cx or not cy then return end
        local x,y=GetCursorPosition()
        local scale=map:GetEffectiveScale()
        local dx,dy=x/scale-cx,y/scale-cy
        if dx*dx+dy*dy<1 then return end
        if type(db.minimap)~="table" then db.minimap={} end
        db.minimap.x,db.minimap.y=dx,dy
        position()
    end
    local function hideTooltip()
        if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    end
    local dragging,moved=false,false
    button:SetScript("OnMouseDown",function() moved=false end)
    local function stopDrag()
        dragging=false
        button:SetScript("OnUpdate",nil)
    end
    button:SetScript("OnDragStart",function()
        hideTooltip()
        dragging,moved=true,true
        button:SetScript("OnUpdate",drag)
    end)
    button:SetScript("OnDragStop",stopDrag)
    button:SetScript("OnHide",function() stopDrag() hideTooltip() end)
    button:SetScript("OnEnter",function()
        if dragging then return end
        GameTooltip:SetOwner(button,"ANCHOR_LEFT")
        tooltip(GameTooltip)
        GameTooltip:AddLine("Arrastra para mover el botón",.75,.75,.75)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",hideTooltip)
    button:SetScript("OnClick",function(self,mouse)
        if dragging or moved then return end
        hideTooltip()
        click(self,mouse)
    end)
    -- No cambiar el anclaje si un gestor ha trasladado el botón a su propio panel.
    map:HookScript("OnSizeChanged",function()
        if button:GetParent()==map then position() end
    end)
    button:RegisterEvent("PLAYER_ENTERING_WORLD")
    local function refresh()
        position()
        button:Show()
    end
    button:SetScript("OnEvent",function()
        if button:GetParent()==map then refresh() end
    end)
    -- La carga y la recuperación manual usan la misma capa y visibilidad.
    -- Solo el comando explícito borra la dirección elegida por el jugador.
    function LR.refreshMinimap()
        if button:GetParent()~=map or dragging then return end
        button:SetSize(31,31)
        button:SetScale(1)
        button:SetAlpha(1)
        icon:SetAlpha(1)
        icon:Show()
        button:SetFrameStrata(map:GetFrameStrata()=="DIALOG" and "DIALOG" or "HIGH")
        button:SetFrameLevel(map:GetFrameLevel()+8)
        refresh()
        return loadIcon()
    end
    function LR.resetMinimap()
        if button:GetParent()~=map then
            if InCombatLockdown() then return "combat" end
            button:ClearAllPoints()
            button:SetParent(map)
        end
        db.minimap=nil
        return LR.refreshMinimap()
    end
    LR.minimapButton=button
    LR.refreshMinimap()
end
