require "TCA_Wounds";

TCA = TCA or {};
TCA.Compat = TCA.Compat or {};
TCA.Compat.HardshipMortality = TCA.Compat.HardshipMortality or {};

local X = TCA.Compat.HardshipMortality;

X.MOD_ID = "HardshipMortality";
X.fatal = X.fatal or {};

X.PART_COUNT = 17;
X.PARTS = {
    "Hand_L", "Hand_R", "ForeArm_L", "ForeArm_R", "UpperArm_L", "UpperArm_R", "Torso_Upper", "Torso_Lower",
    "Head", "Neck", "Groin", "UpperLeg_L", "UpperLeg_R", "LowerLeg_L", "LowerLeg_R", "Foot_L", "Foot_R",
};
X.LAST_ARM_INDEX = 5;
X.INJECTION_PART = "UpperArm_L";

X.BLOOD_SIGNS = 0.3;
X.INTERNAL_LOSS = 0.03;
X.BRUISE_MIN = 0.02;
X.CONCUSSION_MIN = 0.1;
X.CONCUSSION_SEVERE = 0.65;
X.INFECTED = 1;
X.SEPTIC = 4;
X.SEPTIC_LETHAL = 6;
X.SEPSIS_START = 0.35;
X.OPIOID_SIGNS = 1.8;
X.OPIOID_LETHAL = 2.6;
X.STIMULANT_SIGNS = 3;
X.STIMULANT_LETHAL = 6;
X.PNEUMONIA_STEPS = { 0.15, 0.4, 0.7 };

X.DYING_CAUSES = {
    blood = "hemorrhage",
    wounds = "hemorrhage",
    sepsis = "sepsis",
    opioid = "overdose",
    stimulant = "overdose",
};
X.BLOW_CAUSES = { chest = true, head = true };

X.KINDS = {
    "bruise", "sprain", "concussion", "intracranialBleed", "noseFracture", "necrotic", "woundInfection",
    "sutured", "cauterized", "tourniquet", "pressureInjury", "internalBleeding", "injectionMarks",
    "exsanguination", "sepsis", "overdoseSigns",
};

X.MIN_LEVEL = {
    sprain = 3, necrotic = 3, woundInfection = 3, pressureInjury = 3, exsanguination = 3,
    concussion = 6, intracranialBleed = 6, internalBleeding = 6, sepsis = 6, overdoseSigns = 6,
};

X.DETECT = {
    tourniquet = 1, cauterized = 0.9, noseFracture = 0.8, sutured = 0.7,
    bruise = 0.6, necrotic = 0.6, woundInfection = 0.6, pressureInjury = 0.6, exsanguination = 0.6,
    sprain = 0.4, injectionMarks = 0.4, internalBleeding = 0.4, overdoseSigns = 0.4,
    sepsis = 0.35, concussion = 0.3, intracranialBleed = 0.3,
};

X.CONFUSE = { cauterized = "burn", noseFracture = "bruise" };

X.CAUSES = { "hemorrhage", "sepsis", "overdose" };

X.LETHAL_WOUNDS = {
    { kind = "exsanguination", cause = "hemorrhage" },
    { kind = "sepsis", cause = "sepsis" },
    { kind = "overdoseSigns", cause = "overdose" },
};

X.MARK_PREFIXES = { "HMed.Tq", "HMed.Bz_", "HMed.Nx_", "HMed.Lk_", "HMed.Ns_", "HMed.Wo_" };

function X.isActive()
    if not TCA.Wounds.isModActivated(X.MOD_ID) then
        return false;
    end
    return HMed ~= nil and type(HMed) == "table" and type(HMed.state) == "function";
end

function X.getState(character)
    local state = HMed.state(character);
    if type(state) ~= "table" then
        return nil;
    end
    return state;
end

function X.number(value)
    return tonumber(value) or 0;
end

function X.add(list, part, kind)
    if part then
        TCA.Wounds.addKind(list, part, kind);
    end
end

function X.partName(key)
    local index = tonumber(key);
    if not index then
        return nil;
    end
    return X.PARTS[index + 1];
end

function X.isCut(player, index)
    if index > X.LAST_ARM_INDEX or type(HMed.tocCut) ~= "function" then
        return false;
    end
    return HMed.tocCut(player, index) == true;
end

function X.remainingPart(player, key)
    local index = tonumber(key);
    if not index then
        return nil;
    end
    while X.isCut(player, index) do
        index = index + 2;
        if index > X.LAST_ARM_INDEX then
            return "Torso_Upper";
        end
    end
    return X.partName(index);
end

function X.clock()
    if type(HMed.W) == "table" and type(HMed.W.now) == "function" then
        return HMed.W.now();
    end
    return getGameTime():getWorldAgeHours() * 60;
end

function X.opioidLevel(state)
    if type(HMed.OP) ~= "table" or type(HMed.OP.counts) ~= "function" then
        return 0;
    end
    return X.number(HMed.OP.counts(state));
