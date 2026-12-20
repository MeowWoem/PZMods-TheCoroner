require "TimedActions/ISBaseTimedAction";
require "TCA_Blood";

TCA_DrawBloodAction = ISBaseTimedAction:derive("TCA_DrawBloodAction");

TCA_DrawBloodAction.MAX_RANGE = 2.0;

function TCA_DrawBloodAction:getBody()
    return TCA.findBodyAt(self.bx, self.by, self.bz);
end

function TCA_DrawBloodAction:isSelf()
    return self.target ~= nil and self.target == self.character;
end

function TCA_DrawBloodAction:isValid()
    if not TCA.Blood.findConsumable(self.character, TCA.Blood.KIT_ITEM) then
        return false;
    end
    if TCA.isTooDark(self.character) then
        TCA.warnTooDark(self);
        return false;
    end
    if self.target then
        return not self.target:isDead() and (self:isSelf() or self.character:DistTo(self.target) <= TCA_DrawBloodAction.MAX_RANGE);
    end
    local body = self:getBody();
    return body ~= nil and TCA.Blood.getDrawBlock(body) == nil;
end

function TCA_DrawBloodAction:faceTarget()
    if self:isSelf() then
        return;
    end
    if self.target then
        self.character:faceThisObject(self.target);
    else
        self.character:faceLocation(self.bx, self.by);
    end
end

function TCA_DrawBloodAction:waitToStart()
    if self:isSelf() then
        return false;
    end
    self:faceTarget();
    return self.character:shouldBeTurning();
end

function TCA_DrawBloodAction:update()
    self:faceTarget();
end

function TCA_DrawBloodAction:start()
    self.sound = self.character:playSound("TCA_BloodDraw");
    if self:isSelf() then
        self:setActionAnim(CharacterActionAnims.Bandage);
        self:setAnimVariable("BandageType", "LeftArm");
        self.character:reportEvent("EventBandage");
    elseif self.target then
        self:setActionAnim("MedicalCheck");
    else
        self:setActionAnim("Loot");
    end
end

function TCA_DrawBloodAction:endSound()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound);
    end
    self.sound = nil;
end

function TCA_DrawBloodAction:stop()
    self:endSound();
    ISBaseTimedAction.stop(self);
end

function TCA_DrawBloodAction:perform()
    self:endSound();
    ISBaseTimedAction.perform(self);
end

function TCA_DrawBloodAction:complete()
    if self.target then
        if self.target:isDead() or not TCA.Blood.takeConsent(self.character, self.target) then
            return false;
        end
        TCA.Blood.drawFromLiving(self.character, self.target, self.seated);
        return true;
    end
    local body = self:getBody();
    if body then
        TCA.Blood.drawFromBody(self.character, body);
    end
    return true;
end

function TCA_DrawBloodAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1;
    end
    return TCA.Blood.DRAW_TIME - self.character:getPerkLevel(Perks.Doctor) * 10;
end

function TCA_DrawBloodAction:new(character, bx, by, bz, target, seated)
    local o = ISBaseTimedAction.new(self, character);
    o.character = character;
    o.bx = bx;
    o.by = by;
    o.bz = bz;
    o.target = target;
    o.seated = seated == true;
    o.maxTime = o:getDuration();
    o.stopOnWalk = true;
    o.stopOnRun = true;
    return o;
end
