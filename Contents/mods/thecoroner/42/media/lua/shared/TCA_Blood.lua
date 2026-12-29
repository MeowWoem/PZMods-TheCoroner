require "TCA_Shared";
require "TCA_Sandbox";
require "TCA_DeathTime";
require "TCA_Cold";
require "TCA_Rot";
require "TCA_Thermometer";
require "TCA_Autopsy";
require "TCA_Wounds";
require "TCA_Knowledge";
require "TCA_BloodType";
require "TCA_Exam";
require "TCA_Malaise";

TCA = TCA or {};
TCA.Blood = TCA.Blood or {};

local BL = TCA.Blood;

BL.KIT_ITEM = "TCA.BloodDrawKit";
BL.SLIDES_ITEM = "TCA.SlideBox";
BL.STAIN_ITEM = "TCA.BloodStain";
BL.SAMPLE_ITEM = "TCA.BloodSample";
BL.SMEAR_ITEM = "TCA.BloodSmear";

BL.KEY_FOCUS = "TCA_Focus";
BL.KEY_DIRT = "TCA_LensDirt";
BL.KEY_COLD = "TCA_BloodCold";
BL.CLEANERS = { "Base.AlcoholWipes", "Base.AlcoholedCottonBalls" };
BL.DIRT_PER_USE = 0.04;
BL.LEGEND_LEVEL = 4;
BL.STAGE_LIMITS = { 0.2, 0.5 };
BL.ATYPICAL = 0.1;
BL.ATYPICAL_COLD = 0.35;
BL.KEY_LEVEL = "TCA_BloodLevel";
BL.KEY_DURATION = "TCA_BloodDuration";
BL.POSTMORTEM_SPEED = 2;
BL.DEFAULT_DURATION = 60;
BL.HEALTHY_DECAY_HOURS = 19;
BL.HEALTHY_MIN = 0.08;
BL.HEALTHY_KEPT = 3;
BL.KEY_BACTERIA = "TCA_BloodBacteria";
BL.KEY_SEPSIS = "TCA_BloodSepsis";
BL.BODY_SEPSIS = 0.8;
BL.TOXIC_BASE = 0.25;
BL.TOXIC_GROWTH = 0.6;
BL.TOXIC_KEPT = 2;
BL.SEPSIS_PLATELETS = 0.7;
BL.KEY_DRAWN = "TCA_BloodDrawn";

BL.MAX_TUBES = 3;
BL.DOSES = 3;
BL.BODY_MAX_HOURS = 48;
BL.TUBE_MAX_HOURS = 72;
BL.DRAW_TIME = 200;

BL.COLS = 12;
BL.ROWS = 4;
BL.DEFAULT_COLS = "111111111111";
BL.TILE = 100;
BL.LAYERS = 8;
BL.DEPTH_SPREAD = 5;
BL.VARIANTS = {
    red = { 4, 4, 4, 2 },
    redodd = { 2, 4, 2, 1, 1, 2, 4 },
    inclusion = { 1, 1 },
    neutrophil = { 3, 3, 2, 2 },
    toxic = { 2, 3, 3 },
    lymphocyte = { 1, 1 },
    atypical = { 1, 1, 1 },
    monocyte = { 1, 1 },
    eosinophil = { 1 },
    basophil = { 1 },
    platelet = { 1, 1, 1, 1 },
    abnormal = { 1, 1, 1, 1 },
    bacteria = { 3, 2, 3, 2 },
    deposit = { 2, 3, 1 },
    smudge = { 1, 1 },
    debris = { 2, 1, 3 },
};
BL.ABNORMAL_OBVIOUS = 2;
BL.ECHINOCYTE = 3;
BL.ODD_RED = 0.08;
BL.WHITE_TYPES = {
    { kind = "neutrophil", weight = 60 },
    { kind = "lymphocyte", weight = 28 },
    { kind = "monocyte", weight = 7 },
    { kind = "eosinophil", weight = 3 },
    { kind = "basophil", weight = 1.5 },
};
BL.WORLD_W = BL.COLS * BL.TILE;
BL.WORLD_H = BL.ROWS * BL.TILE;
BL.ABNORMAL_MAX = 60;
BL.ABNORMAL_LIMIT = 90;
BL.BACTERIA_MAX = 36;
BL.BACTERIA_EXP = 0.6;
BL.BACTERIA_WHITE = 3;
BL.WOUND_LEVEL_MAX = 10;
BL.WOUND_KINDS = { necrotic = 0.6, woundInfection = 0.5 };
BL.ABNORMAL_EXP = 1.3;
BL.COL_THIN = 0;
BL.COL_GOOD = 1;
BL.COL_THICK = 2;

BL.COL_MIN_MS = 90;
BL.COL_MAX_MS = 420;
BL.LEVEL_TOLERANCE = 0.05;

BL.STAIN_MIN = 0.8;
BL.STAIN_MAX = 1.2;
BL.STAIN_LIMIT = 1.7;
BL.STAIN_TOUCH = 0.05;
BL.STAIN_VISIBLE_EXP = 1.5;
BL.STAIN_MS = 4500;