end

function X.stimulantLevel(state)
    if type(HMed.CO) ~= "table" or type(HMed.CO.load) ~= "function" then
        return 0;
    end
    return X.number(HMed.CO.load(state));
end

function X.worstInfection(state)
    local worst = 0;
    if type(state.wn) ~= "table" then
        return worst;
    end
    for _, entry in pairs(state.wn) do
        if type(entry) == "table" then
            worst = math.max(worst, X.number(entry.g));
        end
    end
    return worst;
end

function X.dyingCause(player, state)
    if type(state.dy) == "table" and state.dy.cause then
        return state.dy.cause;
    end
    return X.fatal[player];
end

function X.isStitched(part)
    return part:stitched() or part:getStitchTime() > 0;
end

function X.isCauterized(state, index)
    if type(state.cz) ~= "table" then
        return false;
    end
    local mark = state.cz[tostring(index)];
    return type(mark) == "table" and mark.k ~= "stump";
end

function X.snapshotDressed(part, name, list)
    if not part:bandaged() then
        return;
    end
    if part:getBiteTime() > 0 then
        X.add(list, name, "bite");
    end
    if part:getScratchTime() > 0 then
        X.add(list, name, "scratch");
    end
    if part:getCutTime() > 0 then
        X.add(list, name, "laceration");
    end
    if part:getDeepWoundTime() > 0 and not X.isStitched(part) then
        X.add(list, name, "deep");
    end
end

function X.hasInternalBleeding(state, index, part)
    if type(state.fx) ~= "table" or type(HMed.F) ~= "table" or type(HMed.F.BUDGET) ~= "table" then
        return false;
    end
    local left = tonumber(state.fx[tostring(index)]);
    if not left or part:getSplintFactor() > 0 then
        return false;
    end
    return X.number(HMed.F.BUDGET[index]) - left >= X.INTERNAL_LOSS;
end

function X.snapshotParts(player, state, list)
    local bodyDamage = player:getBodyDamage();
    if not bodyDamage then
        return;
    end
    local parts = bodyDamage:getBodyParts();
    for i = 0, math.min(parts:size(), X.PART_COUNT) - 1 do
        if not X.isCut(player, i) then
            local part = parts:get(i);
            local name = X.partName(i);
            X.snapshotDressed(part, name, list);
            if X.isCauterized(state, i) then
                X.add(list, name, "cauterized");
            elseif X.isStitched(part) then
                X.add(list, name, "sutured");
            end
            if X.hasInternalBleeding(state, i, part) then
                X.add(list, name, "internalBleeding");
            end
        end
    end
end

function X.snapshotTrauma(state, list)
    if type(state.br) == "table" then
        for key, value in pairs(state.br) do
            if X.number(value) > X.BRUISE_MIN then
                X.add(list, X.partName(key), "bruise");
            end
        end
    end
    if type(state.sp) == "table" then
        for key, entry in pairs(state.sp) do
            if type(entry) == "table" then
                X.add(list, X.partName(key), "sprain");
            end
        end
    end
    if X.number(state.cc) >= X.CONCUSSION_MIN then
        X.add(list, "Head", "concussion");
    end
    if state.hko == true then
        X.add(list, "Head", "intracranialBleed");
    end
    if type(state.nb) == "table" then
        X.add(list, "Head", "noseFracture");
    end
end

function X.snapshotInfections(player, state, list)
    if type(state.wn) == "table" then
        for key, entry in pairs(state.wn) do
            if type(entry) == "table" and X.number(entry.g) >= X.INFECTED then
                X.add(list, X.remainingPart(player, key), "woundInfection");
            end
        end
    end
    if type(state.nx) == "table" then
        for key, _ in pairs(state.nx) do
            X.add(list, X.partName(key), "necrotic");
        end
    end
end

function X.tourniquetLimit(kind)
    if type(HMed.TQ) ~= "table" or type(HMed.TQ.limit) ~= "function" then
        return nil;
    end
    return tonumber(HMed.TQ.limit(kind));
end

function X.snapshotTourniquets(state, list)
    if type(state.tq) ~= "table" then
        return;
    end
    for key, entry in pairs(state.tq) do
        if type(entry) == "table" then
            local part = X.partName(key);
            X.add(list, part, "tourniquet");
            local limit = X.tourniquetLimit(entry.k);
            local minutes = type(state.tqc) == "table" and X.number(state.tqc[key]) or 0;
            if limit and minutes > limit then
                X.add(list, part, "pressureInjury");
            end
        end
    end
end

function X.snapshotInjections(state, list)
    if type(state.iv) == "table" then
        X.add(list, X.partName(state.iv.p), "injectionMarks");
    end
    local now = X.clock();
    if X.number(state.moe) > now or X.number(state.nxe) > now or X.number(state.wih) > now then
        X.add(list, X.INJECTION_PART, "injectionMarks");
    end
end

