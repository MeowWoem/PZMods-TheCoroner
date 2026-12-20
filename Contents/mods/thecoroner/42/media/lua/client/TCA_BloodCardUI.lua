require "ISUI/ISPanel";
require "TCA_BloodCard";
require "TCA_BloodSound";
require "TCA_BloodNoticeUI";
require "TCA_UIDrag";
require "TCA_UIScale";

TCA_BloodCardUI = ISPanel:derive("TCA_BloodCardUI");

TCA_BloodCardUI.WIDTH = 800;
TCA_BloodCardUI.HEIGHT = 590;
TCA_BloodCardUI.VIEW_W = 540;
TCA_BloodCardUI.CARD_W = 500;
TCA_BloodCardUI.CARD_RATIO = 0.42;
TCA_BloodCardUI.WELL_X = { 0.14, 0.38, 0.62, 0.86 };
TCA_BloodCardUI.WELL_Y = 0.6;
TCA_BloodCardUI.WELL_R = 0.094;
TCA_BloodCardUI.GAUGE_LEVEL = 6;
TCA_BloodCardUI.GRAINS = 90;
TCA_BloodCardUI.CLUSTERS = { a = 9, b = 9, d = 17, control = 13 };
TCA_BloodCardUI.CLUMP_VARIANTS = 4;
TCA_BloodCardUI.STIR_TURNS = 16;
TCA_BloodCardUI.ROCK_RANGE = 16;
TCA_BloodCardUI.ROCK_SPEED = 0.12;
TCA_BloodCardUI.ROCK_SMOOTH_MS = 350;
TCA_BloodCardUI.DROP_MS = 320;
TCA_BloodCardUI.STIR_SOUND_MS = 120;
TCA_BloodCardUI.BOTTLE_W = 54;
TCA_BloodCardUI.BOTTLE_H = 108;
TCA_BloodCardUI.HELD_LIFT = 20;

TCA_BloodCardUI.REAGENT_COLORS = {
    a = { r = 0.16, g = 0.36, b = 0.86 },
    b = { r = 0.93, g = 0.79, b = 0.14 },
    d = { r = 0.78, g = 0.84, b = 0.86 },
    control = { r = 0.78, g = 0.84, b = 0.86 },
};

TCA_BloodCardUI.FAULT_KEYS = {
    s = "IGUI_TCA_CardFaultLittle",
    S = "IGUI_TCA_CardFaultMuch",
    w = "IGUI_TCA_CardFaultWrong",
    x = "IGUI_TCA_CardFaultMixed",
    k = "IGUI_TCA_CardFaultStick",
    n = "IGUI_TCA_CardFaultStir",
};

TCA_BloodCardUI.TEXTURES = {
    card = "media/textures/blood/card_base.png",
    liquid = "media/textures/blood/card_liquid.png",
    stick = "media/textures/blood/card_stick.png",
    sticks = "media/textures/blood/card_sticks.png",
    pipette = "media/textures/blood/card_pipette.png",
    drop = "media/textures/blood/card_drop.png",
    bottle_a = "media/textures/blood/card_bottle_a.png",
    bottle_b = "media/textures/blood/card_bottle_b.png",
    bottle_d = "media/textures/blood/card_bottle_d.png",
    bottle_control = "media/textures/blood/card_bottle_control.png",
};

TCA_BloodCardUI.STEP_TEXTS = {
    blood = { "IGUI_TCA_CardHintBlood1", "IGUI_TCA_CardHintBlood2" },
    reagent = { "IGUI_TCA_CardHintReagent1", "IGUI_TCA_CardHintReagent2" },
    mix = { "IGUI_TCA_CardHintMix1", "IGUI_TCA_CardHintMix2" },
    read = { "IGUI_TCA_CardRule1", "IGUI_TCA_CardRule2", "IGUI_TCA_CardRule3", "IGUI_TCA_CardRule4" },
};

TCA_BloodCardUI.CONTROL_TEXTS = {
    blood = "IGUI_TCA_CardHintBlood3",
    reagent = "IGUI_TCA_CardHintReagent3",
    mix = "IGUI_TCA_CardHintMix3",
};

TCA_BloodCardUI.INSTRUCTIONS = {
    blood = "IGUI_TCA_CardDoBlood",
    reagent = "IGUI_TCA_CardDoReagent",
    mix = "IGUI_TCA_CardDoMix",
    read = "IGUI_TCA_CardDoRead",
};

TCA_BloodCardUI.NEXT_STAGE = { blood = "reagent", reagent = "mix", mix = "read" };

local BL = TCA.Blood;
local BS = TCA.BloodSound;
local K = TCA.BloodCard;

local GOOD = { r = 0.35, g = 0.95, b = 0.45 };
local BAD = { r = 1, g = 0.45, b = 0.35 };
local PLAIN = { r = 0.8, g = 0.8, b = 0.8 };

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v));
end

local function mix(a, b, t)
    return a + (b - a) * t;
end

function TCA_BloodCardUI.getReadingText(reading)
    if reading == K.INVALID then
        return getText("IGUI_TCA_CardInvalid");
    end
    return tostring(reading or "?");
end

function TCA_BloodCardUI.getWellText(id)
    return getText("IGUI_TCA_CardWell_" .. id);
end

function TCA_BloodCardUI:initialise()
    ISPanel.initialise(self);
    TCA_UIScale.apply(self, self.uiScale or 1);
    local k = self.k;
    self.titleY = 10 * k;
    self.instructionsY = self.titleY + self.mediumH + 4 * k;
    self.viewX = 20 * k;
    self.viewY = self.instructionsY + self.smallH + 12 * k;
    self.buttonH = math.max(25 * k, self.smallH + 6);
    self.buttonY = self.height - self.buttonH - 12 * k;
    self.viewW = TCA_BloodCardUI.VIEW_W * k;
    self.viewH = self.buttonY - 12 * k - self.viewY;
    self.panelX = self.viewX + self.viewW + 18 * k;
    self.panelW = self.width - self.panelX - 18 * k;
    self.cardW = TCA_BloodCardUI.CARD_W * k;
    self.cardH = self.cardW * TCA_BloodCardUI.CARD_RATIO;
    self.cardX = self.viewX + (self.viewW - self.cardW) / 2;
    self.cardY = self.viewY + self.viewH - self.cardH - 18 * k;
    self.wellR = self.cardW * TCA_BloodCardUI.WELL_R;
    self.tex = {};
    for name, path in pairs(TCA_BloodCardUI.TEXTURES) do
        self.tex[name] = getTexture(path);
    end
    self.clumpTex = {};
    for i = 1, TCA_BloodCardUI.CLUMP_VARIANTS do
        self.clumpTex[i] = getTexture("media/textures/blood/card_clump_" .. tostring(i) .. ".png");
    end
    self.level = self.character:getPerkLevel(Perks.Doctor);
    self.finished = false;
    self.lastTime = getTimestampMs();
    self.openTime = self.lastTime;
    self.snd = BS.new(self.character);
    self.dt = 0;
    self.rockX = 0;
    self.rockY = 0;
    self.rocking = 0;
    self.wrapped = {};
    local item = self.character:getInventory():getItemWithID(self.itemId);
    if self.isCard then
        self:openCard(item);
    else
        self:openSample(item);
    end
