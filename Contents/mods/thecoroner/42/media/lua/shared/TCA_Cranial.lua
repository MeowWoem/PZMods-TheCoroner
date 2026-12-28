require "TCA_Shared";
require "TCA_Autopsy";
require "TCA_Wounds";
require "TCA_Sandbox";
require "TCA_Shave";
require "TimedActions/TCA_AutopsyResultAction";

TCA.Cranial = TCA.Cranial or {};
local C = TCA.Cranial;

C.CANVAS = { x1 = -50, y1 = 161, x2 = 50, y2 = 261 };
C.CENTER_X = 0;
C.CENTER_Y = 211;

C.TEXTURE_SKULL = "media/textures/cranial/cranial_step1_skull.png";
C.TEXTURE_DURA = "media/textures/cranial/cranial_step2_dura.png";
C.TEXTURE_BRAIN = "media/textures/cranial/cranial_step3_brain.png";
C.TEXTURE_EMPTY = "media/textures/cranial/cranial_step4_empty.png";

C.HEAD = { rx = 24, ry = 32 };
C.SAW_LINE = { rx = 19.5, ry = 26.5 };

C.CAP = { id = "cap", texture = "media/textures/cranial/cranial_piece_cap.png", x = -25, y = 179.75, w = 50, h = 62.5, rx = 19.5, ry = 26.5 };

C.DURA = {
    id = "dura", rx = 18, ry = 25,
    attaches = {
        { ax = 0, ay = 233, bx = 0, by = 211 },
        { ax = 0, ay = 189, bx = 0, by = 211 },
        { ax = -16, ay = 211, bx = 0, by = 211 },
        { ax = 16, ay = 211, bx = 0, by = 211 },
    },
};

C.BRAIN = {
    id = "brain", texture = "media/textures/cranial/cranial_piece_brain.png", x = -25, y = 179.75, w = 50, h = 62.5, rx = 17.5, ry = 24,
    attaches = {
        { ax = -8, ay = 190.5, bx = -1.5, by = 188.5 },
        { ax = 8, ay = 190.5, bx = 1.5, by = 188.5 },
        { ax = -16.5, ay = 212, bx = -14, by = 223 },
        { ax = 16.5, ay = 212, bx = 14, by = 223 },
        { ax = -6, ay = 233, bx = 6, by = 233 },
    },
};

C.INCISION = {
    { ax = -24, ay = 211, bx = 0, by = 211, length = 24 },
    { ax = 24, ay = 211, bx = 0, by = 211, length = 24 },
};

C.SECTORS = 12;
C.OPEN_DONE = 0.99;

C.STEP_CLOSED = 0;
C.STEP_INCISED = 1;
C.STEP_OPENED = 2;
C.STEP_CAP = 3;
C.STEP_DURA = 4;
C.STEP_DONE = 5;

C.XP_INCISION_MIN = 5;
C.XP_INCISION_MAX = 25;
C.XP_OPEN = 4;
C.XP_PER_SECTOR = 1.5;
C.XP_CAP = 2;
C.XP_DURA = 2;
C.XP_BRAIN = 6;

C.BRAIN_ITEM = "TCA.Organ_brain";
C.CAP_ITEM = "TCA.SkullCap";
C.HEAD_PARTS = { "Head" };
C.HEAD_LOCATIONS = {
    ItemBodyLocation.HAT,
    ItemBodyLocation.FULL_HAT,
    ItemBodyLocation.FULL_SUIT_HEAD,
    ItemBodyLocation.FULL_SUIT_HEAD_SCBA,
    ItemBodyLocation.JACKET_HAT,
    ItemBodyLocation.JACKET_HAT_BULKY,
    ItemBodyLocation.SWEATER_HAT,
    ItemBodyLocation.MASK_FULL,
};
C.MAX_PATH_LENGTH = 10000;