function X.snapshotSigns(player, state, list)
    local cause = X.DYING_CAUSES[X.dyingCause(player, state)];
    if cause == "hemorrhage" or X.number(state.bl) >= X.BLOOD_SIGNS then
        X.add(list, "Torso_Upper", "exsanguination");
    end
    if cause == "sepsis" or X.worstInfection(state) >= X.SEPTIC then
        X.add(list, "Torso_Upper", "sepsis");
    end
    if cause == "overdose" or X.opioidLevel(state) >= X.OPIOID_SIGNS or X.stimulantLevel(state) >= X.STIMULANT_SIGNS then
        X.add(list, "Head", "overdoseSigns");
    end
end

function X.snapshot(player, list)
    local state = X.getState(player);
    if not state then
        return;
    end
    X.snapshotParts(player, state, list);
    X.snapshotTrauma(state, list);
    X.snapshotInfections(player, state, list);
    X.snapshotTourniquets(state, list);
    X.snapshotInjections(state, list);
    X.snapshotSigns(player, state, list);
end

function X.sepsisLevel(character)
    local state = X.getState(character);
    if not state then
        return 0;
    end
    local worst = X.worstInfection(state);
    if worst < X.SEPTIC then
        return 0;
    end
    local progress = math.min(1, (worst - X.SEPTIC) / (X.SEPTIC_LETHAL - X.SEPTIC));
    return X.SEPSIS_START + (1 - X.SEPSIS_START) * progress;
end

function X.blowCause(player)
    local hit = TCA.Wounds.getLastHit(player);
    if not hit then
        return nil;
    end
    return hit.kind;
end

function X.stateCause(state)
    if X.opioidLevel(state) >= X.OPIOID_LETHAL or X.stimulantLevel(state) >= X.STIMULANT_LETHAL then
        return "overdose";
    end
    if X.worstInfection(state) >= X.SEPTIC_LETHAL then
        return "sepsis";
    end
    if X.number(state.bl) >= X.BLOOD_SIGNS then
        return "hemorrhage";
    end
    return nil;
end

function X.deathCause(character)
    local state = X.getState(character);
    if not state then
        return nil;
    end
    local dying = X.dyingCause(character, state);
    X.fatal[character] = nil;
    if dying and X.DYING_CAUSES[dying] then
        return X.DYING_CAUSES[dying];
    end
    if dying and X.BLOW_CAUSES[dying] then
        local blow = X.blowCause(character);
        if blow then
            return blow;
        end
    end
    return X.stateCause(state);
end

function X.pneumoniaLevel(state)
    if type(state.il) ~= "table" or type(state.il.pn) ~= "table" then
        return 0;
    end
    local severity = X.number(state.il.pn.v);
    local level = 0;
    for i = 1, #X.PNEUMONIA_STEPS do
        if severity >= X.PNEUMONIA_STEPS[i] then
            level = i;
        end
    end
    return level;
end

function X.organPathology(player)
    local state = X.getState(player);
    if not state then
        return nil;
    end
    local result = {};
    local lungs = X.pneumoniaLevel(state);
    if lungs > 0 then
        result.lung_l = lungs;
        result.lung_r = lungs;
    end
    if state.hko == true then
        result.brain = 2;
    elseif X.number(state.cc) >= X.CONCUSSION_SEVERE then
        result.brain = 1;
    end
    return result;
end

function X.keepWornItem(item)
    local fullType = item:getFullType();
    if type(fullType) ~= "string" then
        return false;
    end
    for i = 1, #X.MARK_PREFIXES do
        local prefix = X.MARK_PREFIXES[i];
        if string.sub(fullType, 1, #prefix) == prefix then
            return true;
        end
    end
    return false;
end

function X.onDie(player, state)
    X.fatal[player] = type(state) == "table" and type(state.dy) == "table" and state.dy.cause or nil;
    return X.originalDie(player, state);
end

function X.patchDie()
    if isClient() or not X.isActive() then
        return;
    end
    local server = HMed.S;
    if type(server) ~= "table" or type(server.die) ~= "function" then
        return;
    end
    if type(server.TCA_OriginalDie) ~= "function" then
        server.TCA_OriginalDie = server.die;
    end
    X.originalDie = server.TCA_OriginalDie;
    server.die = X.onDie;
end

TCA.Wounds.registerProvider({
    id = X.MOD_ID,
    isActive = X.isActive,
    kinds = X.KINDS,
    minLevel = X.MIN_LEVEL,
    detect = X.DETECT,
    confuse = X.CONFUSE,
    causes = X.CAUSES,
    lethal = X.LETHAL_WOUNDS,
    snapshot = X.snapshot,
    deathCause = X.deathCause,
    sepsisLevel = X.sepsisLevel,
    organPathology = X.organPathology,
    keepWornItem = X.keepWornItem,
});

Events.OnGameBoot.Add(X.patchDie);
Events.OnGameStart.Add(X.patchDie);
if Events.OnServerStarted then
    Events.OnServerStarted.Add(X.patchDie);
end
