require "TCA_Shared";
require "TCA_Compat_WAFB";

TCA = TCA or {};
TCA.Shave = TCA.Shave or {};

local S = TCA.Shave;

S.BALD = "Bald";
S.CLIPPERS_MODEL = "SheepShears_Electric";
S.CLIPPERS_SOUND = "AnimalFoleyShearSheepElectric";
S.CLIPPERS_DURATION = 120;
S.CLIPPERS_USES = 10;
S.RAZOR_SOUND = "ShaveRazor";
S.RAZOR_DURATION = 240;

function S.hasHair(body)
    local visual = body and body:getHumanVisual();
    if not visual then
        return false;
    end
    local model = visual:getHairModel();
    if not model or model == "" or string.lower(model) == string.lower(S.BALD) then
        return false;
    end
    if TCA.Wounds.isHeadMissing(body) then
        return false;
    end
    return not body:isSkeleton();
end

function S.isRazor(item)
    return not item:isBroken() and item:hasTag(ItemTag.RAZOR);
end

function S.isClippers(item)
    return not item:isBroken() and item:hasTag(ItemTag.SHEAR) and item:IsDrainable() and item:getCurrentUsesFloat() > 0;
end

function S.findTool(character)
    local inv = character:getInventory();
    return inv:getFirstEvalRecurse(S.isClippers) or inv:getFirstEvalRecurse(S.isRazor);
end

function S.isOwnSystemActive()
    return not TCA.Compat.WAFB.isActive();
end

function S.getMustShaveText()
    if S.isOwnSystemActive() then
        return getText("Tooltip_TCA_MustShaveHead");
    end
    return getText("Tooltip_TCA_MustShaveHeadWAFB", getText(TCA.Compat.WAFB.MENU_KEY));
end

function S.removeHair(body)
    body:getHumanVisual():setHairModel(S.BALD);
    body:invalidateCorpse();
    body:setInvalidateNextRender(true);
end

function S.apply(character, body)
    if not S.isOwnSystemActive() or not S.hasHair(body) or TCA.Cranial.getBlockingClothing(body) then
        return false;
    end
    local tool = S.findTool(character);
    if not tool then
        return false;
    end
    if S.isClippers(tool) then
        TCA.Autopsy.useCharge(tool, S.CLIPPERS_USES);
    end
    S.removeHair(body);
    if isServer() then
        local args = {};
        args.x = body:getX();
        args.y = body:getY();
        args.z = body:getZ();
        sendServerCommand("TCA", "headShaved", args);
    end
    return true;
end

function S.onHeadShaved(args)
    local body = TCA.findBodyAt(tonumber(args.x), tonumber(args.y), tonumber(args.z));
    if body then
        S.removeHair(body);
    end
end