BL.VERDICTS = { "positive", "bacterial", "both", "negative", "inconclusive" };
BL.XP_SMEAR = 8;
BL.XP_VERDICT = 15;
BL.XP_STEP = 0.01;
BL.KEY_SUBJECT = "TCA_BloodSubject";
BL.REWARDS = "TCA_BloodRewards";

BL.pending = BL.pending or {};

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v));
end

function BL.now()
    return TCA.DeathTime.now();
end

function BL.isMicroscope(obj)
    if not obj or instanceof(obj, "IsoWorldInventoryObject") or instanceof(obj, "IsoMovingObject") then
        return false;
    end
    local key = TCA.getMoveableKey(obj);
    return key ~= nil and string.find(string.lower(key), "microscope", 1, true) ~= nil;
end

function BL.findMicroscope(square)
    if not square then
        return nil;
    end
    local objects = square:getObjects();
    for i = 0, objects:size() - 1 do
        if BL.isMicroscope(objects:get(i)) then
            return objects:get(i);
        end
    end
    return nil;
end

function BL.readFocus(square)
    local microscope = BL.findMicroscope(square);
    if not microscope then
        return 50;
    end
    local stored = tonumber(microscope:getModData()[BL.KEY_FOCUS]);
    if stored then
        return clamp(stored, 0, 100);
    end
    return (square:getX() * 37 + square:getY() * 61 + square:getZ() * 17) % 101;
end

function BL.readDirt(square)
    local microscope = BL.findMicroscope(square);
    if not microscope then
        return 0;
    end
    local stored = tonumber(microscope:getModData()[BL.KEY_DIRT]);
    if stored then
        return clamp(stored, 0, 1);
    end
    return 0.35 + ((square:getX() * 53 + square:getY() * 29) % 50) / 100;
end

function BL.storeMicroscope(square, focus, dirt)
    local microscope = BL.findMicroscope(square);
    if not microscope then
        return;
    end
    local md = microscope:getModData();
    md[BL.KEY_FOCUS] = math.floor(focus * 10 + 0.5) / 10;
    md[BL.KEY_DIRT] = math.floor(clamp(dirt, 0, 1) * 100 + 0.5) / 100;
    if isClient() then
        microscope:transmitModData();
    end
end

function BL.findCleaner(character)
    for i = 1, #BL.CLEANERS do
        local item = BL.findConsumable(character, BL.CLEANERS[i]);
        if item then
            return item;
        end
    end
    return nil;
end

function BL.cleanMicroscope(character, square)
    local microscope = BL.findMicroscope(square);
    local cleaner = BL.findCleaner(character);
    if not microscope or not cleaner then
        return false;
    end
    cleaner:UseAndSync();
    microscope:getModData()[BL.KEY_DIRT] = 0;
    if isServer() then
        microscope:transmitModData();
    end
    return true;
end

function BL.knowsInfectedCell(character)
    return character:getPerkLevel(Perks.Doctor) >= BL.LEGEND_LEVEL or TCA.Knowledge.hasReadTier(character, TCA.Knowledge.TIERS[1]);
end

function BL.getStage(ratio)
    if ratio < BL.STAGE_LIMITS[1] then
        return 1;
    elseif ratio <= BL.STAGE_LIMITS[2] then
        return 2;
    end
    return 3;
end

function BL.getColdLevel(character)
    local bodyDamage = character:getBodyDamage();
    if not bodyDamage or not bodyDamage:isHasACold() then
        return 0;
    end
    return clamp(bodyDamage:getColdStrength() / 100, 0.3, 1);
end

function BL.hasUses(item)
    return item:getCurrentUsesFloat() > 0;
end

function BL.findConsumable(character, fullType)
    return character:getInventory():getFirstTypeEvalRecurse(fullType, BL.hasUses);
end

function BL.getInfectionLevel(character)
    local bodyDamage = character:getBodyDamage();
    if not bodyDamage or not bodyDamage:IsInfected() then
        return 0;
    end
    local duration = bodyDamage:getInfectionMortalityDuration();
    local start = bodyDamage:getInfectionTime();
    if not duration or duration <= 0 or not start or start < 0 then
        return 0;
    end
    return clamp((character:getHoursSurvived() - start) / duration, 0, 1);
end

function BL.getWoundsBacteria(target)
    local level = 0;
    local wounds = TCA.Wounds.getWounds(target);
    for i = 1, #wounds do
        level = math.max(level, BL.WOUND_KINDS[wounds[i].kind] or 0);
    end
    return level;
end

function BL.getKindsBacteria(character)
    local W = TCA.Wounds;
    local list = {};
    local active = W.getActiveProviders();
    for i = 1, #active do
        if type(active[i].snapshot) == "function" then
            active[i].snapshot(character, list);
        end
    end
    local level = 0;
    for i = 1, #list do
        local wound = W.decodeWound(list[i]);
        if wound then
            level = math.max(level, BL.WOUND_KINDS[wound.kind] or 0);
        end
    end
    return level;
end

function BL.getSepsisLevel(character)
    local level = 0;
    local active = TCA.Wounds.getActiveProviders();
    for i = 1, #active do
        if type(active[i].sepsisLevel) == "function" then
            level = math.max(level, tonumber(active[i].sepsisLevel(character)) or 0);
        end
    end
    return clamp(level, 0, 1);
