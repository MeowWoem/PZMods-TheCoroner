require "TCA_Wounds";
require "TCA_Blood";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.Bandits = TCA.Compat.Bandits or {};

local X = TCA.Compat.Bandits;

X.MOD_ID = "Bandits2";
X.TEETH = "Base.RollingPin";
X.KEY_BITES = "TCA_BanditBites";
X.KEY_LAST_MS = "TCA_BanditLastMs";
X.KEY_LAST_BITE = "TCA_BanditLastBite";
X.pending = X.pending or {};
X.strikes = X.strikes or {};

X.FRESH_MS = 10000;
X.STRIKE_MS = 5000;
X.MAX_BITES = 6;
X.EXPERTISE_INFECTED = 6;
X.CARRIER_LEVEL = 0.5;
X.KILLED_LEVEL = 0.05;
X.TURN_REAL_MINUTES = 28;

X.KINDS = { "bruise", "exsanguination" };
X.MIN_LEVEL = { exsanguination = 3 };
X.DETECT = { bruise = 0.6, exsanguination = 0.6 };
X.CAUSES = { "hemorrhage" };
X.LETHAL_WOUNDS = { { kind = "exsanguination", cause = "hemorrhage" } };

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return type(Bandit) == "table" and type(BanditBrain) == "table" and type(BanditBrain.Get) == "function";
end

function X.getServerBrain(zombie)
    if not isServer() or type(GetBanditClusterData) ~= "function" or type(BanditUtils) ~= "table" then
        return nil;
    end
    local id = BanditUtils.GetZombieID(zombie);
    local cluster = id and GetBanditClusterData(id);
    return cluster and cluster[id] or nil;
end

function X.getBrain(target)
    local md = target:getModData();
    if type(md.brain) == "table" then
        return md.brain;
    end
    if type(md.braindead) == "table" then
        return md.braindead;
    end
    if instanceof(target, "IsoZombie") then
        return X.getServerBrain(target);
    end
    return nil;
end

function X.isHuman(target)
    if X.pending[target] or type(target:getModData().braindead) == "table" then
        return true;
    end
    if not instanceof(target, "IsoZombie") then
        return false;
    end
    return target:getVariableBoolean("Bandit") == true or X.getServerBrain(target) ~= nil;
end

function X.getOption(name)
    local options = SandboxVars and SandboxVars.Bandits;
    return options and options[name];
end

function X.hasExpertise(brain, wanted)
    if type(brain.exp) ~= "table" then
        return false;
    end
    for _, value in pairs(brain.exp) do
        if value == wanted then
            return true;
        end
    end
    return false;
end

function X.getDuration()
    local minutes = getGameTime():getMinutesPerDay();
    if not minutes or minutes <= 0 then
        return 0;
    end
    return X.TURN_REAL_MINUTES * 24 / minutes;
end

function X.infection(target)
    local brain = X.getBrain(target) or {};
    local progress = tonumber(brain.infection) or 0;
    local carrier = X.hasExpertise(brain, X.EXPERTISE_INFECTED);
    local caught = X.getOption("General_Infection") ~= false and (progress > 0 or X.pending[target] == "zombie");
    local result = {};
    result.infected = carrier or caught;
    if not result.infected then
        return result;
    end
    result.duration = X.getDuration();
    result.level = math.max(X.KILLED_LEVEL, math.min(1, progress / 100));
    if carrier then
        result.level = math.max(X.CARRIER_LEVEL, result.level);
    end
    return result;
end

function X.isBiter(attacker, weapon)
    if not weapon or weapon:getFullType() ~= X.TEETH then
        return false;
    end
    if not attacker or not instanceof(attacker, "IsoZombie") or X.isHuman(attacker) then
        return false;
    end
    return attacker:getPrimaryHandItem() ~= weapon and attacker ~= getCell():getFakeZombieForHit();
end

function X.addBite(md)
    local W = TCA.Wounds;
    if type(md[X.KEY_BITES]) ~= "table" then
        md[X.KEY_BITES] = {};
    end
    local bites = md[X.KEY_BITES];
    if #bites >= X.MAX_BITES then
        return;
    end
    local kind = "scratch";
    if #bites == 0 or ZombRand(4) == 0 then
        kind = "bite";
    end
    table.insert(bites, W.encodeWound(W.pickWeighted(W.BITE_PARTS).part, kind));
end

