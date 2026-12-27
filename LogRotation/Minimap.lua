local _,LR=...
local default=-math.sqrt(.5)

-- Guardar la dirección y calcular el radio con el tamaño actual del minimapa.
function LR.installMinimap(db,open,getAttempt)
    if LR.minimapButton then return end
    local container=MinimapCluster and MinimapCluster.MinimapContainer
    local map=Minimap or (container and container.Minimap)
    if not map then return end
    local button=CreateFrame("Button","LogRotationMinimapButton",map)
    button:SetSize(31,31)
    local function layer(restore)
        local strata=map:GetFrameStrata()
        if strata~="DIALOG" and strata~="HIGH" then strata=restore and "HIGH" or "MEDIUM" end
        button:SetFrameStrata(strata)
        button:SetFrameLevel(map:GetFrameLevel()+8)
    end
    layer()
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(21,21)
    icon:SetPoint("CENTER",0,0)
    local function loadIcon()
        local ok=icon:SetTexture([[Interface\AddOns\LogRotation\Icon.tga]])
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
        GameTooltip:SetText("LogRotation")
        GameTooltip:AddLine(getAttempt() and "Clic izquierdo para volver al intento"
            or "Clic izquierdo para abrir o cerrar Entrenar",1,1,1)
        GameTooltip:AddLine("Clic derecho para ver el menú",1,1,1)
        GameTooltip:AddLine("Arrastra para mover el botón",.75,.75,.75)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",hideTooltip)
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
    button:SetScript("OnClick",function(self,mouse)
        if dragging or moved then return end
        hideTooltip()
        if mouse=="RightButton" then
            MenuUtil.CreateContextMenu(self,menu)
        else
            open("toggle")
        end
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
    function LR.resetMinimap()
        if button:GetParent()~=map then
            if InCombatLockdown() then return "combat" end
            button:ClearAllPoints()
            button:SetParent(map)
        end
        db.minimap=nil
        button:SetSize(31,31)
        button:SetScale(1)
        button:SetAlpha(1)
        icon:SetAlpha(1)
        icon:Show()
        layer(true)
        refresh()
        return loadIcon()
    end
    LR.minimapButton=button
    loadIcon()
    refresh()
end
