require "TimedActions/ISBaseTimedAction";
require "TCA_BloodCard";

TCA_BloodCardAction = ISBaseTimedAction:derive("TCA_BloodCardAction");

function TCA_BloodCardAction:isValid()
    if TCA.isTooDark(self.character) then
        TCA.warnTooDark(self);
        return false;
    end
    if self.ui then
        return true;
    end
    return self.character:getInventory():getItemWithID(self.itemId) ~= nil;
end

function TCA_BloodCardAction:update()
    self.character:setMetabolicTarget(Metabolics.LightWork);
    if self.ui and self.ui.finished then
        self:forceComplete();
    end
end

function TCA_BloodCardAction:start()
    self:setActionAnim(CharacterActionAnims.Craft);
    self:setOverrideHandModels(nil, nil);
    self.ui = TCA_BloodCardUI.open(self.character, self.itemId, self.isCard);
end

function TCA_BloodCardAction:closeUI()
    if self.ui then
        self.ui:closeSilently();
        self.ui = nil;
    end
end

function TCA_BloodCardAction:stop()
    self:closeUI();
    ISBaseTimedAction.stop(self);
end

function TCA_BloodCardAction:perform()
    self:closeUI();
    ISBaseTimedAction.perform(self);
end

function TCA_BloodCardAction:new(character, item)
    local o = ISBaseTimedAction.new(self, character);
    o.character = character;
    o.itemId = item:getID();
    o.isCard = item:getFullType() == TCA.BloodCard.CARD_ITEM;
    o.maxTime = -1;
    o.stopOnWalk = true;
    o.stopOnRun = true;
    o.stopOnAim = true;
    return o;
end
