require "TCA_Blood";
require "TCA_BloodType";

TCA = TCA or {};
TCA.BloodCard = TCA.BloodCard or {};

local K = TCA.BloodCard;
local BL = TCA.Blood;

K.KIT_ITEM = "TCA.BloodGroupKit";
K.CARD_ITEM = "TCA.BloodGroupCard";
K.INVALID = "invalid";

K.WELLS = { "a", "b", "d", "control" };
K.ANTIGENS = { a = "A", b = "B", d = "+" };

K.BLOOD_TOUCH = 0.08;
K.BLOOD_MIN = 0.5;
K.BLOOD_MAX = 1.1;
K.BLOOD_LIMIT = 1.6;
K.BLOOD_MS = 1500;
K.MIX_TOUCH = 0.1;
K.MIX_MIN = 0.85;
K.CARRY = 0.45;

K.READ_MIN = 20;
K.READ_MAX = 60;
K.DRY_SPAN = 30;
K.MAX_SECONDS = 3600;
K.RATE_STILL = 0.35;
K.REACTION = {
    a = { delay = 1, span = 9 },
    b = { delay = 1, span = 9 },
    d = { delay = 6, span = 13 },
};
K.AUTO_LYSIS = 0.6;
K.AUTO_MAX = 0.5;
K.CLEAR = 0.45;
K.FAINT = 0.12;

K.FAULTS = { "s", "S", "w", "x", "k", "n" };
K.XP = 5;

K.pending = K.pending or {};

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v));
end

function K.newWells()
    local wells = {};
    for i = 1, #K.WELLS do
        local well = {};
        well.id = K.WELLS[i];
        well.blood = 0;
        well.drops = 0;
        well.mixed = 0;
        well.amounts = {};
        well.dropped = {};
        well.reused = false;
        wells[i] = well;
    end
    return wells;
end

function K.addBlood(well, amount)
    well.blood = math.min(K.BLOOD_LIMIT, well.blood + amount);
end

function K.addReagent(well, id)
    well.drops = well.drops + 1;
    well.dropped[id] = true;
    well.amounts[id] = math.min(1, (well.amounts[id] or 0) + 1);
end

function K.newStick()
    local stick = {};
    stick.amounts = {};
    stick.well = nil;
    return stick;
end

function K.dipStick(stick, well)
    if stick.well == well then
        return;
    end
    if stick.well then
        well.reused = true;
        for id, amount in pairs(stick.amounts) do
            well.amounts[id] = math.min(1, math.max(well.amounts[id] or 0, amount * K.CARRY));
        end
    end
    stick.well = well;
    stick.amounts = {};
    for id, amount in pairs(well.amounts) do
        stick.amounts[id] = amount;
    end
end

function K.hasAntigen(group, id)
    local antigen = K.ANTIGENS[id];
    return antigen ~= nil and string.find(group, antigen, 1, true) ~= nil;
end

function K.getBloodFactor(blood)
    if blood < K.BLOOD_MIN then
        return 0.3 + 0.7 * blood / K.BLOOD_MIN;
    end
    if blood > K.BLOOD_MAX then
        return 1 - 0.65 * (blood - K.BLOOD_MAX) / (K.BLOOD_LIMIT - K.BLOOD_MAX);
    end
    return 1;
end

function K.getProgress(id, react)
    local speed = K.REACTION[id];
    return clamp((react - speed.delay) / speed.span, 0, 1);
end

function K.getClumps(well, group, lysis, react)
    local best = 0;
    for id, _ in pairs(K.ANTIGENS) do
        local amount = well.amounts[id] or 0;
        if amount > 0 and K.hasAntigen(group, id) then
            best = math.max(best, amount * K.getProgress(id, react));
        end
    end
    local mix = 0.3 + 0.7 * math.min(1, well.mixed / K.MIX_MIN);
    best = best * K.getBloodFactor(well.blood) * mix * (1 - 0.4 * lysis);
    local auto = clamp((lysis - K.AUTO_LYSIS) / (1 - K.AUTO_LYSIS), 0, 1) * K.AUTO_MAX;
    return clamp(math.max(best, auto * K.getProgress("a", react)), 0, 1);
end

function K.getDryness(seconds)
    return clamp((seconds - K.READ_MAX) / K.DRY_SPAN, 0, 1);
end

function K.getFaults(well)
    local faults = "";
    if well.blood < K.BLOOD_MIN then
        faults = faults .. "s";
    elseif well.blood > K.BLOOD_MAX then
        faults = faults .. "S";
    end
    if not well.dropped[well.id] then
        faults = faults .. "w";
    else
        for id, _ in pairs(well.dropped) do
            if id ~= well.id and not string.find(faults, "x", 1, true) then
                faults = faults .. "x";
            end
        end
    end
    if well.reused then
        faults = faults .. "k";
    end
    if well.mixed < K.MIX_MIN then
        faults = faults .. "n";
    end
    return faults;
