require "TCA_Wounds";
require "TCA_Blood";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.ProjectALife = TCA.Compat.ProjectALife or {};

local X = TCA.Compat.ProjectALife;

X.MOD_ID = "ProjectALifeNPCs";
X.pending = X.pending or {};

X.FRESH_HIT_MS = 3000;
X.RUN_AFTER_HIT_MS = 8000;
X.SAME_HIT_HOURS = 0.05;
X.HIT_MEMORY_HOURS = 120;
X.TRANSMISSION_EVERYONE = 3;
X.KILLED_LEVEL = 0.05;
X.MORTALITY_DEFAULT = 5;

X.PARTS = {
    head = { "Head" },
    torso = { "Torso_Upper", "Torso_Lower" },
    arm_l = { "UpperArm_L", "ForeArm_L" },
    arm_r = { "UpperArm_R", "ForeArm_R" },
    leg_l = { "UpperLeg_L", "LowerLeg_L" },
    leg_r = { "UpperLeg_R", "LowerLeg_R" },
};

X.WOUND_KINDS = {
    scratch = "scratch", laceration = "laceration", deep = "deep", bite = "bite",
    bullet = "bullet", bruise = "bruise", fracture = "fracture", burn = "burn",
};
X.BLEEDING_KINDS = { scratch = true, laceration = true, deep = true, bite = true, bullet = true };

X.ATTACK_CAUSES = {
    firearm = "firearm", blade = "blade", blunt = "blunt", fists = "unarmed",
    vehicle = "vehicle", fire = "fire", fall = "fall",
};
X.WEAPON_ATTACKS = { firearm = true, blade = true, blunt = true, fists = true };

X.KINDS = { "bruise", "exsanguination" };
X.MIN_LEVEL = { exsanguination = 3 };
X.DETECT = { bruise = 0.6, exsanguination = 0.6 };
X.CAUSES = { "hemorrhage" };
X.LETHAL_WOUNDS = { { kind = "exsanguination", cause = "hemorrhage" } };

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return ProjectALife ~= nil and type(ProjectALife.Interop) == "table" and type(ProjectALife.Interop.isNpc) == "function";
end

function X.isCorpseData(md)
    return type(md.ProjectALifeCorpseOf) == "string";
end

function X.isHuman(target)
    if X.pending[target] or X.isCorpseData(target:getModData()) then
        return true;
    end
    return instanceof(target, "IsoZombie") and ProjectALife.Interop.isNpc(target) == true;
end

function X.getMemory(md)
    local registry = ProjectALife.ActorRegistry;
    if type(registry) ~= "table" or type(registry.peek) ~= "function" or type(md.ProjectALifeUID) ~= "string" then
        return nil;
    end
    local record = registry.peek(md.ProjectALifeUID);
    if type(record) ~= "table" or type(record.memory) ~= "table" then
        return nil;
    end
    return record.memory;
end

function X.getInjuries(md)
    if type(md.ProjectALifeInjuries) == "table" then
        return md.ProjectALifeInjuries;
    end
    local memory = X.getMemory(md);
    if memory and type(memory.injuries) == "table" then
        return memory.injuries;
    end
    return {};
end

function X.getTurnAt(md)
    local turnAt = tonumber(md.ProjectALifeTurnAtHours);
    if turnAt then
        return turnAt;
    end
    local memory = X.getMemory(md);
    return memory and tonumber(memory.infectedTurnAtHours) or nil;
end

function X.getLore(key, fallback)
    local lore = SandboxVars and SandboxVars.ZombieLore;
    return lore and tonumber(lore[key]) or fallback;
end

function X.isTurning(md)
    if X.getLore("Transmission", 1) == X.TRANSMISSION_EVERYONE then
        return false;
    end
    local life = ProjectALife.Lifecycle;
    return type(life) == "table" and type(life.turning) == "table" and life.turning[md.ProjectALifeUID] ~= nil;
end

