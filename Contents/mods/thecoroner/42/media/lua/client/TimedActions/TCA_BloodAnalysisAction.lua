require "TimedActions/ISBaseTimedAction";
require "TCA_Blood";

TCA_BloodAnalysisAction = ISBaseTimedAction:derive("TCA_BloodAnalysisAction");

function TCA_BloodAnalysisAction:isValid()
    local square = getCell():getGridSquare(self.mx, self.my, self.mz);
    if not TCA.Blood.findMicroscope(square) then
        return false;
    end
    if TCA.isTooDark(self.character) then
        TCA.warnTooDark(self);
        return false;
    end
    if self.ui then
        return true;
    end
    return self.character:getInventory():getItemWithID(self.itemId) ~= nil;
end

function TCA_BloodAnalysisAction:waitToStart()
    self.character:faceLocation(self.mx, self.my);
    return self.character:shouldBeTurning();
end

function TCA_BloodAnalysisAction:update()
    self.character:faceLocation(self.mx, self.my);
    self.character:setMetabolicTarget(Metabolics.LightWork);
    if self.ui and self.ui.finished then
        self:forceComplete();
    end
end

function TCA_BloodAnalysisAction:start()
    self:setActionAnim("Loot");
    self:setAnimVariable("LootPosition", "Mid");
    self.ui = TCA_BloodUI.open(self.character, self.itemId, self.isSmear, getCell():getGridSquare(self.mx, self.my, self.mz));
end

function TCA_BloodAnalysisAction:closeUI()
    if self.ui then
        self.ui:closeSilently();
        self.ui = nil;
    end
end

function TCA_BloodAnalysisAction:stop()
    self:closeUI();
    ISBaseTimedAction.stop(self);
end

function TCA_BloodAnalysisAction:perform()
    self:closeUI();
    ISBaseTimedAction.perform(self);
end

function TCA_BloodAnalysisAction:new(character, square, item)
    local o = ISBaseTimedAction.new(self, character);
    o.character = character;
    o.mx = square:getX();
    o.my = square:getY();
    o.mz = square:getZ();
    o.itemId = item:getID();
    o.isSmear = item:getFullType() == TCA.Blood.SMEAR_ITEM;
    o.maxTime = -1;
    o.stopOnWalk = true;
    o.stopOnRun = true;
    o.stopOnAim = true;
    return o;
end