end

function BL.getBodySepsis(body)
    local stored = tonumber(body:getModData()[BL.KEY_SEPSIS]);
    if stored then
        return clamp(stored, 0, 1);
    end
    if TCA.Wounds.hasWoundKind(TCA.Wounds.getWounds(body), "sepsis", nil) or TCA.Wounds.getTrueCause(body) == "sepsis" then
        return BL.BODY_SEPSIS;
    end
    return 0;
end

function BL.getBacteriaLevel(character)
    local bodyDamage = character:getBodyDamage();
    if not bodyDamage then
        return 0;
    end
    local level = BL.getKindsBacteria(character);
    local parts = bodyDamage:getBodyParts();
    for i = 0, parts:size() - 1 do
        local part = parts:get(i);
        if part:isInfectedWound() then
            level = math.max(level, part:getWoundInfectionLevel() / BL.WOUND_LEVEL_MAX);
        end
    end
    return clamp(level, 0, 1);
end

function BL.getBodyBacteria(body)
    local known = tonumber(body:getModData()[BL.KEY_BACTERIA]) or 0;
    return clamp(math.max(known, BL.getWoundsBacteria(body)), 0, 1);
end

function BL.onCharacterDeath(character)
    if isClient() or not character or not instanceof(character, "IsoPlayer") then
        return;
    end
    character:getModData()[BL.KEY_LEVEL] = BL.getInfectionLevel(character);
    character:getModData()[BL.KEY_DURATION] = character:getBodyDamage():getInfectionMortalityDuration();
    character:getModData()[BL.KEY_COLD] = BL.getColdLevel(character);
    character:getModData()[BL.KEY_BACTERIA] = BL.getBacteriaLevel(character);
    character:getModData()[BL.KEY_SEPSIS] = BL.getSepsisLevel(character);
    TCA.BloodType.setTrue(character, TCA.BloodType.getPlayerGroup(character));
end

function BL.getBodyLevel(body)
    if not TCA.isInfected(body) then
        return 0;
    end
    if TCA.isZombieBody(body) then
        return 1;
    end
    local md = body:getModData();
    local stored = tonumber(md[BL.KEY_LEVEL]);
    if not stored then
        stored = 1;
        local cause = TCA.Wounds.getTrueCause(body);
        if cause and cause ~= "infection" then
            stored = ZombRandFloat(0.1, 0.8);
        end
        md[BL.KEY_LEVEL] = stored;
    end
    return clamp(stored, 0, 1);
end

function BL.progressAfterDeath(level, hours, duration)
    if level <= 0 then
        return 0, 1;
    end
    local speed = BL.POSTMORTEM_SPEED / math.max(1, duration);
    local growing = math.min(hours, (1 - level) / speed);
    local final = math.min(1, level + growing * speed);
    local attack = (level + final) / 2 * growing + (hours - growing);
    return final, math.max(BL.HEALTHY_MIN, math.exp(-attack / BL.HEALTHY_DECAY_HOURS));
end

function BL.getBodyInfection(body)
    local duration = tonumber(body:getModData()[BL.KEY_DURATION]) or 0;
    if duration <= 0 then
        duration = BL.DEFAULT_DURATION;
    end
    local hours = TCA.Cold.getEffectiveHours(body, TCA.Cold.DECAY_FACTOR);
    return BL.progressAfterDeath(BL.getBodyLevel(body), hours, duration);
end

function BL.getBodyBloodHours(body)
    if TCA.isZombieBody(body) then
        return math.max(0, TCA.Rot.getVanillaAge(body));
    end
    return TCA.Cold.getEffectiveHours(body, TCA.Cold.DECAY_FACTOR);
end

function BL.getDrawnCount(body)
    return math.floor(tonumber(body:getModData()[BL.KEY_DRAWN]) or 0);
end

function BL.getDrawBlock(body)
    if body:isSkeleton() or BL.getBodyBloodHours(body) >= BL.BODY_MAX_HOURS then
        return "Tooltip_TCA_BloodTooOld";
    end
    if BL.getDrawnCount(body) >= BL.MAX_TUBES then
        return "Tooltip_TCA_BloodDrained";
    end
    return nil;
end

function BL.addItem(character, item)
    local inv = character:getInventory();
    inv:AddItem(item);
    if isServer() then
        sendAddItemToContainer(inv, item);
    end
    return item;
end

function BL.removeItem(item)
    local container = item:getContainer();
    if not container then
        return;
    end
    container:Remove(item);
    if isServer() then
        sendRemoveItemFromContainer(container, item);
    end
end

function BL.createSample(character, data)
    local item = instanceItem(BL.SAMPLE_ITEM);
    if not item then
        return nil;
    end
    local md = item:getModData();
    md["TCA_B_code"] = string.format("%s-%04d", string.char(65 + ZombRand(26)), ZombRand(10000));
    md["TCA_B_origin"] = data.origin;
    md["TCA_B_level"] = data.level;
    md["TCA_B_healthyLeft"] = data.healthyLeft;
    md["TCA_B_bacteria"] = math.max(data.bacteria, data.sepsis);
    md["TCA_B_sepsis"] = data.sepsis;
    md["TCA_B_cold"] = data.cold;
    md["TCA_B_lysis"] = data.lysis;
    md["TCA_B_subject"] = data.subject;
    md["TCA_B_group"] = data.group;
    md["TCA_B_time"] = BL.now();
    md["TCA_B_doses"] = BL.DOSES;
    return BL.addItem(character, item);
