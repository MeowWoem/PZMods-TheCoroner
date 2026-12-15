require "TCA_Wounds";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.WAFB = TCA.Compat.WAFB or {};

local X = TCA.Compat.WAFB;

X.MOD_ID = "wigsandfakebeards";
X.MENU_KEY = "ContextMenu_CollectHair";
X.WIG_PATTERN = "^Wig_";

function X.isWig(item)
    return string.find(item:getType(), X.WIG_PATTERN) ~= nil;
end

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return ISCorpseHairCutting ~= nil and CorpseHairCuttingUtils ~= nil;
end
