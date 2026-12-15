require "TimedActions/TCA_AutopsyAction";
require "TCA_Cranial";

TCA_CranialAction = TCA_AutopsyAction:derive("TCA_CranialAction");

function TCA_CranialAction:isValid()
    if not self.tableObject or not self.tableObject:getSquare() then
        return false;
    end
    local body = TCA.findBodyOnTable(self.tableObject);
    if not body then
        return false;
    end
    local C = TCA.Cranial;
    if C.getBlockingClothing(body) or TCA.Shave.hasHair(body) or C.isBrainTakenElsewhere(body) then
        return false;
    end
    if TCA.isTooDark(self.character) then
        TCA.warnTooDark(self);
        return false;
    end
    if self.ui then
        return true;
    end
    local stage = C.getStage(body);
    return stage ~= "done" and C.hasToolForStage(self.character, stage);
end

function TCA_CranialAction:openUI()
    self.waitingLock = false;
    self.ui = TCA_CranialUI.open(self.character, self.tableObject);
end

function TCA_CranialAction:closeUI()
    if self.ui then
        self.ui:commitProgress();
        self.ui:closeSilently();
        self.ui = nil;
    end
    self:releaseLock();
end