end

function BL.drawFromBody(character, body)
    local kit = BL.findConsumable(character, BL.KIT_ITEM);
    if not kit or BL.getDrawBlock(body) then
        return nil;
    end
    kit:UseAndSync();
    local count = BL.getDrawnCount(body);
    local data = {};
    data.level, data.healthyLeft = BL.getBodyInfection(body);
    data.bacteria = BL.getBodyBacteria(body);
    data.sepsis = BL.getBodySepsis(body);
    data.cold = tonumber(body:getModData()[BL.KEY_COLD]) or 0;
    data.lysis = clamp(BL.getBodyBloodHours(body) / BL.BODY_MAX_HOURS, 0, 1);
    data.subject = BL.getBodySubject(body);
    data.group = TCA.BloodType.ensureTrue(body);
    body:getModData()[BL.KEY_DRAWN] = count + 1;
    body:transmitModData();
    return BL.createSample(character, data);
end

function BL.drawFromLiving(character, target, seated)
    local kit = BL.findConsumable(character, BL.KIT_ITEM);
    if not kit or not TCA.Sandbox.isLivingBloodTestAllowed() then
        return nil;
    end
    kit:UseAndSync();
    local data = {};
    data.origin = TCA.Thermometer.getName(target);
    data.level = BL.getInfectionLevel(target);
    data.bacteria = BL.getBacteriaLevel(target);
    data.sepsis = BL.getSepsisLevel(target);
    data.cold = BL.getColdLevel(target);
    data.lysis = 0;
    data.subject = BL.getLivingSubject(target);
    data.group = TCA.BloodType.getPlayerGroup(target);
    local sample = BL.createSample(character, data);
    TCA.Malaise.afterDraw(character, target, seated == true);
    return sample;
end

function BL.getSampleLysis(item)
    local md = item:getModData();
    local age = math.max(0, BL.now() - (tonumber(md["TCA_B_time"]) or BL.now()));
    return clamp((tonumber(md["TCA_B_lysis"]) or 0) + age / BL.TUBE_MAX_HOURS, 0, 1);
end

function BL.rollAbnormal(level, lysis)
    return BL.rollCount(BL.ABNORMAL_MAX * clamp(level, 0, 1) ^ BL.ABNORMAL_EXP * (1 - 0.5 * lysis));
end

function BL.rollBacteria(level)
    return BL.rollCount(BL.BACTERIA_MAX * clamp(level, 0, 1) ^ BL.BACTERIA_EXP);
end

function BL.rollCount(wanted)
    if wanted <= 0 then
        return 0;
    end
    local limit = math.exp(-wanted);
    local product = ZombRandFloat(0, 1);
    local count = 0;
    while product > limit and count < BL.ABNORMAL_LIMIT do
        product = product * ZombRandFloat(0, 1);
        count = count + 1;
    end
    return count;
end

function BL.getOwnerKey(character)
    if isServer() then
        return tostring(character:getOnlineID());
    end
    return tostring(character:getPlayerNum());
end

function BL.canPrepare(character)
    return BL.findConsumable(character, BL.SLIDES_ITEM) ~= nil and BL.findConsumable(character, BL.STAIN_ITEM) ~= nil;
end

function BL.isUsableItem(item)
    local md = item:getModData();
    if item:getFullType() == BL.SMEAR_ITEM then
        return md["TCA_B_seed"] ~= nil;
    end
    return (tonumber(md["TCA_B_doses"]) or 0) >= 1;
end

function BL.useDose(character, sample)
    local md = sample:getModData();
    local doses = math.floor(tonumber(md["TCA_B_doses"]) or 0);
    md["TCA_B_doses"] = doses - 1;
    if doses <= 1 then
        BL.removeItem(sample);
    elseif isServer() then
        syncItemModData(character, sample);
    end
end

function BL.startSmear(character, sampleId)
    local sample = character:getInventory():getItemWithID(sampleId);
    if not sample or sample:getFullType() ~= BL.SAMPLE_ITEM or not BL.canPrepare(character) then
        return false;
    end
    local md = sample:getModData();
    local doses = math.floor(tonumber(md["TCA_B_doses"]) or 0);
    if doses <= 0 then
        return false;
    end
    BL.findConsumable(character, BL.SLIDES_ITEM):UseAndSync();
    BL.findConsumable(character, BL.STAIN_ITEM):UseAndSync();
    local pending = {};
    pending.code = md["TCA_B_code"];
    pending.origin = md["TCA_B_origin"];
    pending.level = tonumber(md["TCA_B_level"]) or 0;
    pending.healthyLeft = tonumber(md["TCA_B_healthyLeft"]) or 1;
    pending.cold = tonumber(md["TCA_B_cold"]) or 0;
    pending.bacteria = tonumber(md["TCA_B_bacteria"]) or 0;
    pending.sepsis = tonumber(md["TCA_B_sepsis"]) or 0;
    pending.lysis = BL.getSampleLysis(sample);
    pending.subject = BL.getSubject(md);
    BL.pending[BL.getOwnerKey(character)] = pending;
    BL.useDose(character, sample);
    return true;
