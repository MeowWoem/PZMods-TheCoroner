require "TCA_Wounds";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.WAFB = TCA.Compat.WAFB or {};

local X = TCA.Compat.WAFB;

X.MOD_ID = "wigsandfakebeards";
X.MENU_KEY = "ContextMenu_CollectHair";

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return ISCorpseHairCutting ~= nil and CorpseHairCuttingUtils ~= nil;
end
