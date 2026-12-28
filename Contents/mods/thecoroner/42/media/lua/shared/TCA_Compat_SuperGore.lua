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

X.KINDS = { "limbMissing", "amputationOpen", "headMissing", "neckSevered" };
X.DETECT = { limbMissing = 1, amputationOpen = 1, headMissing = 1, neckSevered = 1 };
X.ITEM_CUTS = {
    ["ZombieDismemberment.ZD_ForeArm_L"] = { "ZD_L", "ForeArm" },
    ["ZombieDismemberment.ZD_ForeArm_R"] = { "ZD_R", "ForeArm" },
    ["ZombieDismemberment.ZD_UpperArm_L"] = { "ZD_L", "UpperArm" },
    ["ZombieDismemberment.ZD_UpperArm_R"] = { "ZD_R", "UpperArm" },
    ["ZombieDismemberment.ZD_Leg_L"] = { "ZD_LegL", "WholeLeg" },
    ["ZombieDismemberment.ZD_Leg_R"] = { "ZD_LegR", "WholeLeg" },
    ["ZombieDismemberment.ZD_Corpse_ForeArm_L"] = { "ZD_L", "ForeArm" },
    ["ZombieDismemberment.ZD_Corpse_ForeArm_R"] = { "ZD_R", "ForeArm" },
    ["ZombieDismemberment.ZD_Corpse_UpperArm_L"] = { "ZD_L", "UpperArm" },
    ["ZombieDismemberment.ZD_Corpse_UpperArm_R"] = { "ZD_R", "UpperArm" },
    ["ZombieDismemberment.ZD_Corpse_Leg_L"] = { "ZD_LegL", "WholeLeg" },
    ["ZombieDismemberment.ZD_Corpse_Leg_R"] = { "ZD_LegR", "WholeLeg" },
};
X.CUTS = {
    { key = "ZD_L", cut = "ForeArm", parts = { "Hand_L", "ForeArm_L" }, stump = "UpperArm_L" },
    { key = "ZD_R", cut = "ForeArm", parts = { "Hand_R", "ForeArm_R" }, stump = "UpperArm_R" },
    { key = "ZD_L", cut = "UpperArm", parts = { "Hand_L", "ForeArm_L", "UpperArm_L" }, stump = "Torso_Upper" },
    { key = "ZD_R", cut = "UpperArm", parts = { "Hand_R", "ForeArm_R", "UpperArm_R" }, stump = "Torso_Upper" },
    { key = "ZD_LegL", cut = "WholeLeg", parts = { "Foot_L", "LowerLeg_L" }, stump = "UpperLeg_L" },
    { key = "ZD_LegR", cut = "WholeLeg", parts = { "Foot_R", "LowerLeg_R" }, stump = "UpperLeg_R" },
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

function X.readCuts(body)
    local md = body:getModData();
    local cuts = { ZD_L = md["ZD_L"], ZD_R = md["ZD_R"], ZD_LegL = md["ZD_LegL"], ZD_LegR = md["ZD_LegR"] };
    local worn = body:getWornItems();
    if not worn then
        return cuts;
    end
    for i = 0, worn:size() - 1 do
        local item = worn:getItemByIndex(i);
        local entry = item and X.ITEM_CUTS[item:getFullType()];
        if entry and cuts[entry[1]] == nil then
            cuts[entry[1]] = entry[2];
        end
    end
    return cuts;
end

function X.isPostMortem(body)
    if TCA.isZombieBody then
        return TCA.isZombieBody(body);
    end
    return body:isZombie();
end

function X.severedParts(body)
    local list = {};
    local post = X.isPostMortem(body);
    local cuts = X.readCuts(body);
    for i = 1, #X.CUTS do
        local entry = X.CUTS[i];
        if cuts[entry.key] == entry.cut then
            table.insert(list, { parts = entry.parts, kind = "limbMissing", stump = entry.stump, stumpKind = "amputationOpen", post = post });
        end
    end
    if X.headMissing(body) then
        table.insert(list, { parts = { "Head" }, kind = "headMissing", stump = "Neck", stumpKind = "neckSevered", post = post });
    end
    return list;
end

TCA.Wounds.registerProvider({
    id = X.MOD_ID,
    isActive = X.isActive,
    keepWornItem = X.keepWornItem,
    headMissing = X.headMissing,
    severedParts = X.severedParts,
    kinds = X.KINDS,
    detect = X.DETECT,
});