end

function BL.isValidCols(cols)
    return type(cols) == "string" and #cols == BL.COLS and string.find(cols, "[^012]") == nil;
end

function BL.getSmearQuality(cols)
    local good = 0;
    for i = 1, BL.COLS do
        if tonumber(string.sub(cols, i, i)) == BL.COL_GOOD then
            good = good + 1;
        end
    end
    return good / BL.COLS;
end

function BL.getStainQuality(stain)
    if stain < BL.STAIN_MIN then
        return clamp(stain / BL.STAIN_MIN, 0, 1);
    end
    if stain > BL.STAIN_MAX then
        return clamp(1 - (stain - BL.STAIN_MAX) / (BL.STAIN_LIMIT - BL.STAIN_MAX), 0, 1);
    end
    return 1;
end

function BL.getBodySubject(body)
    local md = body:getModData();
    if type(md[BL.KEY_SUBJECT]) ~= "string" then
        md[BL.KEY_SUBJECT] = string.format("c:%d-%06d", math.floor(BL.now()), ZombRand(1000000));
    end
    return md[BL.KEY_SUBJECT];
end

function BL.getLivingSubject(target)
    return "p:" .. TCA.Exam.getObserverKey(target);
end

function BL.getSubject(md)
    if type(md["TCA_B_subject"]) == "string" then
        return md["TCA_B_subject"];
    end
    return "t:" .. tostring(md["TCA_B_code"]);
end

function BL.getRewardKey(character, subject, kind)
    local key = subject .. "/" .. kind;
    if string.sub(subject, 1, 2) == "p:" then
        key = key .. "/" .. TCA.Exam.getObserverKey(character);
    end
    return key;
end

function BL.reward(character, subject, kind, base, care)
    local out = {};
    out.kind = kind;
    out.xp = 0;
    care = clamp(care, 0, 1);
    local rewards = ModData.getOrCreate(BL.REWARDS);
    local key = BL.getRewardKey(character, subject, kind);
    local best = tonumber(rewards[key]) or 0;
    if care < BL.XP_STEP then
        out.reason = "Care";
    elseif care < best + BL.XP_STEP then
        out.reason = "Known";
    else
        out.xp = TCA.Autopsy.giveXp(character, TCA.Sandbox.applyXp(base * (care - best), "blood"));
        if out.xp > 0 then
            rewards[key] = care;
            TCA.Autopsy.notifyXp(character, out.xp);
        elseif character:getPerkLevel(Perks.Doctor) >= 10 then
            out.reason = "Max";
        end
    end
    if isServer() then
        sendServerCommand(character, "TCA", "bloodXp", out);
    elseif TCA_BloodClient then
        TCA_BloodClient.receiveXp(out);
    end
    return out.xp;
end

function BL.finishSmear(character, cols, stain)
    local key = BL.getOwnerKey(character);
    local pending = BL.pending[key];
    stain = tonumber(stain);
    if not pending or not BL.isValidCols(cols) or not stain or stain ~= stain then
        return nil;
    end
    BL.pending[key] = nil;
    stain = clamp(stain, 0, BL.STAIN_LIMIT);
    local item = instanceItem(BL.SMEAR_ITEM);
    if not item then
        return nil;
    end
    local md = item:getModData();
    md["TCA_B_code"] = pending.code;
    md["TCA_B_origin"] = pending.origin;
    md["TCA_B_cols"] = cols;
    md["TCA_B_stain"] = stain;
    md["TCA_B_lysis"] = pending.lysis;
    md["TCA_B_seed"] = 1 + ZombRand(1000000);
    md["TCA_B_bactCount"] = BL.rollBacteria(pending.bacteria);
    md["TCA_B_bacteria"] = pending.bacteria;
    md["TCA_B_sepsis"] = pending.sepsis;
    md["TCA_B_cold"] = pending.cold;
    md["TCA_B_healthyLeft"] = pending.healthyLeft;
    md["TCA_B_count"] = BL.rollAbnormal(pending.level, pending.lysis);
    md["TCA_B_subject"] = pending.subject;
    BL.addItem(character, item);
    BL.reward(character, pending.subject, "smear", BL.XP_SMEAR, BL.getSmearQuality(cols) * BL.getStainQuality(stain));
    return item;
end

function BL.isVerdict(verdict)
    for i = 1, #BL.VERDICTS do
        if BL.VERDICTS[i] == verdict then
            return true;
        end
    end
    return false;
end

function BL.conclude(character, smearId, verdict, coverage, marks, healthy, stage, bactStage)
    local smear = character:getInventory():getItemWithID(smearId);
    if not smear or smear:getFullType() ~= BL.SMEAR_ITEM or not BL.isVerdict(verdict) then
        return false;
    end
    local md = smear:getModData();
    md["TCA_B_verdict"] = verdict;
    md["TCA_B_coverage"] = clamp(math.floor(tonumber(coverage) or 0), 0, 100);
    md["TCA_B_marks"] = clamp(math.floor(tonumber(marks) or 0), 0, 999);
    md["TCA_B_healthy"] = clamp(math.floor(tonumber(healthy) or 0), 0, 999);
    md["TCA_B_stage"] = clamp(math.floor(tonumber(stage) or 0), 0, 3);
    md["TCA_B_bactStage"] = clamp(math.floor(tonumber(bactStage) or 0), 0, 2);
    md["TCA_B_by"] = TCA.Thermometer.getName(character);
    BL.reward(character, BL.getSubject(md), "scope", BL.XP_VERDICT, md["TCA_B_coverage"] / 100);
    if isServer() then
        syncItemModData(character, smear);
    end
    return true;
