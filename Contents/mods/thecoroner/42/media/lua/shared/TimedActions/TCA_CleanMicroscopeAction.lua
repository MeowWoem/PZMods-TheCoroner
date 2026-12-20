require "TimedActions/ISBaseTimedAction";
require "TCA_Blood";

TCA_CleanMicroscopeAction = ISBaseTimedAction:derive("TCA_CleanMicroscopeAction");

function TCA_CleanMicroscopeAction:getSquare()
    return getCell():getGridSquare(self.mx, self.my, self.mz);
end

function TCA_CleanMicroscopeAction:isValid()
    return TCA.Blood.findMicroscope(self:getSquare()) ~= nil and TCA.Blood.findCleaner(self.character) ~= nil;
end

function TCA_CleanMicroscopeAction:waitToStart()
    self.character:faceLocation(self.mx, self.my);
    return self.character:shouldBeTurning();
end

function TCA_CleanMicroscopeAction:update()
    self.character:faceLocation(self.mx, self.my);
end

function TCA_CleanMicroscopeAction:start()
    self.sound = self.character:playSound("TCA_LensWipe");
    self:setActionAnim("Loot");
    self:setAnimVariable("LootPosition", "Mid");
end

function TCA_CleanMicroscopeAction:endSound()
    if self.sound and self.character:getEmitter():isPlaying(self.sound) then
        self.character:stopOrTriggerSound(self.sound);
    end
    self.sound = nil;
end

function TCA_CleanMicroscopeAction:stop()
    self:endSound();
    ISBaseTimedAction.stop(self);
end

function TCA_CleanMicroscopeAction:perform()
    self:endSound();
    ISBaseTimedAction.perform(self);
end

function TCA_CleanMicroscopeAction:complete()
    TCA.Blood.cleanMicroscope(self.character, self:getSquare());
    return true;
end

function TCA_CleanMicroscopeAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1;
    end
    return 150;
end

function TCA_CleanMicroscopeAction:new(character, mx, my, mz)
    local o = ISBaseTimedAction.new(self, character);
    o.character = character;
    o.mx = mx;
    o.my = my;
    o.mz = mz;
    o.maxTime = o:getDuration();
    o.stopOnWalk = true;
    o.stopOnRun = true;
    return o;
end
