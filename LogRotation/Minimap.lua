local _,LR=...
local default=-math.sqrt(.5)

-- Guardar la dirección y calcular el radio con el tamaño actual del minimapa.
function LR.installMinimap(db,open,getAttempt)
    if not Minimap or LR.minimapButton then return end
    local button=CreateFrame("Button","LogRotationMinimapButton",Minimap)
    LR.minimapButton=button
    button:SetSize(31,31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel()+8)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(21,21)
    icon:SetPoint("CENTER",0,0)
    if icon:SetTexture([[Interface\AddOns\LogRotation\Icon.tga]])==false then
        icon:SetTexture(136106) -- Icono original de la 0.4.1
    end
    local mask=button:CreateMaskTexture()
    mask:SetTexture("Interface/CharacterFrame/TempPortraitAlphaMask")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetTexture("Interface/Minimap/MiniMap-TrackingBorder")
    border:SetSize(53,53)
    border:SetPoint("TOPLEFT")

    local function position()
        -- Si un agrupador ya lo ha movido, conservar el anclaje de su barra.
        if button:GetParent()~=Minimap then return end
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
        button:SetPoint("CENTER",Minimap,"CENTER",x/length*(Minimap:GetWidth()/2+4),
            y/length*(Minimap:GetHeight()/2+4))
    end
    local function drag()
        local cx,cy=Minimap:GetCenter()
        if not cx or not cy then return end
        local x,y=GetCursorPosition()
        local scale=Minimap:GetEffectiveScale()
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
        local attempt,recording=getAttempt()
        GameTooltip:AddLine(recording and "Clic izquierdo para volver al opener"
            or attempt and "Clic izquierdo para volver al intento"
            or "Clic izquierdo para abrir o cerrar Entrenar",1,1,1)
        GameTooltip:AddLine("Clic derecho para ver el menú",1,1,1)
        GameTooltip:AddLine("Arrastra para mover el botón",.75,.75,.75)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",hideTooltip)
    local function menu(_,root)
        root:CreateTitle("LogRotation")
        local attempt,recording=getAttempt()
        if recording then
            root:CreateButton("Volver al opener",function() open("resume") end)
            if recording.casts then
                root:CreateButton("Detener grabación",function()
                    local _,active=getAttempt()
                    if active==recording then open("finish") end
                end)
            end
        elseif attempt then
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
    Minimap:HookScript("OnSizeChanged",position)
    button:RegisterEvent("PLAYER_ENTERING_WORLD")
    button:SetScript("OnEvent",position)
    function LR.resetMinimap()
        if button:GetParent()~=Minimap then return "grouped" end
        db.minimap=nil
        position()
        button:Show()
    end
    position()
end