function X.getDuration()
    local sim = ProjectALife.ShellSimulation;
    if type(sim) ~= "table" or type(sim.mortalityHours) ~= "function" then
        return 0;
    end
    return tonumber(sim.mortalityHours(X.getLore("Mortality", X.MORTALITY_DEFAULT), 0.5)) or 0;
end

function X.infection(target)
    local md = target:getModData();
    local result = {};
    local turnAt = X.getTurnAt(md);
    result.infected = turnAt ~= nil or X.isTurning(md);
    if not result.infected then
        return result;
    end
    result.duration = X.getDuration();
    result.level = X.KILLED_LEVEL;
    if turnAt then
        result.level = 1;
        if result.duration > 0 then
            local left = turnAt - TCA.Wounds.now();
            result.level = math.max(X.KILLED_LEVEL, math.min(1, 1 - left / result.duration));
        end
    end
    return result;
end

function X.getLastHitMs(md)
    local wound = tonumber(md.ProjectALifeLastWoundAtMs) or 0;
    local run = (tonumber(md.ProjectALifeHitRunUntilMs) or 0) - X.RUN_AFTER_HIT_MS;
    return math.max(wound, run);
end

function X.isBleeding(md)
    local injuries = X.getInjuries(md);
    for i = 1, #injuries do
        if X.BLEEDING_KINDS[injuries[i].k] and injuries[i].b ~= true then
            return true;
        end
    end
    return false;
end

function X.wasDowned(md)
    return md.ProjectALifeDownedUntilMs ~= nil or md.ProjectALifeInjured ~= nil;
end

function X.storedCause(md)
    local attack = md.ProjectALifeLastAttackKind;
    if attack == "zombie" then
        return "zombie";
    end
    return X.ATTACK_CAUSES[attack] or "unknown";
end

function X.getCause(target)
    return X.pending[target] or X.storedCause(target:getModData());
end

function X.getAttacker(target)
    local health = ProjectALife.Health;
    if type(health) == "table" and type(health.lastAttacker) == "table" and health.lastAttacker[target] then
        return health.lastAttacker[target];
    end
    return target:getAttackedBy();
end

function X.getWeapon(attacker)
    if not attacker or type(attacker) == "string" or not instanceof(attacker, "IsoGameCharacter") then
        return nil;
    end
    local item = attacker:getPrimaryHandItem();
    if item and instanceof(item, "HandWeapon") then
        return item;
    end
    return nil;
end

function X.hasFreshShot(target)
    local W = TCA.Wounds;
    local last = W.getLastHit(target);
    return last ~= nil and last.kind == "firearm" and W.now() - last.time <= W.KILL_WINDOW;
end

function X.attackCause(target, md)
    local W = TCA.Wounds;
    local attack = md.ProjectALifeLastAttackKind;
    local attacker = X.getAttacker(target);
    if attacker and instanceof(attacker, "IsoPlayer") then
        local last = W.getLastHit(target);
        if last and W.now() - last.time <= W.KILL_WINDOW then
            return last.kind;
        end
    end
    if X.WEAPON_ATTACKS[attack] and attacker ~= target then
        local weapon = X.getWeapon(attacker);
        if weapon and (attack == "firearm") == weapon:isRanged() then
            if attack == "firearm" and not X.hasFreshShot(target) then
                W.addHit(target, "?", "firearm", W.getAmmoKey(weapon));
            end
            return W.getWeaponKind(weapon, target);
        end
    end
    if attack == "zombie" and attacker and instanceof(attacker, "IsoZombie") then
        local weapon = X.getWeapon(attacker);
        if weapon then
            return W.getWeaponKind(weapon, target);
        end
    end
    return X.storedCause(md);
end

function X.findCause(target)
    local md = target:getModData();
    local turnAt = X.getTurnAt(md);
    if turnAt and TCA.Wounds.now() >= turnAt then
        return "infection";
    end
    if target:isOnFire() then
        return "fire";
    end
    local fresh = getTimestampMs() - X.getLastHitMs(md) <= X.FRESH_HIT_MS;
    if not fresh and X.wasDowned(md) and X.isBleeding(md) then
        return "hemorrhage";
    end
    return X.attackCause(target, md);