end

function TCA_BloodCardUI:openSample(item)
    self.code = tostring(item:getModData()["TCA_B_code"] or "?");
    self.group = K.getSampleGroup(item);
    self.lysis = BL.getSampleLysis(item);
    self.seed = 1;
    self.bottles = {};
    self.started = false;
    self:loadState(K.cleanState({}));
end

function TCA_BloodCardUI:loadState(state)
    self.wells = state.wells;
    self.stick = K.newStick();
    self.hasStick = state.hasStick;
    local used = self.wells[state.stickWell];
    if used then
        K.dipStick(self.stick, used);
    end
    self.seconds = state.seconds;
    self.react = state.react;
    self.abo = state.abo;
    self.rh = state.rh;
    self.stage = state.stage;
    self:prepareGrains();
end

function TCA_BloodCardUI:getState()
    local state = {};
    state.stage = self.stage;
    state.seconds = self.seconds;
    state.react = self.react;
    state.abo = self.abo;
    state.rh = self.rh;
    state.hasStick = self.hasStick == true;
    state.stickWell = 0;
    for i = 1, #self.wells do
        if self.stick.well == self.wells[i] then
            state.stickWell = i;
        end
    end
    state.wells = self.wells;
    return K.cleanState(state);
end

function TCA_BloodCardUI:saveProgress()
    if self.cardId and K.STAGES[self.stage] then
        TCA_BloodClient.requestCardSave(self.character, self.cardId, self:getState());
    end
end

function TCA_BloodCardUI:onCardReady(id)
    if self.started and not self.cardId then
        self.waitId = id;
    end
end

function TCA_BloodCardUI:updateWaiting()
    if not self.waitId then
        return;
    end
    if self.waitId == -1 then
        self.finished = true;
        return;
    end
    local card = K.findUnfinished(self.character, self.waitId);
    if card then
        self.cardId = self.waitId;
        self.waitId = nil;
        self.seed = tonumber(card:getModData()["TCA_B_seed"]) or 1;
        self.bottles = K.getBottleOrder(self.seed);
        self:prepareGrains();
        self:saveProgress();
        self:updateMainButton();
    end
end

function TCA_BloodCardUI:resumeCard(item)
    local md = item:getModData();
    self.code = tostring(md["TCA_B_code"] or "?");
    self.group = md["TCA_B_group"];
    self.lysis = tonumber(md["TCA_B_lysis"]) or 0;
    self.seed = tonumber(md["TCA_B_seed"]) or 1;
    self.bottles = K.getBottleOrder(self.seed);
    self.started = true;
    self.cardId = item:getID();
    self:loadState(K.cleanState(md[K.KEY_STATE]));
end

function TCA_BloodCardUI:openCard(item)
    if K.isUnfinished(item) then
        self:resumeCard(item);
        return;
    end
    local md = item:getModData();
    self.code = tostring(md["TCA_B_code"] or "?");
    self.seed = tonumber(md["TCA_B_seed"]) or 1;
    self.lysis = 0;
    self.seconds = tonumber(md["TCA_B_seconds"]) or 0;
    self.frozen = K.decodeClumps(md["TCA_B_clumps"]);
    self.reading = md["TCA_B_reading"];
    self.by = md["TCA_B_by"];
    self.wells = K.newWells();
    local faults = K.splitFields(md["TCA_B_faults"]);
    for i = 1, #self.wells do
        self:restoreWell(self.wells[i], faults[i] or "");
    end
    self.stage = "view";
    self:prepareGrains();
end

function TCA_BloodCardUI:restoreWell(well, faults)
    well.blood = 0.8;
    well.mixed = 1;
    if string.find(faults, "s", 1, true) then
        well.blood = 0.3;
    elseif string.find(faults, "S", 1, true) then
        well.blood = 1.4;
    end
    if string.find(faults, "n", 1, true) then
        well.mixed = 0.5;
    end
end