C.KEYS = { "TCA_C_step", "TCA_C_seg", "TCA_C_prog", "TCA_C_paths", "TCA_C_acc", "TCA_C_accN", "TCA_C_front", "TCA_C_rear", "TCA_C_tears", "TCA_C_saw", "TCA_C_attach", "TCA_C_dmg", "TCA_C_cuts", "TCA_C_edge", "TCA_C_blade" };
C.FIELDS = { "step", "segIndex", "segProgress", "paths", "accuracy", "accSamples", "front", "rear", "tears", "saw", "attach", "damage", "cuts" };

local function clamp(v, lo, hi)
    v = tonumber(v) or 0;
    if v < lo then
        return lo;
    end
    if v > hi then
        return hi;
    end
    return v;
end

function C.getSawPoint(angle)
    return C.CENTER_X + math.cos(angle) * C.SAW_LINE.rx, C.CENTER_Y + math.sin(angle) * C.SAW_LINE.ry;
end

function C.getSectorAngle(index, progress)
    return -math.pi / 2 + (index - 1 + progress) * 2 * math.pi / C.SECTORS;
end

function C.contains(piece, x, y)
    local dx = (x - C.CENTER_X) / piece.rx;
    local dy = (y - C.CENTER_Y) / piece.ry;
    return dx * dx + dy * dy <= 1;
end