end

function BL.newRandom(seed)
    local state = math.floor(seed) % 2147483646 + 1;
    local function nextValue()
        state = (state * 48271) % 2147483647;
        return state / 2147483647;
    end
    for i = 1, 3 do
        nextValue();
    end
    return nextValue;
end

function BL.readSmear(item)
    local md = item:getModData();
    local data = {};
    data.code = tostring(md["TCA_B_code"] or "?");
    data.seed = tonumber(md["TCA_B_seed"]) or 1;
    data.stain = tonumber(md["TCA_B_stain"]) or 1;
    data.lysis = tonumber(md["TCA_B_lysis"]) or 0;
    data.count = tonumber(md["TCA_B_count"]) or 0;
    data.corpse = md["TCA_B_origin"] == nil;
    data.healthyLeft = tonumber(md["TCA_B_healthyLeft"]) or 1;
    data.cold = tonumber(md["TCA_B_cold"]) or 0;
    data.bacteria = tonumber(md["TCA_B_bacteria"]) or 0;
    data.sepsis = tonumber(md["TCA_B_sepsis"]) or 0;
    data.bactCount = tonumber(md["TCA_B_bactCount"]) or 0;
    data.cols = md["TCA_B_cols"];
    if not BL.isValidCols(data.cols) then
        data.cols = BL.DEFAULT_COLS;
    end
    data.tiles = {};
    data.placed = {};
    BL.placeCells(data, "abnormal", data.count, data.seed * 7 + 5);
    BL.placeCells(data, "bacteria", data.bactCount, data.seed * 11 + 8);
    if data.healthyLeft < 1 then
        BL.placeSurvivors(data);
    end
    return data;
end

function BL.getColumn(data, tx)
    return tonumber(string.sub(data.cols, tx + 1, tx + 1)) or BL.COL_THIN;
end