function TCA_BloodCardUI:prepareGrains()
    for i = 1, #self.wells do
        local well = self.wells[i];
        local random = BL.newRandom(self.seed * 13 + i * 7919);
        local clusters = {};
        for c = 1, TCA_BloodCardUI.CLUSTERS[well.id] do
            local angle = random() * math.pi * 2;
            local reach = math.sqrt(random()) * 0.78;
            clusters[c] = { x = math.cos(angle) * reach, y = math.sin(angle) * reach };
        end
        well.grains = {};
        for g = 1, TCA_BloodCardUI.GRAINS do
            local grain = {};
            local angle = random() * math.pi * 2;
            local reach = math.sqrt(random()) * 0.9;
            grain.x = math.cos(angle) * reach;
            grain.y = math.sin(angle) * reach;
            local cluster = clusters[1 + math.floor(random() * #clusters)];
            local spread = random() * 0.12;
            local turn = random() * math.pi * 2;
            grain.cx = cluster.x + math.cos(turn) * spread;
            grain.cy = cluster.y + math.sin(turn) * spread;
            grain.rx = math.cos(angle) * (0.86 + 0.08 * random());
            grain.ry = math.sin(angle) * (0.86 + 0.08 * random());
            grain.size = 0.6 + 0.8 * random();
            grain.order = random();
            grain.tex = 1 + math.floor(random() * TCA_BloodCardUI.CLUMP_VARIANTS);
            well.grains[g] = grain;
        end
    end
end

function TCA_BloodCardUI:createChildren()
    ISPanel.createChildren(self);
    local k = self.k;
    local gap = 6 * k;
    local rowY = self.viewY + self.viewH - self.buttonH * 2 - gap;
    self.aboButtons = {};
    local w = (self.panelW - gap * 3) / 4;
    for i, abo in ipairs({ "A", "B", "AB", "O" }) do
        local button = TCA_UIScale.button(self, self.panelX + (i - 1) * (w + gap), rowY, w, self.buttonH, abo, self, TCA_BloodCardUI.onAbo);
        button.value = abo;
        self:addChild(button);
        table.insert(self.aboButtons, button);
    end
    self.rhButtons = {};
    w = (self.panelW - gap) / 2;
    for i, rh in ipairs({ "+", "-" }) do
        local button = TCA_UIScale.button(self, self.panelX + (i - 1) * (w + gap), rowY + self.buttonH + gap, w, self.buttonH, "Rh " .. rh, self, TCA_BloodCardUI.onRh);
        button.value = rh;
        self:addChild(button);
        table.insert(self.rhButtons, button);
    end
    self.noticeButton = TCA_UIScale.button(self, self.panelX, rowY - self.buttonH - gap * 2, self.panelW, self.buttonH, getText("ContextMenu_TCA_ReadNotice"), self, TCA_BloodCardUI.onNotice);
    self.noticeButton:setEnable(K.canReadNotice(self.character));
    self:addChild(self.noticeButton);
    gap = 8 * k;
    w = (self.width - 40 * k - gap * 3) / 4;
    self.mainButton = TCA_UIScale.button(self, self.viewX, self.buttonY, w * 2 + gap, self.buttonH, "", self, TCA_BloodCardUI.onMain);
    self:addChild(self.mainButton);
    self.invalidButton = TCA_UIScale.button(self, self.viewX + 2 * (w + gap), self.buttonY, w, self.buttonH, getText("IGUI_TCA_CardInvalid"), self, TCA_BloodCardUI.onInvalid);
    self:addChild(self.invalidButton);
    self.closeButton = TCA_UIScale.button(self, self.viewX + 3 * (w + gap), self.buttonY, w, self.buttonH, getText("IGUI_TCA_Stop"), self, TCA_BloodCardUI.onClose);
    self:addChild(self.closeButton);
    self:refreshButtons();
end

function TCA_BloodCardUI.paintChoice(button, chosen)
    button.backgroundColor = { r = 0, g = 0, b = 0, a = 1 };
    if chosen then
        button.backgroundColor = { r = 0.1, g = 0.35, b = 0.15, a = 1 };
    end
end

function TCA_BloodCardUI:refreshButtons()
    if not self.mainButton then
        return;
    end
    local read = self.stage == "read";
    for i = 1, #self.aboButtons do
        self.aboButtons[i]:setVisible(read);
        TCA_BloodCardUI.paintChoice(self.aboButtons[i], self.abo == self.aboButtons[i].value);
    end
    for i = 1, #self.rhButtons do
        self.rhButtons[i]:setVisible(read);
        TCA_BloodCardUI.paintChoice(self.rhButtons[i], self.rh == self.rhButtons[i].value);
    end
    self.invalidButton:setVisible(read);
    self.mainButton:setVisible(read or TCA_BloodCardUI.NEXT_STAGE[self.stage] ~= nil);
    if read then
        self.mainButton:setTitle(getText("IGUI_TCA_BloodConclude", (self.abo or "?") .. " " .. (self.rh or "?")));
    else
        self.mainButton:setTitle(getText("IGUI_TCA_CardNext"));
    end
    if self.stage == "done" or self.stage == "view" then
        self.closeButton:setTitle(getText("IGUI_TCA_Finish"));
    end
    self:updateMainButton();
end

function TCA_BloodCardUI:updateMainButton()
    if self.mainButton then
        self.mainButton:setEnable(self:canContinue());
    end
end

function TCA_BloodCardUI:canContinue()
    if not self.cardId then
        return false;
    end
    if self.stage == "read" then
        return self.abo ~= nil and self.rh ~= nil;
    end
    for i = 1, #self.wells do
        local well = self.wells[i];
        if self.stage == "blood" and well.blood < K.BLOOD_TOUCH then
            return false;
        elseif self.stage == "reagent" and well.drops == 0 then
            return false;
        elseif self.stage == "mix" and well.mixed < K.MIX_TOUCH then
            return false;
        end
    end
    return true;
end

function TCA_BloodCardUI:setStage(stage)
    self:dropBottle();
    self.stage = stage;
    self.pouring = nil;
    self.stirring = nil;
    self.rockFrom = nil;
    self.held = nil;
    self:saveProgress();
    self:refreshButtons();
end

function TCA_BloodCardUI:onClose()
    self.finished = true;
end

function TCA_BloodCardUI:onNotice()
    TCA_BloodNoticeUI.open(self.character);
end

function TCA_BloodCardUI:onAbo(button)
    self.abo = button.value;
    self:refreshButtons();
end

function TCA_BloodCardUI:onRh(button)
    self.rh = button.value;
    self:refreshButtons();
end

function TCA_BloodCardUI:onMain()
    if not self:canContinue() then
        return;
    end
    if self.stage == "read" then
        self:conclude(self.abo .. self.rh);
        return;
    end
    local nextStage = TCA_BloodCardUI.NEXT_STAGE[self.stage];
    if nextStage then
        self:setStage(nextStage);
    end
end

function TCA_BloodCardUI:onInvalid()
    self:conclude(K.INVALID);
end

function TCA_BloodCardUI:conclude(reading)
    if self.stage ~= "read" then
        return;
    end
    self.reading = reading;
    BS.play(self.snd, BS.WRITE);
    self.frozen = self:getAllClumps();
    self.faults = K.encodeFaults(self.wells);
    self.early = K.isTooEarly(self.react, self.frozen);
    local args = {};
    args.id = self.cardId;
    args.early = self.early;
    args.reading = reading;
    args.faults = self.faults;
    args.clumps = K.encodeClumps(self.frozen);
    args.seconds = math.floor(self.seconds);
    TCA_BloodClient.requestCardConclude(self.character, args);
    self:setStage("done");
end

function TCA_BloodCardUI:getAllClumps()
    local list = {};
    for i = 1, #self.wells do
        list[i] = self:getWellClumps(i);
    end
    return list;
end

function TCA_BloodCardUI:getWellClumps(index)
    if self.frozen then
        return self.frozen[index];
    end
    if self.stage ~= "read" then
        return 0;
    end
    return K.getClumps(self.wells[index], self.group, self.lysis, self.react);
end

function TCA_BloodCardUI:getWellCenter(index)
    return self.cardX + self.cardW * TCA_BloodCardUI.WELL_X[index] + self.rockX * 0.5, self.cardY + self.cardH * TCA_BloodCardUI.WELL_Y + self.rockY * 0.5;
end

function TCA_BloodCardUI:findWellAt(x, y)
    for i = 1, #self.wells do
        local cx, cy = self:getWellCenter(i);
        if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= self.wellR * self.wellR then
            return i;
        end
    end
    return nil;
end

function TCA_BloodCardUI:isOnCard(x, y)
    return x >= self.cardX and x <= self.cardX + self.cardW and y >= self.cardY and y <= self.cardY + self.cardH;
end

function TCA_BloodCardUI:isInView(x, y)
    return x >= self.viewX and y >= self.viewY and x < self.viewX + self.viewW and y < self.viewY + self.viewH;
end

function TCA_BloodCardUI:getBottleRect(index)
    local k = self.k;
    local w = TCA_BloodCardUI.BOTTLE_W * k;
    local h = TCA_BloodCardUI.BOTTLE_H * k;
    local x = self.viewX + self.viewW * (index - 0.5) / #self.bottles - w / 2;
    return x, self.viewY + 10 * k, w, h;
end

function TCA_BloodCardUI:getSticksRect()
    local k = self.k;
    local size = 120 * k;
    return self.viewX + (self.viewW - size) / 2, self.viewY + 8 * k, size, size;
end

function TCA_BloodCardUI:findBottleAt(x, y)
    for i = 1, #self.bottles do
        local bx, by, bw, bh = self:getBottleRect(i);
        if x >= bx - 10 * self.k and x <= bx + bw + 10 * self.k and y >= by and y <= by + bh + self.smallH then
            return self.bottles[i];
        end
    end
    return nil;
end

function TCA_BloodCardUI:onMouseDown(x, y)
    if TCA_UIDrag.begin(self, x, y) then
        self:setCapture(true);
        return true;
    end
    if self.stage == "blood" then
        self:pressBlood(x, y);
    elseif self.stage == "reagent" then
        self:pressReagent(x, y);
    elseif self.stage == "mix" then
        self:pressMix(x, y);
    elseif self.stage == "read" and self:isOnCard(x, y) then
        self.rockFrom = { x = getMouseX() - self.rockX, y = getMouseY() - self.rockY };
        self:setCapture(true);
    end
    return true;
end

function TCA_BloodCardUI:pressBlood(x, y)
    local index = self:findWellAt(x, y);
    if not index then
        return;
    end
    if not self.started then
        self.started = true;
        self.waitId = TCA_BloodClient.requestCardStart(self.character, self.itemId);
        self:updateWaiting();
        if self.finished then
            return;
        end
    end
    self.pouring = index;
    self:setCapture(true);
end

function TCA_BloodCardUI:dropBottle()
    if self.held then
        self.held = nil;
        BS.play(self.snd, BS.BOTTLE_PUT);
    end
end

function TCA_BloodCardUI:pressReagent(x, y)
    local bottle = self:findBottleAt(x, y);
    if bottle then
        if self.held == bottle then
            self:dropBottle();
        else
            self.held = bottle;
            BS.play(self.snd, BS.BOTTLE_TAKE);
        end
        return;
    end
    local index = self:findWellAt(x, y);
    if index and self.held then
        K.addReagent(self.wells[index], self.held);
        self.dropWell = index;
        self.dropTime = getTimestampMs();
        BS.dropLater(self.snd, TCA_BloodCardUI.DROP_MS);
        self:updateMainButton();
    end
end

function TCA_BloodCardUI:pressMix(x, y)
    local sx, sy, sw, sh = self:getSticksRect();
    if x >= sx and x <= sx + sw and y >= sy and y <= sy + sh then
        self.stick = K.newStick();
        self.hasStick = true;
        return;
    end
    local index = self:findWellAt(x, y);
    if index and self.hasStick then
        K.dipStick(self.stick, self.wells[index]);
        self.stirring = index;
        self.stirX = getMouseX();
        self.stirY = getMouseY();
        self:setCapture(true);
    end
end

function TCA_BloodCardUI:onMouseUp(x, y)
    self:setCapture(false);
    if TCA_UIDrag.finish(self, "bloodCard") then
        return true;
    end
    self.pouring = nil;
    self.stirring = nil;
    self.rockFrom = nil;
    if not isClient() then
        self:saveProgress();
    end
    return true;
end

function TCA_BloodCardUI:onRightMouseDown(x, y)
    return true;
end

function TCA_BloodCardUI:onRightMouseUp(x, y)
    if self.stage == "reagent" then
        self:dropBottle();
    elseif self.stage == "mix" and not self.stirring then
        self.hasStick = false;
        self.stick = K.newStick();
    end
    return true;
end

function TCA_BloodCardUI:onMouseUpOutside(x, y)
    self:onMouseUp(x, y);
end

function TCA_BloodCardUI:updateBlood()
    if self.pouring and self:findWellAt(self:getMouseX(), self:getMouseY()) == self.pouring then
        K.addBlood(self.wells[self.pouring], self.dt / K.BLOOD_MS);
        self:updateMainButton();
    end
end

function TCA_BloodCardUI:updateMix()
    if not self.stirring then
        return;
    end
    local mx = getMouseX();
    local my = getMouseY();
    local dx = mx - self.stirX;
    local dy = my - self.stirY;
    self.stirX = mx;
    self.stirY = my;
    if self:findWellAt(self:getMouseX(), self:getMouseY()) ~= self.stirring then
        return;
    end
    local well = self.wells[self.stirring];
    local travel = math.min(self.wellR, math.sqrt(dx * dx + dy * dy));
    self.stirTravel = travel;
    well.mixed = math.min(1, well.mixed + travel / (self.wellR * TCA_BloodCardUI.STIR_TURNS));
    K.dipStick(self.stick, well);
    self:updateMainButton();
end

function TCA_BloodCardUI:updateRead()
    local x = 0;
    local y = 0;
    if self.rockFrom then
        local range = TCA_BloodCardUI.ROCK_RANGE * self.k;
        x = clamp(getMouseX() - self.rockFrom.x, -range, range);
        y = clamp(getMouseY() - self.rockFrom.y, -range, range);
    end
    local speed = 0;
    if self.dt > 0 and self.rockFrom then
        speed = (math.abs(x - self.rockX) + math.abs(y - self.rockY)) / self.dt / self.k;
    end
    self.rocking = self.rocking + (clamp(speed / TCA_BloodCardUI.ROCK_SPEED, 0, 1) - self.rocking) * math.min(1, self.dt / TCA_BloodCardUI.ROCK_SMOOTH_MS);
    self.rockX = x;
    self.rockY = y;
    self.seconds = math.min(K.MAX_SECONDS, self.seconds + self.dt / 1000);
    local wasOver = K.isReactionOver(self.react);
    self.react = self.react + self.dt / 1000 * mix(K.RATE_STILL, 1, self.rocking);
    if not wasOver and K.isReactionOver(self.react) then
        self.overAt = self.seconds;
    end
end

function TCA_BloodCardUI:updateSound()
    local speed = 0;
    if self.dt > 0 then
        speed = clamp(self.stirTravel / self.wellR * TCA_BloodCardUI.STIR_SOUND_MS / self.dt, 0, 1);
    end
    BS.loop(self.snd, BS.STIR, self.stirTravel > 0, 0.4 + 0.6 * speed, self.dt);
    local pouring = self.stage == "blood" and self.pouring ~= nil and not self.paused and self:isToolShown();
    BS.dripping(self.snd, pouring, self.openTime, TCA_BloodCardUI.DROP_MS);
    BS.updateDelayed(self.snd);
end

function TCA_BloodCardUI:hasGauge()
    return self.level >= TCA_BloodCardUI.GAUGE_LEVEL;
end

function TCA_BloodCardUI:prerender()
    TCA_UIDrag.update(self);
    ISPanel.prerender(self);
    local now = getTimestampMs();
    self.dt = clamp(now - self.lastTime, 0, 200);
    self.lastTime = now;
    if TCA_BloodNoticeUI.instance then
        TCA_BloodNoticeUI.instance:bringToTop();
    end
    self.paused = isGamePaused();
    self.knows = K.knowsTest(self.character);
    self:updateWaiting();
    self.stirTravel = 0;
    if self.stage == "blood" then
        self:updateBlood();
    elseif self.stage == "mix" then
        self:updateMix();
    elseif self.stage == "read" and not self.paused then
        self:updateRead();
    end
    self:updateSound();
    self:drawTextCentre(getText("IGUI_TCA_CardTitle", self.code), self.width / 2, self.titleY, 1, 1, 1, 1, self.fontMedium);
    local key = TCA_BloodCardUI.INSTRUCTIONS[self.stage];
    if key then
        self:drawTextCentre(getText(key), self.width / 2, self.instructionsY, 0.8, 0.8, 0.8, 1, self.fontSmall);
    end
end

function TCA_BloodCardUI:render()
    ISPanel.render(self);
    self:drawRect(self.viewX, self.viewY, self.viewW, self.viewH, 1, 0.13, 0.14, 0.15);
    self:setStencilRect(self.viewX, self.viewY, self.viewW, self.viewH);
    self:drawCard();
    if self.stage == "reagent" then
        self:drawBottles();
    elseif self.stage == "mix" then
        self:drawSticks();
    elseif self.stage == "read" then
        self:drawClock();
    end
    self:drawMessage();
    self:drawTool();
    self:clearStencilRect();
    self:drawRectBorder(self.viewX, self.viewY, self.viewW, self.viewH, 1, 0.3, 0.3, 0.32);
    self:drawPanel();
    if self.stage == "read" or self.stage == "view" then
        self:drawIdentify();
    elseif self.stage == "done" then
        self:drawReport();
    end
end

function TCA_BloodCardUI:drawCard()
    local x = self.cardX + self.rockX * 0.5;
    local y = self.cardY + self.rockY * 0.5;
    self.aimed = nil;
    if self:isToolShown() then
        self.aimed = self.pouring or self.stirring or self:findWellAt(self:getMouseX(), self:getMouseY());
    end
    self:drawTextureScaled(self.tex.card, x, y, self.cardW, self.cardH, 1, 1, 1, 1);
    for i = 1, #self.wells do
        local cx, cy = self:getWellCenter(i);
        self:drawTextCentre(TCA_BloodCardUI.getWellText(self.wells[i].id), cx, cy - self.wellR - self.smallH - 6 * self.k, 0.1, 0.12, 0.2, 1, self.fontSmall);
        self:drawWell(i, cx, cy);
    end
end

function TCA_BloodCardUI:drawSpot(cx, cy, r, alpha, cr, cg, cb)
    self:drawTextureScaled(self.tex.liquid, cx - r, cy - r, r * 2, r * 2, alpha, cr, cg, cb);
end

function TCA_BloodCardUI:getReagentColor(well)
    local r, g, b, count = 0, 0, 0, 0;
    for id, _ in pairs(well.dropped) do
        local color = TCA_BloodCardUI.REAGENT_COLORS[id];
        r = r + color.r;
        g = g + color.g;
        b = b + color.b;
        count = count + 1;
    end
    if count == 0 then
        return 0.8, 0.8, 0.8;
    end
    return r / count, g / count, b / count;
end

function TCA_BloodCardUI:drawWell(index, cx, cy)
    local well = self.wells[index];
    local r = self.wellR;
    local t = clamp(well.mixed, 0, 1);
    if self.aimed == index then
        self:drawSpot(cx, cy, r * 1.08, 0.45, 0.3, 0.95, 0.45);
    end
    if well.drops > 0 and t < 1 then
        local rr, rg, rb = self:getReagentColor(well);
        local size = r * mix(math.min(0.62, 0.36 + 0.1 * well.drops), 0.9, t);
        self:drawSpot(cx + r * 0.34 * (1 - t), cy, size, 0.75 * (1 - t), rr, rg, rb);
    end
    if well.blood <= 0 then
        return;
    end
    local spot = r * mix(0.5 * math.sqrt(math.min(1.6, well.blood)), 0.92, t);
    local shift = 0;
    if well.drops > 0 then
        shift = r * 0.3 * (1 - t);
    end
    local clumps = self:getWellClumps(index);
    local dark = clamp((well.blood - 0.3) / 1.3, 0, 1);
    local alpha = mix(0.95, 0.3, clumps * clumps) * (1 - 0.25 * self.lysis);
    self:drawSpot(cx - shift + self.rockX * 0.12, cy + self.rockY * 0.12, spot, alpha, mix(0.72, 0.5, dark), mix(0.12, 0.03, dark), mix(0.12, 0.05, dark));
    if t >= K.MIX_TOUCH and (self.stage == "read" or self.frozen) then
        self:drawGrains(well, cx - shift, cy, spot, clumps, K.getDryness(self.seconds));
    end
end

function TCA_BloodCardUI:drawGrains(well, cx, cy, spot, clumps, dry)
    local r = spot;
    local ease = clumps * clumps * (3 - 2 * clumps);
    local alpha = clamp(0.1 + clumps * 2.2, 0, 1);
    local size = r * (0.055 + 0.16 * clumps);
    local slide = 0.06 * (1 - clumps);
    for i = 1, #well.grains do
        local grain = well.grains[i];
        local x = mix(grain.x, grain.cx, ease);
        local y = mix(grain.y, grain.cy, ease);
        local a = alpha;
        local s = size * grain.size;
        if grain.order < dry * 0.7 then
            x = mix(x, grain.rx, dry);
            y = mix(y, grain.ry, dry);
            a = math.max(a, dry * 0.9);
            s = math.max(s, r * 0.12 * grain.size);
        end
        local sx = cx + x * r + self.rockX * slide;
        local sy = cy + y * r + self.rockY * slide;
        self:drawTextureScaled(self.clumpTex[grain.tex], sx - s, sy - s, s * 2, s * 2, a, 0.42, 0.02, 0.04);
    end
end

function TCA_BloodCardUI:drawBottles()
    for i = 1, #self.bottles do
        local id = self.bottles[i];
        local x, y, w, h = self:getBottleRect(i);
        if self.held ~= id then
            self:drawTextureScaled(self.tex["bottle_" .. id], x, y, w, h, 1, 1, 1, 1);
        end
        local light = self.held == id and 1 or 0.75;
        self:drawTextCentre(TCA_BloodCardUI.getWellText(id), x + w / 2, y + h + 3 * self.k, light, light, light, 1, self.fontSmall);
    end
end

function TCA_BloodCardUI:drawSticks()
    local x, y, w, h = self:getSticksRect();
    self:drawTextureScaled(self.tex.sticks, x, y, w, h, 1, 1, 1, 1);
    if not self.hasStick then
        local glow = 0.5 + 0.3 * math.sin(getTimestampMs() / 250);
        self:drawRectBorder(x, y, w, h, glow, 0.2, 0.9, 0.3);
    end
    self:drawTextCentre(getText("IGUI_TCA_CardSticks"), x + w / 2, y + h + 3 * self.k, 0.8, 0.8, 0.8, 1, self.fontSmall);
end

function TCA_BloodCardUI:getReactionEnd()
    if K.isReactionOver(self.react) then
        return self.overAt or K.READ_MIN;
    end
    return self.seconds + K.REACTION.d.delay + K.REACTION.d.span - self.react;
end

function TCA_BloodCardUI:drawClock()
    local k = self.k;
    local cx = self.viewX + self.viewW / 2;
    local y = self.viewY + 22 * k;
    self:drawTextCentre(getText("IGUI_TCA_CardTime", math.floor(self.seconds) .. " s"), cx, y, 1, 1, 1, 1, self.fontMedium);
    y = y + self.mediumH + 6 * k;
    if self.knows then
        self:drawTextCentre(getText("IGUI_TCA_CardGuide", K.READ_MIN .. " s", K.READ_MAX .. " s"), cx, y, 0.75, 0.75, 0.75, 1, self.fontSmall);
    end
    y = y + self.smallH + 10 * k;
    if self:hasGauge() then
        local total = K.READ_MAX + K.DRY_SPAN;
        local w = self.viewW * 0.7;
        local x = cx - w / 2;
        local h = 12 * k;
        self:drawRect(x, y, w, h, 1, 0.5, 0.14, 0.12);
        local over = self:getReactionEnd();
        if over < K.READ_MAX then
            self:drawRect(x + w * over / total, y, w * (K.READ_MAX - over) / total, h, 1, 0.16, 0.5, 0.22);
        end
        self:drawRect(x + w * math.min(1, self.seconds / total) - 2 * k, y - 4 * k, 4 * k, h + 8 * k, 1, 1, 1, 1);
    end
end

function TCA_BloodCardUI:getMessage()
    local index = self.pouring or self.stirring or self:findWellAt(self:getMouseX(), self:getMouseY());
    if self.stage == "blood" and index and self.wells[index].blood > 0 then
        local blood = self.wells[index].blood;
        if blood < K.BLOOD_MIN then
            return "IGUI_TCA_CardBloodLittle", BAD;
        elseif blood > K.BLOOD_MAX then
            return "IGUI_TCA_CardBloodMuch", BAD;
        end
        return "IGUI_TCA_CardBloodGood", GOOD;
    end
    if self.stage == "mix" and index and self.wells[index].mixed > 0 then
        if self.wells[index].mixed < K.MIX_MIN then
            return "IGUI_TCA_CardMixMore", BAD;
        end
        return "IGUI_TCA_CardMixGood", GOOD;
    end
    if self.stage == "read" then
        if self.paused then
            return "IGUI_TCA_CardPaused", PLAIN;
        elseif self.seconds > K.READ_MAX then
            return self.knows and "IGUI_TCA_CardDrying" or "IGUI_TCA_CardDryingBlind", BAD;
        elseif self.rocking < 0.4 then
            return "IGUI_TCA_CardRockMore", PLAIN;
        end
        return "IGUI_TCA_CardRockGood", GOOD;
    end
    return nil, nil;
end

function TCA_BloodCardUI:drawMessage()
    local key, color = self:getMessage();
    if not key then
        return;
    end
    local y = self.cardY - self.mediumH - 8 * self.k;
    self:drawTextCentre(getText(key), self.viewX + self.viewW / 2, y, color.r, color.g, color.b, 1, self.fontMedium);
end

function TCA_BloodCardUI:isToolShown()
    if not self:getIsVisible() or TCA_BloodNoticeUI.isUnderMouse() then
        return false;
    end
    local ready = self.stage == "blood" or (self.stage == "reagent" and self.held ~= nil) or (self.stage == "mix" and self.hasStick == true);
    return ready and self:isInView(self:getMouseX(), self:getMouseY());
end

function TCA_BloodCardUI:isAiming()
    return self.stage == "blood" or self:getMouseY() >= self.cardY - 10 * self.k;
end

function TCA_BloodCardUI:drawFallingDrop(mx, my, tipY, t, color)
    local size = 12 * self.k;
    local y = tipY + (my - tipY) * t * t;
    self:drawTextureScaled(self.tex.drop, mx - size / 2, y - size / 2, size, size, 1, color.r, color.g, color.b);
end

function TCA_BloodCardUI:drawUpsideDown(tex, x, y, w, h)
    local left = self:getAbsoluteX() + x;
    local top = self:getAbsoluteY() + y;
    local right = left + w;
    local bottom = top + h;
    self:drawTextureAllPoint(tex, right, bottom, left, bottom, left, top, right, top, 1, 1, 1, 1);
end

function TCA_BloodCardUI:drawTool()
    if not self:isToolShown() then
        return;
    end
    local k = self.k;
    local mx = self:getMouseX();
    local my = self:getMouseY();
    local tipY = my - TCA_BloodCardUI.HELD_LIFT * k;
    if self.stage == "blood" then
        if self.pouring then
            for i = 0, 1 do
                self:drawFallingDrop(mx, my, tipY, ((getTimestampMs() - self.openTime) / TCA_BloodCardUI.DROP_MS + i * 0.5) % 1, { r = 0.62, g = 0.05, b = 0.06 });
            end
        end
        local w = 75 * k;
        local h = 150 * k;
        self:drawTextureScaled(self.tex.pipette, mx - w * 0.0625, tipY - h * 0.96875, w, h, 1, 1, 1, 1);
    elseif self.stage == "reagent" and not self:isAiming() then
        local w = TCA_BloodCardUI.BOTTLE_W * k * 0.5;
        local h = TCA_BloodCardUI.BOTTLE_H * k * 0.5;
        self:drawTextureScaled(self.tex["bottle_" .. self.held], mx + 14 * k, my + 12 * k, w, h, 1, 1, 1, 1);
    elseif self.stage == "reagent" then
        local since = getTimestampMs() - (self.dropTime or 0);
        if since < TCA_BloodCardUI.DROP_MS then
            self:drawFallingDrop(mx, my, tipY, since / TCA_BloodCardUI.DROP_MS, TCA_BloodCardUI.REAGENT_COLORS[self.held]);
        end
        local w = TCA_BloodCardUI.BOTTLE_W * k;
        local h = TCA_BloodCardUI.BOTTLE_H * k;
        self:drawUpsideDown(self.tex["bottle_" .. self.held], mx - w / 2, tipY - h, w, h);
    else
        local w = 90 * k;
        local h = 180 * k;
        self:drawTextureScaled(self.tex.stick, mx - w * 0.04, my - h * 0.98, w, h, 1, 1, 1, 1);
        if self.stick.well then
            self:drawSpot(mx, my, 5 * k, 1, 0.5, 0.03, 0.05);
        end
    end
end

function TCA_BloodCardUI.onTickHideCursor()
    local ui = TCA_BloodCardUI.instance;
    if ui and ui:isToolShown() and ui:isAiming() then
        Mouse.setCursorVisible(false);
    end
end

Events.OnTick.Add(TCA_BloodCardUI.onTickHideCursor);
Events.OnTickEvenPaused.Add(TCA_BloodCardUI.onTickHideCursor);

function TCA_BloodCardUI.splitWords(text)
    local words = {};
    for word in string.gmatch(text, "%S+") do
        table.insert(words, word);
    end
    return words;
end

function TCA_BloodCardUI:getWrapped(text, width)
    local cached = self.wrapped[text];
    if cached then
        return cached;
    end
    local tm = getTextManager();
    local lines = {};
    local line = "";
    local words = TCA_BloodCardUI.splitWords(text);
    for i = 1, #words do
        local longer = words[i];
        if line ~= "" then
            longer = line .. " " .. words[i];
        end
        if line ~= "" and tm:MeasureStringX(self.fontSmall, longer) > width then
            table.insert(lines, line);
            line = words[i];
        else
            line = longer;
        end
    end
    if line ~= "" then
        table.insert(lines, line);
    end
    self.wrapped[text] = lines;
    return lines;
end

function TCA_BloodCardUI:drawWrapped(text, y, light)
    local lines = self:getWrapped(text, self.panelW);
    for i = 1, #lines do
        self:drawText(lines[i], self.panelX, y, light, light, light, 1, self.fontSmall);
        y = y + self.smallH + 1;
    end
    return y + 7 * self.k;
end

function TCA_BloodCardUI:drawPanel()
    local y = self.viewY;
    if self.stage == "view" then
        y = self:drawWrapped(getText("IGUI_TCA_CardReading", TCA_BloodCardUI.getReadingText(self.reading), self.by or "?"), y, 1);
        y = self:drawWrapped(getText("IGUI_TCA_CardConcluded", math.floor(self.seconds) .. " s"), y, 0.8);
        if self.seconds > K.READ_MAX and self.knows then
            y = self:drawWrapped(getText("IGUI_TCA_CardDried"), y, 0.95);
        end
        self:drawRules(y);
        return;
    end
    if self.stage == "mix" and self.hasStick and self.knows then
        y = self:drawWrapped(self:getStickText(), y, 1);
    end
    if self.stage == "done" then
        self:drawRules(y);
    else
        local texts = TCA_BloodCardUI.STEP_TEXTS[self.stage];
        if self.knows then
            for i = 1, #texts do
                y = self:drawWrapped(getText(texts[i]), y, 0.78);
            end
        else
            y = self:drawUnknown(y);
        end
        if TCA_BloodCardUI.CONTROL_TEXTS[self.stage] then
            y = self:drawWrapped(getText(TCA_BloodCardUI.CONTROL_TEXTS[self.stage]), y, 0.6);
        end
    end
    if self.lysis >= K.AUTO_LYSIS and self.knows then
        y = self:drawWrapped(getText("IGUI_TCA_CardOldBlood"), y, 0.95);
    end
    if TCA_Client.isDebug() then
        self:drawText("DEBUG " .. tostring(self.group) .. " lysis=" .. tostring(math.floor(self.lysis * 100)), self.viewX + 6 * self.k, self.viewY + 4 * self.k, 0.6, 0.6, 0.6, 1, self.fontSmall);
    end
end

function TCA_BloodCardUI:drawUnknown(y)
    return self:drawWrapped(getText("IGUI_TCA_CardUnknown", K.KNOW_LEVEL), y, 0.95);
end

function TCA_BloodCardUI:drawRules(y)
    if not self.knows then
        self:drawUnknown(y);
        return;
    end
    local texts = TCA_BloodCardUI.STEP_TEXTS.read;
    for i = 1, #texts do
        y = self:drawWrapped(getText(texts[i]), y, 0.65);
    end
end

function TCA_BloodCardUI:getStickText()
    if not self.stick.well then
        return getText("IGUI_TCA_CardStickClean");
    end
    return getText("IGUI_TCA_CardStickUsed", TCA_BloodCardUI.getWellText(self.stick.well.id));
end

function TCA_BloodCardUI:drawIdentify()
    if not self:hasGauge() or self.rockFrom then
        return;
    end
    local index = self:findWellAt(self:getMouseX(), self:getMouseY());
    if not index then
        return;
    end
    local clumps = self:getWellClumps(index);
    local key = "IGUI_TCA_CardSmooth";
    if clumps >= K.CLEAR then
        key = "IGUI_TCA_CardClear";
    elseif clumps >= K.FAINT then
        key = "IGUI_TCA_CardFaint";
    end
    local text = getText(key);
    local k = self.k;
    local w = getTextManager():MeasureStringX(self.fontSmall, text) + 12 * k;
    local x = math.min(self:getMouseX() + 14 * k, self.viewX + self.viewW - w);
    local y = self:getMouseY() + 14 * k;
    self:drawRect(x, y, w, self.smallH + 6 * k, 0.9, 0.05, 0.05, 0.06);
    self:drawText(text, x + 6 * k, y + 3 * k, 1, 1, 1, 1, self.fontSmall);
end

function TCA_BloodCardUI:getReportLines()
    local lines = { getText("IGUI_TCA_CardConcluded", math.floor(self.seconds) .. " s") };
    local fields = K.splitFields(self.faults);
    local clean = not self.early;
    if self.early then
        table.insert(lines, getText("IGUI_TCA_CardFaultEarly"));
    end
    for i = 1, #fields do
        local well = TCA_BloodCardUI.getWellText(K.WELLS[i]);
        for c = 1, #fields[i] do
            clean = false;
            table.insert(lines, getText(TCA_BloodCardUI.FAULT_KEYS[string.sub(fields[i], c, c)], well));
        end
    end
    if clean then
        table.insert(lines, getText("IGUI_TCA_CardNoFault"));
    end
    if self.xpText then
        table.insert(lines, self.xpText);
    end
    return lines;
end

function TCA_BloodCardUI:drawReport()
    local k = self.k;
    local tm = getTextManager();
    if not self.reportLines then
        self.reportLines = self:getReportLines();
    end
    local lines = self.reportLines;
    local title = getText("IGUI_TCA_BloodTypeResult", TCA_BloodCardUI.getReadingText(self.reading));
    local w = tm:MeasureStringX(self.fontMedium, title);
    for i = 1, #lines do
        w = math.max(w, tm:MeasureStringX(self.fontSmall, lines[i]));
    end
    w = w + 30 * k;
    local h = self.mediumH + #lines * (self.smallH + 2 * k) + 30 * k;
    local x = self.viewX + (self.viewW - w) / 2;
    local y = self.viewY + 10 * k;
    self:drawRect(x, y, w, h, 0.94, 0.05, 0.05, 0.06);
    self:drawRectBorder(x, y, w, h, 1, 0.6, 0.6, 0.65);
    y = y + 10 * k;
    self:drawTextCentre(title, x + w / 2, y, 1, 0.9, 0.5, 1, self.fontMedium);
    y = y + self.mediumH + 8 * k;
    for i = 1, #lines do
        self:drawTextCentre(lines[i], x + w / 2, y, 0.8, 0.8, 0.8, 1, self.fontSmall);
        y = y + self.smallH + 2 * k;
    end
end

function TCA_BloodCardUI:closeSilently()
    BS.close(self.snd);
    if TCA_BloodNoticeUI.instance then
        TCA_BloodNoticeUI.instance:onClose();
    end
    self:saveProgress();
    self:setCapture(false);
    self:setVisible(false);
    self:removeFromUIManager();
    if TCA_BloodCardUI.instance == self then
        TCA_BloodCardUI.instance = nil;
    end
end

function TCA_BloodCardUI.open(character, itemId, isCard)
    if TCA_BloodCardUI.instance then
        TCA_BloodCardUI.instance:closeSilently();
    end
    local k = TCA_UIScale.get(TCA_BloodCardUI.WIDTH, TCA_BloodCardUI.HEIGHT);
    local w = math.floor(TCA_BloodCardUI.WIDTH * k);
    local h = math.floor(TCA_BloodCardUI.HEIGHT * k);
    local x = (getCore():getScreenWidth() - w) / 2;
    local y = (getCore():getScreenHeight() - h) / 2;
    local ui = TCA_BloodCardUI:new(x, y, w, h, character, itemId, isCard);
    ui.uiScale = k;
    ui:initialise();
    ui:instantiate();
    TCA_UIDrag.restore(ui, "bloodCard");
    ui:addToUIManager();
    TCA_BloodCardUI.instance = ui;
    return ui;
end

function TCA_BloodCardUI:new(x, y, width, height, character, itemId, isCard)
    local o = ISPanel.new(self, x, y, width, height);
    o.character = character;
    o.itemId = itemId;
    o.isCard = isCard;
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 0.95 };
    o.borderColor = { r = 0.5, g = 0.5, b = 0.5, a = 1 };
    o.moveWithMouse = false;
    return o;
end