function C.getFraction(segIndex, segProgress)
    local done = math.min(segIndex - 1, #C.INCISION);
    if done >= #C.INCISION then
        return 1;
    end
    return (done + segProgress) / #C.INCISION;
end

function C.encodePaths(paths)
    local blocks = {};
    for i = 1, #C.INCISION do
        local pts = {};
        for _, pt in ipairs(paths[i] or {}) do
            table.insert(pts, string.format("%.1f,%.1f", pt.x, pt.y));
        end
        blocks[i] = table.concat(pts, ";");
    end
    return table.concat(blocks, "|");
end

function C.decodePaths(str)
    local paths = {};
    for i = 1, #C.INCISION do
        paths[i] = {};
    end
    if not str or str == "" then
        return paths;
    end
    local index = 1;
    for block in string.gmatch(str .. "|", "([^|]*)|") do
        if index > #C.INCISION then
            break
        end
        for xs, ys in string.gmatch(block, "([%-%d%.]+),([%-%d%.]+)") do
            table.insert(paths[index], { x = tonumber(xs), y = tonumber(ys) });
        end
        index = index + 1;
    end
    return paths;
end

function C.decodeSaw(str)
    local saw = {};
    str = tostring(str or "");
    for i = 1, C.SECTORS do
        saw[i] = string.sub(str, i, i) == "1";
    end
    return saw;
end

function C.encodeSaw(saw)
    local chars = {};
    for i = 1, C.SECTORS do
        if saw[i] then
            chars[i] = "1";
        else
            chars[i] = "0";
        end
    end
    return table.concat(chars);
end

function C.countSaw(saw)
    local count = 0;
    for i = 1, C.SECTORS do
        if saw[i] then
            count = count + 1;
        end
    end
    return count;
end

function C.getStep(body)
    return math.floor(tonumber(body:getModData()["TCA_C_step"]) or C.STEP_CLOSED);
end

function C.getState(body)
    local state = { step = C.STEP_CLOSED, segIndex = 1, segProgress = 0, paths = "", accuracy = 0, accSamples = 0, front = 0, rear = 0, tears = 0, saw = "", attach = "", damage = 0, cuts = 0, edge = 1, blade = 1 };
    if not body then
        return state;
    end
    local md = body:getModData();
    state.step = C.getStep(body);
    state.segIndex = math.floor(tonumber(md["TCA_C_seg"]) or 1);
    state.segProgress = tonumber(md["TCA_C_prog"]) or 0;
    state.paths = md["TCA_C_paths"] or "";
    state.accuracy = tonumber(md["TCA_C_acc"]) or 0;
    state.accSamples = math.floor(tonumber(md["TCA_C_accN"]) or 0);
    state.front = tonumber(md["TCA_C_front"]) or 0;
    state.rear = tonumber(md["TCA_C_rear"]) or 0;
    state.tears = math.floor(tonumber(md["TCA_C_tears"]) or 0);
    state.saw = md["TCA_C_saw"] or "";
    state.attach = md["TCA_C_attach"] or "";
    state.damage = math.floor(tonumber(md["TCA_C_dmg"]) or 0);
    state.cuts = math.floor(tonumber(md["TCA_C_cuts"]) or 0);
    state.edge = tonumber(md["TCA_C_edge"]) or 1;
    state.blade = math.floor(tonumber(md["TCA_C_blade"]) or 1);
    return state;
end

function C.getStageFor(step, sawCount)
    if step < C.STEP_INCISED then
        return "incision";
    elseif step < C.STEP_OPENED then
        return "open";
    elseif step < C.STEP_CAP then
        if sawCount >= C.SECTORS then
            return "cap";
        end
        return "saw";
    elseif step < C.STEP_DURA then
        return "dura";
    elseif step < C.STEP_DONE then
        return "brain";
    end
    return "done";
end

function C.getStage(body)
    return C.getStageFor(C.getStep(body), C.countSaw(C.decodeSaw(body:getModData()["TCA_C_saw"])));
end

function C.findSaw(character)
    local A = TCA.Autopsy;
    local inv = character:getInventory();
    for _, def in ipairs(A.RIB_TOOLS) do
        if def.id ~= "cutter" then
            local item = A.findRibToolItem(inv, def);
            if item then
                return item, def.mode, def;
            end
        end
    end
    return nil, nil, nil;
end

function C.hasToolForStage(character, stage)
    local A = TCA.Autopsy;
    if stage == "incision" then
        return A.findIncisionTool(character) ~= nil;
    elseif stage == "open" then
        return A.findForceps(character) ~= nil;
    elseif stage == "saw" then
        return C.findSaw(character) ~= nil;
    elseif stage == "dura" or stage == "brain" then
        return A.findScalpel(character) ~= nil;
    end
    return stage == "cap";
end

function C.getMissingToolKey(stage)
    if stage == "incision" then
        return "Tooltip_TCA_NeedBlade";
    elseif stage == "open" then
        return "Tooltip_TCA_NeedForceps";
    elseif stage == "saw" then
        return "Tooltip_TCA_NeedSkullSaw";
    end
    return "Tooltip_TCA_NeedScalpel";
end

function C.isHeadLocation(location)
    for _, wanted in ipairs(C.HEAD_LOCATIONS) do
        if location == wanted then
            return true;
        end
    end
    return false;
end

function C.getBlockingClothing(body)
    local covering = TCA.Autopsy.getBlockingClothing(body, C.HEAD_PARTS);
    if covering then
        return covering;
    end
    local worn = body:getWornItems();
    if not worn then
        return nil;
    end
    for i = 0, worn:size() - 1 do
        local item = worn:getItemByIndex(i);
        if item and (C.isHeadLocation(worn:getLocation(item)) or TCA.Compat.WAFB.isWig(item)) and not TCA.Wounds.shouldKeepWornItem(item) then
            return item;
        end
    end
    return nil;
end

local function getActiveZVV()
    local Z = TCA.Compat and TCA.Compat.ZVV;
    if Z and Z.isActive and Z.isActive() then
        return Z;
    end
    return nil;
end

function C.isBrainTakenElsewhere(body)
    if C.getStep(body) >= C.STEP_DONE then
        return false;
    end
    if TCA.Wounds.isHeadMissing(body) then
        return true;
    end
    local Z = getActiveZVV();
    return Z ~= nil and Z.isPartTaken(body, "brain") == true;
end

function C.clear(body)
    local md = body:getModData();
    for _, key in ipairs(C.KEYS) do
        md[key] = nil;
    end
end

function C.getDebugPaths()
    local paths = {};
    for i, seg in ipairs(C.INCISION) do
        paths[i] = { { x = seg.ax, y = seg.ay }, { x = seg.bx, y = seg.by } };
    end
    return C.encodePaths(paths);
end

C.DEBUG_LAST = 6;

function C.applyDebugPosition(body, pos)
    pos = math.floor(clamp(pos, 0, C.DEBUG_LAST));
    C.clear(body);
    local md = body:getModData();
    local steps = { C.STEP_INCISED, C.STEP_OPENED, C.STEP_OPENED, C.STEP_CAP, C.STEP_DURA, C.STEP_DONE };
    if pos >= 1 then
        md["TCA_C_step"] = steps[pos];
        md["TCA_C_seg"] = #C.INCISION + 1;
        md["TCA_C_paths"] = C.getDebugPaths();
        md["TCA_C_acc"] = 1;
        md["TCA_C_accN"] = 1;
    end
    if pos >= 2 then
        md["TCA_C_front"] = 1;
        md["TCA_C_rear"] = 1;
    end
    if pos >= 3 then
        md["TCA_C_saw"] = string.rep("1", C.SECTORS);
    end
    body:transmitModData();
end

local function applyIncision(character, body, r)
    local A = TCA.Autopsy;
    local tool, def = A.findIncisionTool(character);
    if not tool then
        return 0;
    end
    local md = body:getModData();
    local stored = C.getState(body);
    local count = #C.INCISION;
    local segIndex = math.floor(clamp(r.segIndex, 1, count + 1));
    local segProgress = clamp(r.segProgress, 0, 1);
    local accuracy = clamp(r.accuracy, 0, 1);
    local delta = C.getFraction(segIndex, segProgress) - C.getFraction(stored.segIndex, stored.segProgress);
    if delta <= 0 then
        return 0;
    end
    local params = A.getIncisionParams(character, tool, def);
    md["TCA_C_seg"] = segIndex;
    md["TCA_C_prog"] = segProgress;
    md["TCA_C_acc"] = accuracy;
    md["TCA_C_accN"] = math.floor(clamp(r.accSamples, 0, 10000000));
    local paths = tostring(r.paths or "");
    if string.len(paths) <= C.MAX_PATH_LENGTH then
        md["TCA_C_paths"] = paths;
    end
    if params.tearMul < stored.edge then
        md["TCA_C_edge"] = math.floor(params.tearMul * 1000 + 0.5) / 1000;
    end
    if params.rank > stored.blade then
        md["TCA_C_blade"] = params.rank;
    end
    for i = stored.segIndex, segIndex - 1 do
        A.wearBlade(tool, def);
    end
    if segIndex > count then
        md["TCA_C_step"] = C.STEP_INCISED;
    end
    return (C.XP_INCISION_MIN + (C.XP_INCISION_MAX - C.XP_INCISION_MIN) * accuracy) * delta * params.xpMul;
end

local function applyOpen(character, body, r)
    if not TCA.Autopsy.findForceps(character) then
        return 0;
    end
    local md = body:getModData();
    local stored = C.getState(body);
    md["TCA_C_front"] = clamp(r.front, 0, 1);
    md["TCA_C_rear"] = clamp(r.rear, 0, 1);
    md["TCA_C_tears"] = math.max(stored.tears, math.floor(clamp(r.tears, 0, 100000)));
    if md["TCA_C_front"] >= C.OPEN_DONE and md["TCA_C_rear"] >= C.OPEN_DONE then
        md["TCA_C_step"] = C.STEP_OPENED;
        return C.XP_OPEN;
    end
    return 0;
end

local function applySaw(character, body, r)
    local tool, mode, def = C.findSaw(character);
    if not tool then
        return 0;
    end
    local md = body:getModData();
    local stored = C.decodeSaw(md["TCA_C_saw"]);
    local sent = C.decodeSaw(r.saw);
    local added = 0;
    for i = 1, C.SECTORS do
        if sent[i] and not stored[i] then
            stored[i] = true;
            added = added + 1;
        end
    end
    if added == 0 then
        return 0;
    end
    md["TCA_C_saw"] = C.encodeSaw(stored);
    if def.needsCharge then
        TCA.Autopsy.useCharge(tool, added);
    end
    return C.XP_PER_SECTOR * (def.xpMul or 1) * added;
end

local function giveItem(character, body, fullType, damage, pathology)
    local giver = { character = character };
    TCA_AutopsyResultAction.giveBodyItem(giver, body, fullType, damage, pathology);
end

local function applyCap(character, body)
    if C.countSaw(C.decodeSaw(body:getModData()["TCA_C_saw"])) < C.SECTORS then
        return 0;
    end
    body:getModData()["TCA_C_step"] = C.STEP_CAP;
    giveItem(character, body, C.CAP_ITEM);
    return C.XP_CAP;
end

local function applyAttach(character, body, r, piece)
    local A = TCA.Autopsy;
    if not A.findScalpel(character) then
        return false;
    end
    local md = body:getModData();
    local count = #piece.attaches;
    local stored = A.decodeAttach(md["TCA_C_attach"], count);
    local sent = A.decodeAttach(r.attach, count);
    for i = 1, count do
        stored[i] = math.max(stored[i], sent[i]);
    end
    md["TCA_C_attach"] = A.encodeAttach(stored);
    return true;
end

local function applyBrain(character, body)
    local md = body:getModData();
    TCA.Wounds.ensureBullets(body, TCA.Autopsy.getOrganState(body).done);
    md["TCA_C_step"] = C.STEP_DONE;
    md["TCA_C_attach"] = nil;
    local damage = math.floor(tonumber(md["TCA_C_dmg"]) or 0);
    giveItem(character, body, C.BRAIN_ITEM, damage, TCA.Wounds.getOrganPathology(body, C.BRAIN.id));
    TCA.Wounds.notifyBullets(character, TCA.Wounds.takeBullets(body, C.BRAIN.id, character));
    local Z = getActiveZVV();
    if Z then
        Z.markPart(body, "brain");
    end
    return C.XP_BRAIN;
end

function C.applyResult(character, tableObject, r)
    local A = TCA.Autopsy;
    local body = TCA.findBodyOnTable(tableObject);
    if not body or not r or C.getBlockingClothing(body) or TCA.Shave.hasHair(body) or C.isBrainTakenElsewhere(body) then
        return false;
    end
    local md = body:getModData();
    local target = math.floor(clamp(r.step, C.STEP_CLOSED, C.STEP_DONE));
    local xp = 0;
    md["TCA_C_dmg"] = math.max(math.floor(clamp(r.damage, 0, 100000)), math.floor(tonumber(md["TCA_C_dmg"]) or 0));
    md["TCA_C_cuts"] = math.max(math.floor(clamp(r.cuts, 0, 100000)), math.floor(tonumber(md["TCA_C_cuts"]) or 0));
    if C.getStep(body) == C.STEP_CLOSED then
        xp = xp + applyIncision(character, body, r);
    end
    if C.getStep(body) == C.STEP_INCISED then
        xp = xp + applyOpen(character, body, r);
    end
    if C.getStep(body) == C.STEP_OPENED then
        xp = xp + applySaw(character, body, r);
        if target >= C.STEP_CAP then
            xp = xp + applyCap(character, body);
        end
    end
    if C.getStep(body) == C.STEP_CAP then
        if target >= C.STEP_DURA and A.findScalpel(character) then
            md["TCA_C_step"] = C.STEP_DURA;
            md["TCA_C_attach"] = nil;
            xp = xp + C.XP_DURA;
        elseif target == C.STEP_CAP then
            applyAttach(character, body, r, C.DURA);
        end
    end
    if C.getStep(body) == C.STEP_DURA then
        if target >= C.STEP_DONE and A.findScalpel(character) then
            xp = xp + applyBrain(character, body);
        elseif target == C.STEP_DURA then
            applyAttach(character, body, r, C.BRAIN);
        end
    end
    body:transmitModData();
    xp = TCA.Sandbox.applyXp(xp, "autopsy");
    if xp > 0 then
        xp = A.giveXp(character, xp);
        A.notifyXp(character, xp);
    end
    return true;
end
