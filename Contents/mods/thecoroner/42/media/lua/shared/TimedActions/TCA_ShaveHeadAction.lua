require "TimedActions/ISBaseTimedAction";
require "TCA_Shared";
require "TCA_Shave";
require "TCA_Cranial";

TCA_ShaveHeadAction = ISBaseTimedAction:derive("TCA_ShaveHeadAction");

function TCA_ShaveHeadAction:isValid()
    local body = TCA.findBodyAt(self.bx, self.by, self.bz);
    if not body or not TCA.Shave.findTool(self.character) or TCA.Cranial.getBlockingClothing(body) then
        return false;
    end
    if TCA.isTooDark(self.character) then
        TCA.warnTooDark(self);
        return false;
    end
    return true;
end

function TCA_ShaveHeadAction:waitToStart()
    self.character:faceLocation(self.bx, self.by);
    return self.character:shouldBeTurning();
end

function TCA_ShaveHeadAction:update()
    self.character:faceLocation(self.bx, self.by);
    self.character:setMetabolicTarget(Metabolics.LightWork);
    if self.tool then
        self.tool:setJobDelta(self:getJobDelta());
    end
end

function TCA_ShaveHeadAction:start()
    local S = TCA.Shave;
    self.tool = S.findTool(self.character);
    if not self.tool then
        return;
    end
    self.tool:setJobType(getText("ContextMenu_TCA_ShaveHead"));
    self.tool:setJobDelta(0.0);
    local body = TCA.findBodyAt(self.bx, self.by, self.bz);
    if body and TCA.isBodyOnFloor(body) then
        self:setActionAnim("Shear");
    else
        self:setActionAnim("Loot");
        self:setAnimVariable("LootPosition", "Mid");
    end
    if S.isClippers(self.tool) then
        self:setOverrideHandModels(S.CLIPPERS_MODEL, nil);
        self.sound = self.character:playSound(S.CLIPPERS_SOUND);
    else
        self:setOverrideHandModels(self.tool, nil);
        self.sound = self.character:playSound(S.RAZOR_SOUND);
    end
end

function TCA_ShaveHeadAction:endEffects()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound);
    end
    self.sound = nil;
    if self.tool then
        self.tool:setJobDelta(0.0);
    end
end

function TCA_ShaveHeadAction:stop()
    self:endEffects();
    ISBaseTimedAction.stop(self);
end

function TCA_ShaveHeadAction:perform()
    self:endEffects();
    ISBaseTimedAction.perform(self);
end

function TCA_ShaveHeadAction:complete()
    local body = TCA.findBodyAt(self.bx, self.by, self.bz);
    if body then
        TCA.Shave.apply(self.character, body);
    end
    return true;
end

function TCA_ShaveHeadAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1;
    end
    local tool = TCA.Shave.findTool(self.character);
    if tool and TCA.Shave.isClippers(tool) then
        return TCA.Shave.CLIPPERS_DURATION;
    end
    return TCA.Shave.RAZOR_DURATION;
end

function TCA_ShaveHeadAction:new(character, bx, by, bz)
    local o = ISBaseTimedAction.new(self, character);
    o.character = character;
    o.bx = bx;
    o.by = by;
    o.bz = bz;
    o.maxTime = o:getDuration();
    o.stopOnWalk = true;
    o.stopOnRun = true;
    return o;
end
