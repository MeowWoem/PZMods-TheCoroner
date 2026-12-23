require "TCA_Wounds";
require "TCA_Blood";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.Crossed = TCA.Compat.Crossed or {};

local X = TCA.Compat.Crossed;

X.MOD_ID = "Crossed";
X.KEY_LAST_MS = "TCA_CrossedLastMs";
X.KEY_VICTIM = "CrossedVictimSkin";
X.pending = X.pending or {};
X.shots = X.shots or {};

X.FRESH_MS = 3000;
X.SAME_SHOT_MS = 50;
X.ATTACK_RANGE = 3;
X.DURATION = 1;
X.GRAVITY = 5.0010414;
X.FALL_HEIGHT = 1.5;

X.BLEEDING_HITS = { firearm = true, blade = true, axe = true, spear = true };
X.BRAWL_REACTIONS = { CXBrawl = true, HeadLeft = true, HeadRight = true };
X.VICTIM_CAUSES = {
    { cause = "blade", weight = 40 },
    { cause = "blunt", weight = 35 },
    { cause = "firearm", weight = 20 },
    { cause = "fall", weight = 5 },
};

X.KINDS = { "bruise", "exsanguination" };
X.MIN_LEVEL = { exsanguination = 3 };
X.DETECT = { bruise = 0.6, exsanguination = 0.6 };
X.CAUSES = { "hemorrhage" };
X.LETHAL_WOUNDS = { { kind = "exsanguination", cause = "hemorrhage" } };

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return type(CrossedCore) == "table" and type(CrossedCore.isNPCBody) == "function";
end

function X.isVictim(target)
    if target:getModData()[X.KEY_VICTIM] == nil then
        return false;
    end
    if instanceof(target, "IsoDeadBody") then
        return true;
    end
    return instanceof(target, "IsoZombie") and target:isReanimatedForGrappleOnly();
end

function X.isHuman(target)
    return X.pending[target] ~= nil or X.isVictim(target);
end

function X.infection(target)
    local result = {};
    result.infected = X.pending[target] ~= nil;
    if result.infected then
        result.level = 1;
        result.duration = X.DURATION;
    end
    return result;
end

function X.deathTime(target, deathTime)
    if X.pending[target] == nil and instanceof(target, "IsoDeadBody") and target:isZombie() then
        return TCA.DeathTime.inventZombieDeath(target, deathTime);
    end
    return deathTime;
end

function X.onHitZombie(zombie, attacker, bodyPart, weapon)
    if isClient() or not zombie or not X.isActive() then
        return;
    end
    zombie:getModData()[X.KEY_LAST_MS] = getTimestampMs();
end

function X.hasBleedingHit(target)
    local hits = TCA.Wounds.getHits(target);
    for i = 1, #hits do
        if X.BLEEDING_HITS[hits[i].kind] then
            return true;
        end
    end
    return false;
end

function X.hasFallen(target)
    local config = CrossedBodyConfig and CrossedBodyConfig.fall;
    local height = config and tonumber(config.hardHeight) or X.FALL_HEIGHT;
    return target:getImpactIsoSpeed() >= math.sqrt(2 * height * X.GRAVITY);
end

function X.findCause(target)
    if target:isOnFire() then
        return "fire";
    end
    local lastMs = tonumber(target:getModData()[X.KEY_LAST_MS]) or 0;
    local last = TCA.Wounds.getLastHit(target);
    if last and getTimestampMs() - lastMs <= X.FRESH_MS then
        return last.kind;
    end
    if target:isVehicleCollision() then
        return "vehicle";
    end
    if X.hasBleedingHit(target) then
        return "hemorrhage";
    end
    if X.hasFallen(target) then
        return "fall";
    end
    if X.BRAWL_REACTIONS[target:getVariableString("hitreaction") or ""] then
        return "brawl";
    end
    return "unknown";
end

function X.onZombieDead(zombie)
    if isClient() or not zombie or not X.isActive() or zombie:isReanimatedForGrappleOnly() then
        return;
    end
    if X.pending[zombie] or CrossedCore.isNPCBody(zombie) or TCA.Wounds.isHuman(zombie) then
        return;
    end
    X.pending[zombie] = X.findCause(zombie);
    zombie:getModData()[TCA.KEY_TURNED] = true;
end

function X.keepOldWounds(target, list)
    local old = target:getModData()[TCA.Wounds.KEY_WOUNDS];
    if type(old) ~= "table" then
        return;
    end
    for i = 1, #old do
        table.insert(list, old[i]);
    end
end

function X.snapshot(target, list)
    local W = TCA.Wounds;
    local cause = X.pending[target];
    if not cause then
        cause = W.pickWeighted(X.VICTIM_CAUSES).cause;
        W.inventCauseWounds(list, cause);
        W.providersInvent(list, cause);
        target:getModData()[W.KEY_CAUSE] = cause;
        return;
    end
    X.keepOldWounds(target, list);
    if #list == 0 then
        W.inventBite(list);
    end
    if cause == "hemorrhage" then
        W.addKind(list, "Torso_Upper", "exsanguination");
    elseif cause == "vehicle" then
        W.addKind(list, "LowerLeg_R", "fracture");
        W.addKind(list, "Torso_Upper", "bruise");
    elseif cause == "fall" then
        W.addKind(list, "LowerLeg_R", "fracture");
        W.addKind(list, "Head", "laceration");
    elseif cause == "brawl" then
        W.addKind(list, "Head", "bruise");
        W.addKind(list, "Head", "laceration");
    end
end

