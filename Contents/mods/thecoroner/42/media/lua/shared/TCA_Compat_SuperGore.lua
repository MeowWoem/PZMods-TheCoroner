require "TCA_Wounds";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.SuperGore = TCA.Compat.SuperGore or {};

local X = TCA.Compat.SuperGore;

X.MOD_ID = "Super_Gore_by_mrdocs";
X.PROBE_ITEM = "ZombieDismemberment.ZD_Head";
X.MODULES = { ZombieDismemberment = true, SuperGore = true };
X.HEAD_ITEMS = {
    ["ZombieDismemberment.ZD_Head"] = true,
    ["ZombieDismemberment.ZD_Corpse_Head"] = true,
    ["SuperGore.SG_Stump_Head"] = true,
};

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return ScriptManager.instance:getItem(X.PROBE_ITEM) ~= nil;
end

function X.keepWornItem(item)
    return item ~= nil and X.MODULES[item:getModule()] == true;
end

function X.headMissing(body)
    local md = body:getModData();
    if md["ZD_Head"] == "Decapitated" or md["SGHeadOff"] == true then
        return true;
    end
    local worn = body:getWornItems();
    if not worn then
        return false;
    end
    for i = 0, worn:size() - 1 do
        local item = worn:getItemByIndex(i);
        if item and X.HEAD_ITEMS[item:getFullType()] then
            return true;
        end
    end
    return false;
end

TCA.Wounds.registerProvider({
    id = X.MOD_ID,
    isActive = X.isActive,
    keepWornItem = X.keepWornItem,
    headMissing = X.headMissing,
});