function BL.placeSurvivors(data)
    local columns = {};
    for tx = 0, BL.COLS - 1 do
        if BL.getColumn(data, tx) == BL.COL_GOOD then
            table.insert(columns, tx);
        end
    end
    if #columns == 0 then
        return;
    end
    local random = BL.newRandom(data.seed * 19 + 4);
    for i = 1, BL.HEALTHY_KEPT do
        local cell = {};
        cell.kind = BL.pickWhite(data, random);
        if data.sepsis > 0 and i <= BL.TOXIC_KEPT then
            cell.kind = "toxic";
        end
        local tx = columns[1 + math.floor(random() * #columns)];
        cell.x = (tx + 0.1 + 0.8 * random()) * BL.TILE;
        cell.y = 8 + random() * (BL.WORLD_H - 16);
        local key = tx .. "," .. math.floor(cell.y / BL.TILE);
        data.placed[key] = data.placed[key] or {};
        table.insert(data.placed[key], cell);
    end
end

function BL.placeCells(data, kind, count, seed)
    local random = BL.newRandom(seed);
    for i = 1, count do
        local cell = {};
        cell.kind = kind;
        cell.x = 8 + random() * (BL.WORLD_W - 16);
        cell.y = 8 + random() * (BL.WORLD_H - 16);
        local tx = math.floor(cell.x / BL.TILE);
        if BL.getColumn(data, tx) == BL.COL_GOOD then
            local key = tx .. "," .. math.floor(cell.y / BL.TILE);
            data.placed[key] = data.placed[key] or {};
            table.insert(data.placed[key], cell);
        end
    end
end

function BL.addCells(list, random, kind, count, originX, originY)
    for i = 1, count do
        local cell = {};
        cell.kind = kind;
        cell.x = originX + 6 + random() * (BL.TILE - 12);
        cell.y = originY + 6 + random() * (BL.TILE - 12);
        table.insert(list, cell);
    end
end

function BL.roundRandom(random, value)
    local count = math.floor(value);
    if random() < value - count then
        count = count + 1;
    end
    return count;
end

function BL.setAngle(cell, random)
    local angle = random() * math.pi * 2;
    cell.cosA = math.cos(angle);
    cell.sinA = math.sin(angle);
end

function BL.pickWeighted(random, weights, first, last)
    local total = 0;
    for i = first, last do
        total = total + weights[i];
    end
    local pick = random() * total;
    for i = first, last do
        pick = pick - weights[i];
        if pick <= 0 then
            return i;
        end
    end
    return last;
end

function BL.pickVariant(data, cell, random)
    local weights = BL.VARIANTS[cell.kind];
    if cell.kind == "abnormal" then
        local advanced = clamp(data.count / 40, 0, 1);
        if random() < 0.15 + 0.6 * advanced then
            return BL.pickWeighted(random, weights, 1, BL.ABNORMAL_OBVIOUS);
        end
        return BL.pickWeighted(random, weights, BL.ABNORMAL_OBVIOUS + 1, #weights);
    end
    if cell.kind == "redodd" and random() < data.lysis then
        return BL.ECHINOCYTE;
    end
    return BL.pickWeighted(random, weights, 1, #weights);
end

function BL.pickWhite(data, random)
    local kind = BL.pickWhiteType(data, random);
    if kind == "neutrophil" and data.sepsis > 0 and random() < BL.TOXIC_BASE + BL.TOXIC_GROWTH * data.sepsis then
        return "toxic";
    end
    return kind;
end

function BL.pickWhiteType(data, random)
    local total = 0;
    for i = 1, #BL.WHITE_TYPES do
        total = total + BL.WHITE_TYPES[i].weight;
    end
    local extra = total * BL.BACTERIA_WHITE * data.bacteria;
    local pick = random() * (total + extra) - extra;
    for i = 1, #BL.WHITE_TYPES do
        pick = pick - BL.WHITE_TYPES[i].weight;
        if pick <= 0 then
            return BL.WHITE_TYPES[i].kind;
        end
    end
    return "neutrophil";
end

function BL.finishCell(data, tile, cell, random)
    BL.setAngle(cell, random);
    cell.variant = BL.pickVariant(data, cell, random);
    cell.size = 0.85 + 0.3 * random();
    cell.depth = (random() * 2 - 1) * BL.DEPTH_SPREAD;
    cell.light = 0.84 + 0.16 * random();
    local layer = cell.layer or 1 + math.floor(random() * BL.LAYERS);
    table.insert(tile.layers[layer], cell);
end

function BL.assignLayers(data, tile, tx, ty)
    local random = BL.newRandom(data.seed * 17 + tx * 1361 + ty * 5051);
    tile.layers = {};
    for i = 1, BL.LAYERS do
        tile.layers[i] = {};
    end
    for i = 1, #tile.red do
        local cell = tile.red[i];
        cell.kind = "red";
        if random() < BL.ODD_RED + 0.35 * data.lysis then
            cell.kind = "redodd";
        end
        BL.finishCell(data, tile, cell, random);
    end
    for i = 1, #tile.special do
        BL.finishCell(data, tile, tile.special[i], random);
    end
end

function BL.getDensity(data, x, y)
    if not data.densityA then
        local random = BL.newRandom(data.seed * 23 + 11);
        data.densityA = random() * math.pi * 2;
        data.densityB = random() * math.pi * 2;
        data.densityC = random() * math.pi * 2;
    end
    local wave = math.sin(x / 95 + data.densityA) * math.cos(y / 70 + data.densityB);
    return clamp(0.82 + 0.3 * wave + 0.14 * math.sin((x + y) / 37 + data.densityC), 0.3, 1.2);
end

function BL.addRedCell(tile, x, y, layer)
    local cell = {};
    cell.x = x;
    cell.y = y;
    cell.layer = layer;
    table.insert(tile.red, cell);
end

function BL.addRouleau(tile, random, originX, originY)
    local x = originX + random() * BL.TILE;
    local y = originY + random() * BL.TILE;
    local angle = random() * math.pi * 2;
    local bend = (random() - 0.5) * 0.5;
    local count = 4 + math.floor(random() * 4);
    for i = 1, count do
        BL.addRedCell(tile, x, y, math.min(BL.LAYERS, 1 + i));
        x = x + math.cos(angle) * 5.5;
        y = y + math.sin(angle) * 5.5;
        angle = angle + bend;
    end
end

function BL.addSpecials(data, tile, random, key, originX, originY)
    local whole = 1 - 0.5 * data.lysis;
    local healthy = whole * (data.healthyLeft or 1);
    local whites = BL.roundRandom(random, 0.7 * (1 + BL.BACTERIA_WHITE * data.bacteria) * healthy);
    for i = 1, whites do
        BL.addCells(tile.special, random, BL.pickWhite(data, random), 1, originX, originY);
    end
    BL.addCells(tile.special, random, "atypical", BL.roundRandom(random, (BL.ATYPICAL + BL.ATYPICAL_COLD * (data.cold or 0)) * healthy), originX, originY);
    local over = math.max(0, data.stain - BL.STAIN_MAX);
    BL.addCells(tile.special, random, "platelet", BL.roundRandom(random, 4.5 * whole * (1 - BL.SEPSIS_PLATELETS * data.sepsis)), originX, originY);
    BL.addCells(tile.special, random, "inclusion", BL.roundRandom(random, 0.5), originX, originY);
    BL.addCells(tile.special, random, "smudge", BL.roundRandom(random, 0.12 + 0.9 * data.lysis), originX, originY);
    BL.addCells(tile.special, random, "debris", BL.roundRandom(random, 0.2), originX, originY);
    BL.addCells(tile.special, random, "deposit", BL.roundRandom(random, 0.35 + over * 5 + data.lysis), originX, originY);
    local placed = data.placed[key];
    if placed then
        for i = 1, #placed do
            table.insert(tile.special, placed[i]);
        end
    end
end

function BL.getTile(data, tx, ty)
    if tx < 0 or ty < 0 or tx >= BL.COLS or ty >= BL.ROWS then
        return nil;
    end
    local key = tx .. "," .. ty;
    if data.tiles[key] then
        return data.tiles[key];
    end
    local random = BL.newRandom(data.seed * 31 + tx * 977 + ty * 7919);
    local column = BL.getColumn(data, tx);
    local tile = {};
    tile.column = column;
    tile.red = {};
    tile.special = {};
    local keep = 0.85 - 0.5 * data.lysis;
    local layers = 1;
    if column == BL.COL_THIN then
        keep = keep * 0.15;
    elseif column == BL.COL_THICK then
        layers = 2;
        keep = 1;
    end
    local originX = tx * BL.TILE;
    local originY = ty * BL.TILE;
    for layer = 1, layers do
        for gx = 0, 7 do
            for gy = 0, 5 do
                local roll = random();
                local x = originX + (gx + random()) * BL.TILE / 8;
                local y = originY + (gy + random()) * BL.TILE / 6;
                if roll < keep * BL.getDensity(data, x, y) then
                    BL.addRedCell(tile, x, y, nil);
                end
            end
        end
    end
    if column == BL.COL_GOOD then
        for i = 1, BL.roundRandom(random, 0.45) do
            BL.addRouleau(tile, random, originX, originY);
        end
        BL.addSpecials(data, tile, random, key, originX, originY);
    end
    BL.assignLayers(data, tile, tx, ty);
    data.tiles[key] = tile;
    return tile;
end

function BL.getFocusAt(data, x, y)
    if not data.focusA then
        local random = BL.newRandom(data.seed * 13 + 3);
        data.focusBase = 12 + random() * 76;
        data.focusA = (random() * 2 - 1) * 26;
        data.focusB = (random() * 2 - 1) * 12;
    end
    return clamp(data.focusBase + data.focusA * (x / BL.WORLD_W - 0.5) + data.focusB * (y / BL.WORLD_H - 0.5), 4, 96);
end

function BL.getColumnLimits(level)
    local tolerance = 1 + BL.LEVEL_TOLERANCE * (level or 0);
    return BL.COL_MIN_MS / tolerance, BL.COL_MAX_MS * tolerance;
end

function BL.countColumns(cols, wanted)
    local count = 0;
    for i = 1, BL.COLS do
        if tonumber(string.sub(cols, i, i)) == wanted then
            count = count + 1;
        end
    end
    return count;
end

function BL.getStainVisibility(stain)
    return clamp(stain / BL.STAIN_MIN, 0, 1) ^ BL.STAIN_VISIBLE_EXP;
end

function BL.getStainKey(stain)
    if stain < BL.STAIN_MIN then
        return "IGUI_TCA_BloodStainPale";
    elseif stain > BL.STAIN_MAX then
        return "IGUI_TCA_BloodStainDark";
    end
    return "IGUI_TCA_BloodStainGood";
end

function BL.classifyColumn(ms, level)
    local minMs, maxMs = BL.getColumnLimits(level);
    if ms < minMs then
        return BL.COL_THIN;
    end
    if ms > maxMs then
        return BL.COL_THICK;
    end
    return BL.COL_GOOD;
end

function BL.onClientCommand(module, command, player, args)
    if module ~= "TCA" or not player or not args then
        return;
    end
    if command == "bloodStart" then
        BL.startSmear(player, tonumber(args.id) or -1);
    elseif command == "bloodFinish" then
        local item = BL.finishSmear(player, args.cols, args.stain);
        local out = {};
        out.id = item and item:getID() or -1;
        sendServerCommand(player, "TCA", "bloodSmear", out);
    elseif command == "bloodConclude" then
        BL.conclude(player, tonumber(args.id) or -1, args.verdict, args.coverage, args.marks, args.healthy, args.stage, args.bactStage);
    elseif command == "bloodRequest" then
        local target = getPlayerByOnlineID(args.target);
        if target and target ~= player and not target:isDead() and TCA.Sandbox.isLivingBloodTestAllowed() then
            local out = {};
            out.requester = player:getOnlineID();
            BL.consents = BL.consents or {};
            BL.consents[player:getOnlineID()] = { target = target:getOnlineID(), ok = false };
            sendServerCommand(target, "TCA", "bloodRequest", out);
        end
    elseif command == "bloodAnswer" then
        local requester = getPlayerByOnlineID(args.requester);
        local consent = requester and BL.consents and BL.consents[requester:getOnlineID()];
        if consent and consent.target == player:getOnlineID() then
            consent.ok = args.ok == true;
            local out = {};
            out.target = player:getOnlineID();
            out.ok = consent.ok;
            sendServerCommand(requester, "TCA", "bloodAnswer", out);
        end
    end
end

function BL.takeConsent(character, target)
    if not isServer() or character == target then
        return true;
    end
    local consent = BL.consents and BL.consents[character:getOnlineID()];
    if not consent or not consent.ok or consent.target ~= target:getOnlineID() then
        return false;
    end
    BL.consents[character:getOnlineID()] = nil;
    return true;
end

Events.OnClientCommand.Add(BL.onClientCommand);
Events.OnCharacterDeath.Add(BL.onCharacterDeath);
