require "TCA_Client";
require "TCA_Compat_WAFB";

TCA.Compat.WAFBClient = TCA.Compat.WAFBClient or {};

local XC = TCA.Compat.WAFBClient;

XC.registered = XC.registered or false;

function XC.onCutHairOnTable(playerObj, context, body, item)
    if body and body:getSquare() and luautils.walkAdj(playerObj, body:getSquare(), false) then
        ISTimedActionQueue.add(ISCorpseHairCutting:new(playerObj, body, item));
    end
    if context then
        context:closeAll();
    end
end

function XC.fixMenu(context, option)
    local menu = option.subOption and context:getSubMenu(option.subOption);
    if not menu then
        return;
    end
    for _, entry in ipairs(menu.options) do
        if entry.subOption then
            XC.fixMenu(context, entry);
        elseif entry.onSelect and TCA.isBodyOnTableSurface(entry.param2) then
            entry.onSelect = XC.onCutHairOnTable;
        end
    end
end

function XC.onFillWorldObjectContextMenu(player, context, worldobjects, test)
    if test then
        return;
    end
    local option = context:getOptionFromName(getText(TCA.Compat.WAFB.MENU_KEY));
    if option then
        XC.fixMenu(context, option);
    end
end

function XC.onGameStart()
    if XC.registered or not TCA.Compat.WAFB.isActive() then
        return;
    end
    XC.registered = true;
    Events.OnFillWorldObjectContextMenu.Add(XC.onFillWorldObjectContextMenu);
end

Events.OnGameStart.Add(XC.onGameStart);