function X.humanDeathCause(target)
    local cause = X.pending[target];
    X.pending[target] = nil;
    if cause == "brawl" then
        return "blunt";
    end
    if cause then
        return cause;
    end
    return target:getModData()[TCA.Wounds.KEY_CAUSE];
end

function X.getAttackerWeapon(player)
    local attacker = player:getAttackedBy();
    if not attacker or not instanceof(attacker, "IsoZombie") then
        return nil;
    end
    local item = attacker:getPrimaryHandItem();
    if item and instanceof(item, "HandWeapon") then
        return item;
    end
    return nil;
end

function X.getMeleeKind(player)
    local weapon = X.getAttackerWeapon(player);
    if not weapon then
        return "unarmed";
    end
    if weapon:isRanged() then
        return "blunt";
    end
    return TCA.Wounds.getWeaponKind(weapon, player);
end

function X.isExecuted(player)
    return type(CrossedExecution) == "table" and type(CrossedExecution.isVictim) == "function" and CrossedExecution.isVictim(player) == true;
end

function X.hasTurned(player)
    if CrossedVirusFatalBusy ~= true or player ~= getSpecificPlayer(0) then
        return false;
    end
    local bodyDamage = player:getBodyDamage();
    return bodyDamage ~= nil and bodyDamage:IsInfected();
end

function X.priorityCause(player)
    if X.isExecuted(player) then
        return X.getMeleeKind(player);
    end
    if X.hasTurned(player) then
        return "infection";
    end
    return nil;
end

function X.playerSnapshot(player, list)
    if not X.isExecuted(player) then
        return;
    end
    if X.BLEEDING_HITS[X.getMeleeKind(player)] then
        TCA.Wounds.addKind(list, "Neck", "deep");
    else
        TCA.Wounds.addKind(list, "Head", "fracture");
    end
end

function X.recordShot(player)
    local now = getTimestampMs();
    local last = X.shots[player];
    X.shots[player] = now;
    if last and now - last <= X.SAME_SHOT_MS then
        return;
    end
    TCA.Wounds.addHit(player, "?", "firearm", TCA.Wounds.getAmmoKey(X.getAttackerWeapon(player)));
end

function X.expose(player, route, index, facePart)
    if route == "bullet" and player and instanceof(player, "IsoPlayer") then
        X.recordShot(player);
    end
    return X.originalExpose(player, route, index, facePart);
end

function X.findStruckPlayer()
    local best = nil;
    local bestDistance = X.ATTACK_RANGE;
    for i = 0, getNumActivePlayers() - 1 do
        local player = getSpecificPlayer(i);
        local attacker = player and player:getAttackedBy();
        if attacker and instanceof(attacker, "IsoZombie") then
            local distance = attacker:DistTo(player);
            if distance <= bestDistance then
                best = player;
                bestDistance = distance;
            end
        end
    end
    return best;
end

function X.wasShotNow()
    local now = getTimestampMs();
    for player, time in pairs(X.shots) do
        if now - time <= X.SAME_SHOT_MS then
            return true;
        end
    end
    return false;
end

function X.notePlayerHurt()
    if not X.wasShotNow() then
        local player = X.findStruckPlayer();
        if player then
            TCA.Wounds.addHit(player, "?", X.getMeleeKind(player));
        end
    end
    return X.originalNotePlayerHurt();
end

function X.isSinglePlayer()
    return not isClient() and not isServer();
end

function X.handlesEating()
    return X.isSinglePlayer() and type(CrossedInfectionSystem) == "table" and type(CrossedInfectionSystem.expose) == "function";
end

function X.canInfectEater()
    if type(CrossedInfectionConfig) == "table" and CrossedInfectionConfig.enabled == false then
        return false;
    end
    local options = SandboxVars and SandboxVars.Crossed;
    return not options or options.InfectionBloodEnabled ~= false;
end

function X.infectEater(player)
    CrossedInfectionSystem.expose(player, "blood", BodyPartType.ToIndex(BodyPartType.Torso_Lower));
end

function X.patch()
    if not X.isSinglePlayer() or not X.isActive() then
        return;
    end
    if type(CrossedCore.notePlayerHurt) == "function" and CrossedCore.notePlayerHurt ~= X.notePlayerHurt then
        X.originalNotePlayerHurt = CrossedCore.notePlayerHurt;
        CrossedCore.notePlayerHurt = X.notePlayerHurt;
    end
    local system = CrossedInfectionSystem;
    if type(system) == "table" and type(system.expose) == "function" and system.expose ~= X.expose then
        X.originalExpose = system.expose;
        system.expose = X.expose;
    end
end

TCA.Wounds.registerProvider({
    id = X.MOD_ID,
    isActive = X.isActive,
    isHuman = X.isHuman,
    infection = X.infection,
    deathTime = X.deathTime,
    kinds = X.KINDS,
    minLevel = X.MIN_LEVEL,
    detect = X.DETECT,
    causes = X.CAUSES,
    lethal = X.LETHAL_WOUNDS,
    snapshot = X.playerSnapshot,
    priorityCause = X.priorityCause,
    humanSnapshot = X.snapshot,
    humanDeathCause = X.humanDeathCause,
    handlesEating = X.handlesEating,
    canInfectEater = X.canInfectEater,
    infectEater = X.infectEater,
});

if not X.eventsAdded then
    X.eventsAdded = true;
    Events.OnHitZombie.Add(X.onHitZombie);
    Events.OnZombieDead.Add(X.onZombieDead);
    Events.OnGameStart.Add(X.patch);
end