function X.onHitZombie(zombie, attacker, bodyPart, weapon)
    if isClient() or not zombie or not X.isActive() or not X.isHuman(zombie) then
        return;
    end
    local W = TCA.Wounds;
    local md = zombie:getModData();
    local bitten = X.isBiter(attacker, weapon);
    if bitten then
        local hits = md[W.KEY_HITS];
        if type(hits) == "table" and #hits > 0 then
            table.remove(hits, #hits);
        end
        X.addBite(md);
    end
    md[X.KEY_LAST_MS] = getTimestampMs();
    md[X.KEY_LAST_BITE] = bitten;
end

function X.getDeathTask(brain)
    if type(brain.tasks) ~= "table" then
        return nil;
    end
    for _, task in pairs(brain.tasks) do
        if task.action == "Die" and task.state == "COMPLETED" then
            return task;
        end
    end
    return nil;
end

function X.isScenery(brain)
    return type(brain.program) == "table" and brain.program.name == "Dead";
end

function X.wasWounded(target)
    local md = target:getModData();
    return TCA.Wounds.getLastHit(target) ~= nil or type(md[X.KEY_BITES]) == "table";
end

function X.lastDamageCause(target)
    if target:getModData()[X.KEY_LAST_BITE] == true then
        return "zombie";
    end
    local last = TCA.Wounds.getLastHit(target);
    return last and last.kind or "unknown";
end

function X.findCause(target)
    local brain = X.getBrain(target) or {};
    local task = X.getDeathTask(brain);
    if target:isOnFire() or (task and task.fire == true) then
        return "fire";
    end
    if task then
        return "zombie";
    end
    local lastMs = tonumber(target:getModData()[X.KEY_LAST_MS]) or 0;
    local fresh = getTimestampMs() - lastMs <= X.FRESH_MS;
    if not fresh and target:isVehicleCollision() then
        return "vehicle";
    end
    if not X.wasWounded(target) then
        if X.isScenery(brain) then
            return "scenery";
        end
        return "unknown";
    end
    if not fresh and not isServer() and X.getOption("General_BleedOut") ~= false then
        return "hemorrhage";
    end
    return X.lastDamageCause(target);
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

function X.getCause(target)
    return X.pending[target] or X.lastDamageCause(target);
end

function X.snapshot(target, list)
    local W = TCA.Wounds;
    local md = target:getModData();
    local bites = md[X.KEY_BITES];
    if type(bites) == "table" then
        for i = 1, #bites do
            table.insert(list, bites[i]);
        end
    end
    local cause = X.getCause(target);
    if cause == "scenery" then
        cause = W.inventCause(list);
        W.providersInvent(list, cause);
        X.pending[target] = cause;
        return;
    end
    if cause == "vehicle" then
        W.addKind(list, "LowerLeg_R", "fracture");
        W.addKind(list, "Torso_Upper", "bruise");
    end
    if cause == "zombie" and not W.hasEncodedKind(list, "bite") then
        W.inventBite(list);
    end
    if cause == "hemorrhage" or (cause == "zombie" and md["TCA_Infected"] ~= true) then
        W.addKind(list, "Torso_Upper", "exsanguination");
    end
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

function X.rememberStrike(player, kind, extra)
    if isClient() or not player then
        return;
    end
    local strike = {};
    strike.kind = kind;
    strike.extra = extra;
    strike.time = getTimestampMs();
    X.strikes[player] = strike;
end

function X.bulletHit(shooter, item, player)
    X.rememberStrike(player, "firearm", TCA.Wounds.getAmmoKey(item));
    return X.originalBulletHit(shooter, item, player);
end

function X.meleeHit(shooter, player, item)
    X.rememberStrike(player, TCA.Wounds.getWeaponKind(item, player), nil);
    return X.originalMeleeHit(shooter, player, item);
end

function X.bareHandHit(shooter, player)
    local kind = "unarmed";
    if player and (player:isOnFloor() or player:isKnockedDown()) then
        kind = "stomp";
    end
    X.rememberStrike(player, kind, nil);
    return X.originalBareHandHit(shooter, player);
end

function X.guessStrike(args)
    local strike = {};
    strike.kind = "blunt";
    if args.bullet then
        strike.kind = "firearm";
    elseif args.cut or args.deepWound then
        strike.kind = "blade";
    elseif args.hole == nil then
        strike.kind = "unarmed";
    end
    return strike;
end

function X.takeStrike(player, args)
    local strike = X.strikes[player];
    X.strikes[player] = nil;
    if strike and getTimestampMs() - strike.time <= X.STRIKE_MS then
        return strike;
    end
    return X.guessStrike(args);
end

function X.onClientCommand(module, command, player, args)
    if module ~= "Commands" or command ~= "PlayerDamage" or not player or type(args) ~= "table" then
        return;
    end
    if not args.healthDrop or not args.bodyPartIndex or not X.isActive() then
        return;
    end
    local strike = X.takeStrike(player, args);
    TCA.Wounds.addHit(player, "?", strike.kind, strike.extra);
end

function X.isKeptBody(body)
    local md = body:getModData();
    if md["TCA_OnTable"] == true then
        return true;
    end
    return md["TCA_A_step"] ~= nil and md["TCA_Autopsied"] == nil;
end

function X.getDeadbody(character)
    local body = X.originalGetDeadbody(character);
    if body and X.isKeptBody(body) then
        return nil;
    end
    return body;
end

function X.patchDamageModel()
    local model = PlayerDamageModel;
    if type(model) ~= "table" or type(model.BulletHit) ~= "function" or type(model.MeleeHit) ~= "function" or type(model.BareHandHit) ~= "function" then
        return;
    end
    if model.BulletHit ~= X.bulletHit then
        X.originalBulletHit = model.BulletHit;
        model.BulletHit = X.bulletHit;
    end
    if model.MeleeHit ~= X.meleeHit then
        X.originalMeleeHit = model.MeleeHit;
        model.MeleeHit = X.meleeHit;
    end
    if model.BareHandHit ~= X.bareHandHit then
        X.originalBareHandHit = model.BareHandHit;
        model.BareHandHit = X.bareHandHit;
    end
end

function X.patchBurials()
    local base = BanditPlayerBase;
    if type(base) ~= "table" or type(base.GetDeadbody) ~= "function" or base.GetDeadbody == X.getDeadbody then
        return;
    end
    X.originalGetDeadbody = base.GetDeadbody;
    base.GetDeadbody = X.getDeadbody;
end

function X.patch()
    if not X.isActive() then
        return;
    end
    X.patchDamageModel();
    X.patchBurials();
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
    Events.OnHitZombie.Add(X.onHitZombie);
    Events.OnZombieDead.Add(X.onZombieDead);
    Events.OnGameStart.Add(X.patch);
    if Events.OnClientCommand then
        Events.OnClientCommand.Add(X.onClientCommand);
    end
end