end

function X.onZombieDead(zombie)
    if isClient() or not zombie or not X.isActive() or zombie:isReanimatedForGrappleOnly() then
        return;
    end
    if X.pending[zombie] or not X.isHuman(zombie) then
        return;
    end
    X.pending[zombie] = X.findCause(zombie);
end

function X.deathCause(target)
    local cause = X.getCause(target);
    X.pending[target] = nil;
    if cause == "zombie" then
        if target:getModData()["TCA_Infected"] == true then
            return "infection";
        end
        return "hemorrhage";
    end
    return cause;
end

function X.dropOldHits(target)
    local W = TCA.Wounds;
    local md = target:getModData();
    local hits = md[W.KEY_HITS];
    if type(hits) ~= "table" then
        return;
    end
    local kept = {};
    for i = 1, #hits do
        local hit = W.decodeHit(hits[i]);
        if hit and W.now() - hit.time <= X.HIT_MEMORY_HOURS then
            table.insert(kept, hits[i]);
        end
    end
    md[W.KEY_HITS] = kept;
end

function X.takeMatchingHit(hits, hours)
    for i = 1, #hits do
        if hits[i].part ~= "?" and math.abs(hits[i].time - hours) <= X.SAME_HIT_HOURS then
            table.remove(hits, i);
            return true;
        end
    end
    return false;
end

function X.pick(list)
    return list[ZombRand(#list) + 1];
end

function X.snapshot(target, list)
    if not X.isHuman(target) then
        return;
    end
    local W = TCA.Wounds;
    X.dropOldHits(target);
    local hits = W.getHits(target);
    local injuries = X.getInjuries(target:getModData());
    for i = 1, #injuries do
        local injury = injuries[i];
        local parts = X.PARTS[injury.p];
        local kind = X.WOUND_KINDS[injury.k];
        if parts and kind and not X.takeMatchingHit(hits, tonumber(injury.h) or 0) then
            W.addKind(list, X.pick(parts), kind);
        end
    end
    local cause = X.getCause(target);
    if cause == "zombie" and not W.hasEncodedKind(list, "bite") then
        W.addKind(list, W.pickWeighted(W.BITE_PARTS).part, "bite");
    end
    if cause == "hemorrhage" or (cause == "zombie" and target:getModData()["TCA_Infected"] ~= true) then
        W.addKind(list, "Torso_Upper", "exsanguination");
    end
end

function X.isKeptBody(body)
    local md = body:getModData();
    return md["TCA_OnTable"] == true or md["TCA_Autopsied"] ~= nil or md["TCA_A_step"] ~= nil;
end

function X.eligible(body)
    if body and X.isKeptBody(body) then
        return false;
    end
    return X.originalEligible(body);
end

function X.patchCleanup()
    if isClient() or not X.isActive() then
        return;
    end
    local corpses = ProjectALife.ResidentCorpses;
    if type(corpses) ~= "table" or type(corpses.eligible) ~= "function" then
        return;
    end
    if type(corpses.TCA_OriginalEligible) ~= "function" then
        corpses.TCA_OriginalEligible = corpses.eligible;
    end
    X.originalEligible = corpses.TCA_OriginalEligible;
    corpses.eligible = X.eligible;
end

TCA.Wounds.registerProvider({
    id = X.MOD_ID,
    isActive = X.isActive,
    isHuman = X.isHuman,
    infection = X.infection,
    kinds = X.KINDS,
    minLevel = X.MIN_LEVEL,
    detect = X.DETECT,
    causes = X.CAUSES,
    lethal = X.LETHAL_WOUNDS,
    humanSnapshot = X.snapshot,
    humanDeathCause = X.deathCause,
});

if not X.eventsAdded then
    X.eventsAdded = true;
    Events.OnZombieDead.Add(X.onZombieDead);
    Events.OnGameBoot.Add(X.patchCleanup);
    Events.OnGameStart.Add(X.patchCleanup);
    if Events.OnServerStarted then
        Events.OnServerStarted.Add(X.patchCleanup);
    end
end