end

function K.encodeFaults(wells)
    local text = "";
    for i = 1, #wells do
        text = text .. K.getFaults(wells[i]) .. ";";
    end
    return text;
end

function K.splitFields(text)
    local fields = {};
    if type(text) ~= "string" or #text > 80 then
        return fields;
    end
    local from = 1;
    while true do
        local stop = string.find(text, ";", from, true);
        if not stop then
            break
        end
        table.insert(fields, string.sub(text, from, stop - 1));
        from = stop + 1;
    end
    return fields;
end

function K.isValidFaults(text)
    local fields = K.splitFields(text);
    if #fields ~= #K.WELLS then
        return false;
    end
    for i = 1, #fields do
        if string.find(fields[i], "[^sSwxkn]") then
            return false;
        end
    end
    return true;
end

function K.encodeClumps(list)
    local text = "";
    for i = 1, #list do
        text = text .. tostring(math.floor(list[i] * 100 + 0.5)) .. ";";
    end
    return text;
end

function K.decodeClumps(text)
    local fields = K.splitFields(text);
    local list = {};
    for i = 1, #K.WELLS do
        local value = tonumber(fields[i]) or 0;
        if value ~= value then
            value = 0;
        end
        list[i] = clamp(value / 100, 0, 1);
    end
    return list;
end

function K.getTimingKey(seconds)
    if seconds < K.READ_MIN then
        return "IGUI_TCA_CardTimeEarly";
    elseif seconds > K.READ_MAX then
        return "IGUI_TCA_CardTimeLate";
    end
    return "IGUI_TCA_CardTimeGood";
end

function K.getCare(faults, seconds)
    local fields = K.splitFields(faults);
    local clean = 0;
    for i = 1, #fields do
        if fields[i] == "" then
            clean = clean + 1;
        end
    end
    local care = clean / #K.WELLS;
    if seconds < K.READ_MIN or seconds > K.READ_MAX then
        care = care * 0.5;
    end
    return care;
end

function K.getSampleGroup(sample)
    local md = sample:getModData();
    if not TCA.BloodType.isGroup(md["TCA_B_group"]) then
        return nil;
    end
    return md["TCA_B_group"];
end

function K.canStart(character, sample)
    if not sample or sample:getFullType() ~= BL.SAMPLE_ITEM or not K.getSampleGroup(sample) then
        return false;
    end
    if math.floor(tonumber(sample:getModData()["TCA_B_doses"]) or 0) <= 0 then
        return false;
    end
    return BL.findConsumable(character, K.KIT_ITEM) ~= nil;
end

function K.start(character, sampleId)
    local sample = character:getInventory():getItemWithID(sampleId);
    if not K.canStart(character, sample) then
        return false;
    end
    BL.findConsumable(character, K.KIT_ITEM):UseAndSync();
    local md = sample:getModData();
    local pending = {};
    pending.code = md["TCA_B_code"];
    pending.origin = md["TCA_B_origin"];
    pending.xp = md["TCA_B_xpGroup"] == true;
    K.pending[BL.getOwnerKey(character)] = pending;
    md["TCA_B_xpGroup"] = false;
    BL.useDose(character, sample);
    return true;
end

function K.isReading(reading)
    return reading == K.INVALID or TCA.BloodType.isGroup(reading);
end

function K.conclude(character, args)
    local key = BL.getOwnerKey(character);
    local pending = K.pending[key];
    local seconds = tonumber(args.seconds);
    if not pending or not K.isReading(args.reading) or not K.isValidFaults(args.faults) or not seconds or seconds ~= seconds then
        return nil;
    end
    K.pending[key] = nil;
    seconds = clamp(math.floor(seconds), 0, K.MAX_SECONDS);
    local item = instanceItem(K.CARD_ITEM);
    if not item then
        return nil;
    end
    local md = item:getModData();
    md["TCA_B_code"] = pending.code;
    md["TCA_B_origin"] = pending.origin;
    md["TCA_B_reading"] = args.reading;
    md["TCA_B_faults"] = args.faults;
    md["TCA_B_clumps"] = K.encodeClumps(K.decodeClumps(args.clumps));
    md["TCA_B_seconds"] = seconds;
    md["TCA_B_seed"] = clamp(math.floor(tonumber(args.seed) or 1), 1, 1000000);
    md["TCA_B_by"] = TCA.Thermometer.getName(character);
    BL.addItem(character, item);
    if pending.xp then
        BL.rewardXp(character, K.XP * K.getCare(args.faults, seconds));
    end
    return item;
end

function K.onClientCommand(module, command, player, args)
    if module ~= "TCA" or not player or not args then
        return;
    end
    if command == "cardStart" then
        K.start(player, tonumber(args.id) or -1);
    elseif command == "cardConclude" then
        K.conclude(player, args);
    end
end

Events.OnClientCommand.Add(K.onClientCommand);
