require "ISUI/ISPanel";
require "TCA_Blood";
require "TCA_BloodSound";
require "TCA_UIDrag";
require "TCA_UIScale";

TCA_BloodUI = ISPanel:derive("TCA_BloodUI");

TCA_BloodUI.WIDTH = 700;
TCA_BloodUI.HEIGHT = 590;
TCA_BloodUI.VIEW = 440;
TCA_BloodUI.PANEL_W = 200;
TCA_BloodUI.FIELD = 170;

TCA_BloodUI.CELL_SIZES = {
    red = 15,
    redodd = 15,
    inclusion = 15,
    neutrophil = 24,
    toxic = 25,
    lymphocyte = 18,
    atypical = 21,
    monocyte = 28,
    eosinophil = 25,
    basophil = 23,
    platelet = 7,
    abnormal = 23,
    bacteria = 11,
    deposit = 13,
    smudge = 27,
    debris = 22,
};
TCA_BloodUI.CELL_MAX = 30;
TCA_BloodUI.DIRT_MAX = 24;
TCA_BloodUI.DIRT_WARN = 0.3;
TCA_BloodUI.CLICK_MIN = 6;
TCA_BloodUI.LEGEND = { { "red", "red" }, { "white", "neutrophil" }, { "platelet", "platelet" }, { "abnormal", "abnormal" }, { "bacteria", "bacteria" }, { "toxic", "toxic" }, { "deposit", "deposit" } };
TCA_BloodUI.CLICK_MOVE = 5;

TCA_BloodUI.FOCUS_STEP = 2;
TCA_BloodUI.FOCUS_SMOOTH_MS = 90;
TCA_BloodUI.FOCUS_DEPTH = 2;
TCA_BloodUI.FOCUS_RANGE = 24;
TCA_BloodUI.BLUR_READABLE = 0.3;
TCA_BloodUI.BLUR_PADDING = 2;
TCA_BloodUI.BLUR_GROWTH = 0.35;
TCA_BloodUI.BLUR_LEVELS = 6;
TCA_BloodUI.EXPLORE_MS = 250;
TCA_BloodUI.IDENTIFY_LEVEL = 6;
TCA_BloodUI.GAUGE_LEVEL = 6;
TCA_BloodUI.FOCUS_FADE = 40;
TCA_BloodUI.FOCUS_FADE_MAX = 0.75;
TCA_BloodUI.CLICK_VISIBILITY = 0.25;
TCA_BloodUI.PIPETTE_W = 75;
TCA_BloodUI.PIPETTE_H = 150;
TCA_BloodUI.PIPETTE_TIP_X = 0.0625;
TCA_BloodUI.PIPETTE_TIP_Y = 0.96875;
TCA_BloodUI.PIPETTE_LIFT = 18;
TCA_BloodUI.DROP_SIZE = 11;
TCA_BloodUI.DROP_MS = 320;
TCA_BloodUI.SMEAR_SOUND_MS = 1500;

TCA_BloodUI.PACE_SMOOTH_MS = 120;
TCA_BloodUI.PACE_START_MS = 180;
TCA_BloodUI.PACE_FASTEST_MS = 25;
TCA_BloodUI.PACE_SLOWEST_MS = 1600;
TCA_BloodUI.REPLY_TIMEOUT_MS = 8000;

TCA_BloodUI.LEGEND_SIZE = 24;
TCA_BloodUI.LEGEND_LEARNED = { abnormal = true, toxic = true };
TCA_BloodUI.SEPSIS_KEYS = { bacterial = "IGUI_TCA_BloodSepsis", both = "IGUI_TCA_BloodBothSepsis" };

TCA_BloodUI.VERDICT_KEYS = {
    positive = "IGUI_TCA_BloodPositive",
    bacterial = "IGUI_TCA_BloodBacterial",
    both = "IGUI_TCA_BloodBoth",
    negative = "IGUI_TCA_BloodNegative",
    inconclusive = "IGUI_TCA_BloodInconclusive",
};

TCA_BloodUI.TEXTURES = {
    slide = "media/textures/blood/blood_slide.png",
    spreader = "media/textures/blood/blood_spreader.png",
    pipette = "media/textures/blood/blood_pipette.png",
    dyeDrop = "media/textures/blood/blood_dye_drop.png",
    drop = "media/textures/blood/blood_drop.png",
    haze = "media/textures/blood/blood_haze.png",
    eyepiece = "media/textures/blood/blood_eyepiece.png",
};

local BL = TCA.Blood;
local BS = TCA.BloodSound;

local GREEN = { r = 0.16, g = 0.5, b = 0.22 };
local RED = { r = 0.5, g = 0.14, b = 0.12 };
local LIGHT_GREEN = { r = 0.35, g = 0.95, b = 0.45 };
local LIGHT_RED = { r = 1, g = 0.45, b = 0.35 };

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v));
end

local function mix(a, b, t)
    return a + (b - a) * t;
end

function TCA_BloodUI:initialise()
    ISPanel.initialise(self);
    TCA_UIScale.apply(self, self.uiScale or 1);
    local k = self.k;
    self.titleY = 10 * k;
    self.instructionsY = self.titleY + self.mediumH + 4 * k;
    self.viewX = 20 * k;
    self.viewY = self.instructionsY + self.smallH + 12 * k;
    self.buttonH = math.max(25 * k, self.smallH + 6);
    self.buttonY = self.height - self.buttonH - 12 * k;
    self.viewS = math.min(TCA_BloodUI.VIEW * k, self.buttonY - 10 * k - self.viewY);
    self.panelX = self.viewX + self.viewS + 20 * k;
    self.panelW = self.width - self.panelX - 20 * k;
    self.tex = {};
    for name, path in pairs(TCA_BloodUI.TEXTURES) do
        self.tex[name] = getTexture(path);
    end
    TCA_BloodUI.loadCellTextures();
    self.level = self.character:getPerkLevel(Perks.Doctor);
    self.finished = false;
    self.lastTime = getTimestampMs();
    self.openTime = self.lastTime;
    self.snd = BS.new(self.character);
    self.xpTexts = {};
    self.dt = 0;
    self.focus = BL.readFocus(self.square);
    self.focusTarget = self.focus;
    self.focusStart = self.focus;
    self.dirt = BL.readDirt(self.square);
    self.knowsInfected = BL.knowsInfectedCell(self.character);
    self:resetSmear();
    if self.isSmear then
        if not self:openSmear(self.itemId) then
            self.stage = "waiting";
            self.waitId = -1;
            self.failKey = "Tooltip_TCA_BloodItemEmpty";
        end
    else
        self.stage = "smear";
    end
end

function TCA_BloodUI.loadCellTextures()
    if TCA_BloodUI.cellTex then
        return;
    end
    local loaded = {};
    for kind, weights in pairs(BL.VARIANTS) do
        loaded[kind] = {};
        for variant = 1, #weights do
            local name = "TCA_" .. kind .. "_" .. tostring(variant);
            local levels = {};
            levels[0] = getTexture("media/textures/blood/cells/" .. name .. ".png");
            for level = 1, TCA_BloodUI.BLUR_LEVELS do
                levels[level] = getTexture("media/textures/blood/cells/blur/" .. name .. "_b" .. tostring(level) .. ".png");
            end
            loaded[kind][variant] = levels;
        end
    end
    TCA_BloodUI.cellTex = loaded;
end

function TCA_BloodUI:resetSmear()
    self.cols = {};
    self.colTime = {};
    for i = 1, BL.COLS do
        self.colTime[i] = 0;
    end
    self.progress = 0;
    self.unspread = 0;
    self.pace = 1 / TCA_BloodUI.PACE_START_MS;
    self.spreading = false;
    self.stain = 0;
    self.staining = false;
end

function TCA_BloodUI:createChildren()
    ISPanel.createChildren(self);
    local k = self.k;
    local gap = 8 * k;
    local w = (self.width - 40 * k - gap * 3) / 4;
    local toggleY = self.viewY + self.viewS - self.buttonH * 2 - 5 * k;
    self.found = { positive = false, bacterial = false };
    self.infectionStage = 0;
    self.bactStage = 0;
    self.toggles = {};
    for i, kind in ipairs({ "positive", "bacterial" }) do
        local toggle = TCA_UIScale.button(self, self.panelX, toggleY + (i - 1) * (self.buttonH + 5 * k), self.panelW, self.buttonH, "", self, TCA_BloodUI.onToggle);
        toggle.kind = kind;
        self:addChild(toggle);
        table.insert(self.toggles, toggle);
    end
    self.concludeButton = TCA_UIScale.button(self, self.viewX, self.buttonY, w * 2 + gap, self.buttonH, "", self, TCA_BloodUI.onConclude);
    self:addChild(self.concludeButton);
    self.inconclusiveButton = TCA_UIScale.button(self, self.viewX + 2 * (w + gap), self.buttonY, w, self.buttonH, getText("IGUI_TCA_BloodInconclusive"), self, TCA_BloodUI.onInconclusive);
    self:addChild(self.inconclusiveButton);
    self.closeButton = TCA_UIScale.button(self, self.viewX + 3 * (w + gap), self.buttonY, w, self.buttonH, getText("IGUI_TCA_Stop"), self, TCA_BloodUI.onClose);
    self:addChild(self.closeButton);
    self:refreshButtons();
end

function TCA_BloodUI:getChosenVerdict()
    if self.found.positive and self.found.bacterial then
        return "both";
    elseif self.found.positive then
        return "positive";
    elseif self.found.bacterial then
        return "bacterial";
    end
    return "negative";
end

function TCA_BloodUI:refreshButtons()
    if not self.toggles then
        return;
    end
    local scope = self.stage == "scope";
    for i = 1, #self.toggles do
        local toggle = self.toggles[i];
        local mark = "[   ] ";
        toggle.backgroundColor = { r = 0, g = 0, b = 0, a = 1 };
        if self.found[toggle.kind] then
            mark = "[X] ";
            toggle.backgroundColor = { r = 0.1, g = 0.35, b = 0.15, a = 1 };
        end
        toggle:setTitle(mark .. TCA_BloodUI.getVerdictText(toggle.kind, self.infectionStage, self.bactStage));
        toggle:setVisible(scope);
    end
    self.concludeButton:setTitle(getText("IGUI_TCA_BloodConclude", TCA_BloodUI.getVerdictText(self:getChosenVerdict(), self.infectionStage, self.bactStage)));
    self.concludeButton:setVisible(scope);
    self.inconclusiveButton:setVisible(scope);
    if self.stage == "done" then
        self.closeButton:setTitle(getText("IGUI_TCA_Finish"));
    end
end

function TCA_BloodUI:setStage(stage)
    self.stage = stage;
    self.stageTime = getTimestampMs();
    self:refreshButtons();
end

function TCA_BloodUI:onClose()
    self.finished = true;
end

function TCA_BloodUI:onToggle(button)
    if button.kind == "positive" then
        self.infectionStage = (self.infectionStage + 1) % 4;
        self.found.positive = self.infectionStage > 0;
    else
        self.bactStage = (self.bactStage + 1) % 3;
        self.found.bacterial = self.bactStage > 0;
    end
    self:refreshButtons();
end

function TCA_BloodUI:onConclude()
    self:conclude(self:getChosenVerdict());
end

function TCA_BloodUI:onInconclusive()
    self:conclude("inconclusive");
end

function TCA_BloodUI:conclude(verdict)
    if self.stage ~= "scope" then
        return;
    end
    self.verdict = verdict;
    BS.play(self.snd, BS.WRITE);
    if verdict == "inconclusive" then
        self.infectionStage = 0;
        self.bactStage = 0;
    end
    TCA_BloodClient.requestConclude(self.character, self.smearId, self.verdict, self:getCoverage(), self:countMarks("infected"), self:countMarks("healthy"), self.infectionStage, self.bactStage);
    self:setStage("done");
end

function TCA_BloodUI:onSmearReady(id)
    if self.stage == "waiting" then
        self.waitId = id;
    end
end

function TCA_BloodUI:openSmear(id)
    local item = self.character:getInventory():getItemWithID(id);
    if not item or not item:getModData()["TCA_B_seed"] then
        return false;
    end
    self.smearId = id;
    self.data = BL.readSmear(item);
    self.visibility = BL.getStainVisibility(self.data.stain);
    self.camX = BL.TILE * 0.5;
    self.camY = BL.WORLD_H * 0.5;
    self.blur = self:getBlur();
    self.marks = {};
    self.explored = {};
    self.exploredCount = 0;
    self.readable = 0;
    for tx = 0, BL.COLS - 1 do
        if BL.getColumn(self.data, tx) == BL.COL_GOOD then
            self.readable = self.readable + BL.ROWS;
        end
    end
    self:setStage("scope");
    return true;
end

function TCA_BloodUI:getCoverage()
    return math.floor(self.exploredCount * 100 / (BL.COLS * BL.ROWS));
end

function TCA_BloodUI:countMarks(kind)
    local count = 0;
    for cell, marked in pairs(self.marks) do
        if marked == kind then
            count = count + 1;
        end
    end
    return count;
end

function TCA_BloodUI:getSlideRect()
    local w = self.viewS * 0.92;
    local h = w / 3;
    return self.viewX + (self.viewS - w) / 2, self.viewY + self.viewS * 0.3, w, h;
end

function TCA_BloodUI:getSmearRect()
    local x, y, w, h = self:getSlideRect();
    return x + w * 0.14, y + h * 0.16, w * 0.8, h * 0.68;
end

function TCA_BloodUI:getMouseProgress()
    local x, y, w = self:getSmearRect();
    return clamp((self:getMouseX() - x) / w, 0, 1);
end

function TCA_BloodUI:isOnSpreader()
    local x, y, w, h = self:getSmearRect();
    local mx = self:getMouseX();
    local my = self:getMouseY();
    local sx = x + w * self.progress;
    return math.abs(mx - sx) <= 22 * self.k and my >= y - h * 0.3 and my <= y + h * 1.3;
end

function TCA_BloodUI:finishSpreading()
    self.spreading = false;
    for i = 1, BL.COLS do
        if self.cols[i] == nil then
            self.cols[i] = BL.COL_THIN;
            self.unspread = self.unspread + 1;
        end
    end
    self:setStage("stain");
end

function TCA_BloodUI:updateSmear()
    if not self.spreading then
        return;
    end
    local target = self:getMouseProgress();
    local from = self.progress * BL.COLS;
    local to = math.max(from, target * BL.COLS);
    local travel = to - from;
    if from <= 0 and travel <= 0.0001 then
        return;
    end
    if self.dt > 0 then
        self.pace = self.pace + (travel / self.dt - self.pace) * math.min(1, self.dt / TCA_BloodUI.PACE_SMOOTH_MS);
    end
    local index = math.min(BL.COLS, math.floor(from) + 1);
    if travel <= 0.0001 then
        self.colTime[index] = self.colTime[index] + self.dt;
        return;
    end
    local pos = from;
    while pos < to - 0.0001 and index <= BL.COLS do
        local stop = math.min(to, index);
        self.colTime[index] = self.colTime[index] + self.dt * (stop - pos) / travel;
        if stop >= index - 0.0001 then
            self.cols[index] = BL.classifyColumn(self.colTime[index], self.level);
            index = index + 1;
        end
        pos = stop;
    end
    self.progress = to / BL.COLS;
    if self.progress >= 0.9999 then
        self:finishSpreading();
    end
end

function TCA_BloodUI:updateStain()
    if not self.staining then
        return;
    end
    self.stain = self.stain + self.dt / BL.STAIN_MS * (0.7 + 0.6 * self.stain);
    if self.stain >= BL.STAIN_LIMIT then
        self.stain = BL.STAIN_LIMIT;
        self:finishStain();
    end
end

function TCA_BloodUI:finishStain()
    self.staining = false;
    local text = self:getColsText();
    self:setStage("waiting");
    local id = TCA_BloodClient.requestFinish(self.character, text, self.stain);
    if id then
        self.waitId = id;
    end
end

function TCA_BloodUI:updateWaiting()
    if self.waitId and self.waitId >= 0 and self:openSmear(self.waitId) then
        return;
    end
    if self.waitId == -1 or getTimestampMs() - self.stageTime > TCA_BloodUI.REPLY_TIMEOUT_MS then
        HaloTextHelper.addBadText(self.character, getText(self.failKey or "IGUI_TCA_BloodSmearFailed"));
        self.finished = true;
    end
end

function TCA_BloodUI:getScale()
    return self.viewS / TCA_BloodUI.FIELD;
end

function TCA_BloodUI:worldToScreen(x, y)
    local s = self:getScale();
    return self.viewX + self.viewS / 2 + (x - self.camX) * s, self.viewY + self.viewS / 2 + (y - self.camY) * s;
end

function TCA_BloodUI:screenToWorld(x, y)
    local s = self:getScale();
    return self.camX + (x - self.viewX - self.viewS / 2) / s, self.camY + (y - self.viewY - self.viewS / 2) / s;
end

function TCA_BloodUI:getBlurAt(x, y)
    local delta = math.abs(self.focus - BL.getFocusAt(self.data, x, y));
    return clamp((delta - TCA_BloodUI.FOCUS_DEPTH) / TCA_BloodUI.FOCUS_RANGE, 0, 1);
end

function TCA_BloodUI:getBlur()
    return self:getBlurAt(self.camX, self.camY);
end

function TCA_BloodUI:updateScope()
    if self.focusDrag then
        self.focusTarget = self:getFocusFromMouse();
    end
    if self.drag then
        local s = self:getScale();
        local dx = getMouseX() - self.drag.x;
        local dy = getMouseY() - self.drag.y;
        if math.abs(dx) + math.abs(dy) > TCA_BloodUI.CLICK_MOVE * self.k then
            self.drag.moved = true;
        end
        if self.drag.moved then
            self.camX = clamp(self.drag.camX - dx / s, 0, BL.WORLD_W);
            self.camY = clamp(self.drag.camY - dy / s, 0, BL.WORLD_H);
        end
    end
    self.focus = self.focus + (self.focusTarget - self.focus) * math.min(1, self.dt / TCA_BloodUI.FOCUS_SMOOTH_MS);
    self.blur = self:getBlur();
    if self.blur > TCA_BloodUI.BLUR_READABLE then
        return;
    end
    local radius = TCA_BloodUI.FIELD * 0.46;
    for tx = math.floor((self.camX - radius) / BL.TILE), math.floor((self.camX + radius) / BL.TILE) do
        for ty = math.floor((self.camY - radius) / BL.TILE), math.floor((self.camY + radius) / BL.TILE) do
            self:exploreTile(tx, ty, radius);
        end
    end
end

function TCA_BloodUI:exploreTile(tx, ty, radius)
    if tx < 0 or ty < 0 or tx >= BL.COLS or ty >= BL.ROWS or BL.getColumn(self.data, tx) ~= BL.COL_GOOD then
        return;
    end
    local dx = (tx + 0.5) * BL.TILE - self.camX;
    local dy = (ty + 0.5) * BL.TILE - self.camY;
    if dx * dx + dy * dy > radius * radius * 0.5 then
        return;
    end
    local key = tx .. "," .. ty;
    local before = self.explored[key] or 0;
    if before >= TCA_BloodUI.EXPLORE_MS then
        return;
    end
    self.explored[key] = before + self.dt;
    if self.explored[key] >= TCA_BloodUI.EXPLORE_MS then
        self.exploredCount = self.exploredCount + 1;
    end
end

function TCA_BloodUI:isInField(x, y)
    local r = self.viewS * 0.46;
    local dx = x - self.viewX - self.viewS / 2;
    local dy = y - self.viewY - self.viewS / 2;
    return dx * dx + dy * dy <= r * r;
end

function TCA_BloodUI:findCellAt(x, y)
    if self.visibility < TCA_BloodUI.CLICK_VISIBILITY or not self:isInField(x, y) then
        return nil;
    end
    local wx, wy = self:screenToWorld(x, y);
    if self:getBlurAt(wx, wy) > TCA_BloodUI.BLUR_READABLE then
        return nil;
    end
    local best = nil;
    local bestDist = 1;
    local tx = math.floor(wx / BL.TILE);
    local ty = math.floor(wy / BL.TILE);
    for ix = tx - 1, tx + 1 do
        for iy = ty - 1, ty + 1 do
            local tile = BL.getTile(self.data, ix, iy);
            if tile then
                for i = 1, #tile.special do
                    local cell = tile.special[i];
                    local radius = math.max(TCA_BloodUI.CLICK_MIN, TCA_BloodUI.CELL_SIZES[cell.kind] * cell.size / 2);
                    local d = ((cell.x - wx) * (cell.x - wx) + (cell.y - wy) * (cell.y - wy)) / (radius * radius);
                    if d < bestDist then
                        bestDist = d;
                        best = cell;
                    end
                end
            end
        end
    end
    return best;
end

function TCA_BloodUI:onMouseDown(x, y)
    if TCA_UIDrag.begin(self, x, y) then
        self:setCapture(true);
        return true;
    end
    if self.stage == "smear" and not self.spreading and self:isOnSpreader() then
        if TCA_BloodClient.requestStart(self.character, self.itemId) then
            self.spreading = true;
            self:setCapture(true);
        else
            self.finished = true;
        end
    elseif self.stage == "stain" then
        local sx, sy, sw, sh = self:getSlideRect();
        if x >= sx and x <= sx + sw and y >= sy and y <= sy + sh then
            self.staining = true;
            self:setCapture(true);
        end
    elseif self.stage == "scope" and self:isOnFocusBar(x, y) then
        self.focusDrag = true;
        self:setCapture(true);
    elseif self.stage == "scope" and self:isInField(x, y) then
        self.drag = { x = getMouseX(), y = getMouseY(), camX = self.camX, camY = self.camY, moved = false };
        self:setCapture(true);
    end
    return true;
end

function TCA_BloodUI:onMouseUp(x, y)
    self:setCapture(false);
    if TCA_UIDrag.finish(self, "blood") then
        return true;
    end
    if self.focusDrag then
        self.focusDrag = false;
    elseif self.spreading then
        self:finishSpreading();
    elseif self.staining then
        if self.stain < BL.STAIN_TOUCH then
            self.staining = false;
        else
            self:finishStain();
        end
    elseif self.drag then
        local moved = self.drag.moved;
        self.drag = nil;
        if not moved and self.stage == "scope" then
            local cell = self:findCellAt(x, y);
            if cell then
                self:toggleMark(cell, "infected");
            end
        end
    end
    return true;
end

function TCA_BloodUI:toggleMark(cell, kind)
    BS.play(self.snd, BS.MARK);
    if self.marks[cell] == kind then
        self.marks[cell] = nil;
    else
        self.marks[cell] = kind;
    end
end

function TCA_BloodUI:onRightMouseDown(x, y)
    return true;
end

function TCA_BloodUI:onRightMouseUp(x, y)
    if self.stage == "scope" and self:isInField(x, y) then
        local cell = self:findCellAt(x, y);
        if cell then
            self:toggleMark(cell, "healthy");
        end
    end
    return true;
end

function TCA_BloodUI:getInfectedRatio()
    local infected = self:countMarks("infected");
    local total = infected + self:countMarks("healthy");
    if total == 0 then
        return nil, 0;
    end
    return infected / total, total;
end

function TCA_BloodUI:getRatioText()
    local ratio, total = self:getInfectedRatio();
    if not ratio then
        return getText("IGUI_TCA_BloodRatio", "-");
    end
    return getText("IGUI_TCA_BloodRatio", math.floor(ratio * 100 + 0.5) .. " %  (" .. self:countMarks("infected") .. "/" .. total .. ")");
end

function TCA_BloodUI:onMouseUpOutside(x, y)
    self:onMouseUp(x, y);
end

function TCA_BloodUI:getFocusBarRect()
    local k = self.k;
    return self.viewX + self.viewS + 5 * k, self.viewY + 10 * k, 9 * k, self.viewS - 20 * k;
end

function TCA_BloodUI:isOnFocusBar(x, y)
    local bx, by, bw, bh = self:getFocusBarRect();
    return x >= bx - 3 * self.k and x <= bx + bw + 3 * self.k and y >= by - 10 * self.k and y <= by + bh + 10 * self.k;
end

function TCA_BloodUI:getFocusFromMouse()
    local bx, by, bw, bh = self:getFocusBarRect();
    return clamp(100 - (self:getMouseY() - by) / bh * 100, 0, 100);
end

function TCA_BloodUI:drawFocusBar()
    local k = self.k;
    local x, y, w, h = self:getFocusBarRect();
    self:drawRect(x, y, w, h, 1, 0.05, 0.05, 0.06);
    self:drawRectBorder(x, y, w, h, 1, 0.35, 0.35, 0.38);
    local thick = math.max(1, math.floor(k));
    for i = 1, 19 do
        local major = i % 5 == 0;
        local tw = major and w - 2 or (w - 2) * 0.5;
        local light = major and 0.55 or 0.3;
        self:drawRect(x + 1, math.floor(y + h * i / 20 - thick / 2), tw, thick, 1, light, light, light);
    end
    local py = y + h * (1 - self.focus / 100);
    self:drawRect(x - 2 * k, py - 2 * k, w + 4 * k, 4 * k, 1, 0.95, 0.8, 0.35);
end

function TCA_BloodUI:onMouseWheel(del)
    if self.stage == "scope" then
        self.focusTarget = clamp(self.focusTarget + del * TCA_BloodUI.FOCUS_STEP, 0, 100);
    end
    return true;
end

function TCA_BloodUI:hasGauge()
    return self.level >= TCA_BloodUI.GAUGE_LEVEL;
end

function TCA_BloodUI:getInstructionKey()
    if self.stage == "smear" then
        return "IGUI_TCA_BloodDoSmear";
    elseif self.stage == "stain" then
        if not self:hasGauge() then
            return "IGUI_TCA_BloodDoStainBlind";
        end
        return "IGUI_TCA_BloodDoStain";
    elseif self.stage == "scope" then
        return "IGUI_TCA_BloodDoScope";
    end
    return nil;
end

function TCA_BloodUI:updateSound(before)
    local travel = self.progress - before;
    local speed = 0;
    if self.dt > 0 then
        speed = clamp(travel * TCA_BloodUI.SMEAR_SOUND_MS / self.dt, 0, 1);
    end
    BS.loop(self.snd, BS.SMEAR, travel > 0.0001, 0.45 + 0.55 * speed, self.dt);
    BS.dripping(self.snd, self.staining and not isGamePaused(), self.openTime, TCA_BloodUI.DROP_MS);
    if self.stage == "scope" then
        BS.focus(self.snd, self.focusTarget);
    end
end

function TCA_BloodUI:prerender()
    TCA_UIDrag.update(self);
    ISPanel.prerender(self);
    local now = getTimestampMs();
    self.dt = clamp(now - self.lastTime, 0, 200);
    self.lastTime = now;
    local before = self.progress;
    if self.stage == "smear" then
        self:updateSmear();
    elseif self.stage == "stain" then
        self:updateStain();
    elseif self.stage == "waiting" then
        self:updateWaiting();
    elseif self.stage == "scope" then
        self:updateScope();
    end
    self:updateSound(before);
    self:drawTextCentre(getText("IGUI_TCA_BloodTitle"), self.width / 2, self.titleY, 1, 1, 1, 1, self.fontMedium);
    local key = self:getInstructionKey();
    if key then
        self:drawTextCentre(getText(key), self.width / 2, self.instructionsY, 0.8, 0.8, 0.8, 1, self.fontSmall);
    end
end

function TCA_BloodUI:render()
    ISPanel.render(self);
    self:drawRect(self.viewX, self.viewY, self.viewS, self.viewS, 1, 0.13, 0.14, 0.15);
    self:setStencilRect(self.viewX, self.viewY, self.viewS, self.viewS);
    if self.data then
        self:drawField();
    else
        self:drawSlide();
    end
    self:clearStencilRect();
    self:drawRectBorder(self.viewX, self.viewY, self.viewS, self.viewS, 1, 0.3, 0.3, 0.32);
    if self.data then
        self:drawFocusBar();
        self:drawScopePanel();
    else
        self:drawPrepPanel();
    end
    if self:isPipetteShown() then
        self:drawPipette();
    end
    if self.stage == "scope" then
        self:drawWarnings();
        self:drawIdentify();
        self:drawLegendHelp();
    elseif self.stage == "done" then
        self:drawReport();
    end
end

function TCA_BloodUI:getSmearColor(column, stain)
    local t = clamp(stain, 0, BL.STAIN_LIMIT);
    local r = mix(0.6, 0.5, math.min(1, t));
    local g = mix(0.06, 0.22, math.min(1, t));
    local b = mix(0.06, 0.62, math.min(1, t));
    if t > 1 then
        local dark = 1 - (t - 1) / (BL.STAIN_LIMIT - 1) * 0.75;
        r = r * dark;
        g = g * dark;
        b = b * dark;
    end
    local alpha = 0.55;
    if column == BL.COL_THIN then
        alpha = 0.14;
    elseif column == BL.COL_THICK then
        alpha = 0.95;
    end
    return r, g, b, alpha;
end

function TCA_BloodUI:drawSlide()
    local x, y, w, h = self:getSlideRect();
    self:drawTextureScaled(self.tex.slide, x, y, w, h, 1, 1, 1, 1);
    local sx, sy, sw, sh = self:getSmearRect();
    local colW = sw / BL.COLS;
    for i = 1, BL.COLS do
        local column = self.cols[i];
        local part = 1;
        if column == nil then
            part = clamp(self.progress * BL.COLS - (i - 1), 0, 1);
            column = BL.classifyColumn(math.max(BL.COL_MIN_MS, self.colTime[i]), self.level);
        end
        if part > 0 then
            local r, g, b, a = self:getSmearColor(column, self.stain);
            local left = math.floor(sx + (i - 1) * colW);
            local right = math.floor(sx + (i - 1 + part) * colW);
            self:drawRect(left, sy, right - left, sh, a, r, g, b);
        end
    end
    if self.stage == "stain" then
        self:drawStainGauge();
    end
    if self.stage ~= "smear" then
        return;
    end
    self:drawPaceGauge();
    local px = sx + sw * self.progress;
    local pw = 34 * self.k;
    local dropAlpha = clamp(1 - self.progress * 3, 0, 1);
    if dropAlpha > 0 then
        local size = sh * 0.6;
        self:drawTextureScaled(self.tex.drop, px + pw * 0.4, sy + (sh - size) / 2, size, size, dropAlpha, 1, 1, 1);
    end
    self:drawTextureScaled(self.tex.spreader, px - 4 * self.k, sy - sh * 0.3, pw, sh * 1.6, 1, 1, 1, 1);
    if not self.spreading then
        local glow = 0.5 + 0.3 * math.sin(getTimestampMs() / 250);
        self:drawRectBorder(px - 6 * self.k, sy - sh * 0.34, pw + 4 * self.k, sh * 1.68, glow, 0.2, 0.9, 0.3);
    end
end

function TCA_BloodUI:drawCell(cell, size, alpha)
    if not cell.sharpAt then
        cell.sharpAt = BL.getFocusAt(self.data, cell.x, cell.y) - cell.depth;
    end
    local delta = math.abs(self.focus - cell.sharpAt) - TCA_BloodUI.FOCUS_DEPTH;
    local blur = clamp(delta / TCA_BloodUI.FOCUS_RANGE, 0, 1);
    local far = clamp((delta - TCA_BloodUI.FOCUS_RANGE) / TCA_BloodUI.FOCUS_FADE, 0, 1);
    alpha = alpha * (1 - TCA_BloodUI.FOCUS_FADE_MAX * far);
    local sx, sy = self:worldToScreen(cell.x, cell.y);
    local d = size * cell.size * self:getScale() * (1 + TCA_BloodUI.BLUR_GROWTH * blur);
    local level = math.floor(blur * TCA_BloodUI.BLUR_LEVELS + 0.5);
    if level > 0 then
        d = d * TCA_BloodUI.BLUR_PADDING;
    end
    self:drawRotated(TCA_BloodUI.cellTex[cell.kind][cell.variant][level], sx, sy, d, cell, cell.light, alpha);
end

function TCA_BloodUI:drawRotated(tex, sx, sy, d, cell, light, alpha)
    sx = sx + self.absX;
    sy = sy + self.absY;
    local c = cell.cosA * d / 2;
    local s = cell.sinA * d / 2;
    self:drawTextureAllPoint(tex, sx - c + s, sy - s - c, sx + c + s, sy + s - c, sx + c - s, sy + s + c, sx - c - s, sy - s + c, light, light, light, alpha);
end

function TCA_BloodUI:drawLensDirt()
    local count = math.floor(self.dirt * TCA_BloodUI.DIRT_MAX);
    local seed = 5;
    if self.square then
        seed = self.square:getX() * 7 + self.square:getY() * 13;
    end
    local random = BL.newRandom(seed);
    for i = 1, count do
        local spot = {};
        local angle = random() * math.pi * 2;
        local reach = math.sqrt(random()) * self.viewS * 0.43;
        BL.setAngle(spot, random);
        local level = 1 + math.floor(random() * 3);
        local size = (7 + random() * 15) * self:getScale() * TCA_BloodUI.BLUR_PADDING;
        local variant = 3;
        if random() < 0.2 then
            variant = 1;
            size = size * 1.8;
        end
        local sx = self.viewX + self.viewS / 2 + math.cos(angle) * reach;
        local sy = self.viewY + self.viewS / 2 + math.sin(angle) * reach;
        self:drawRotated(TCA_BloodUI.cellTex.debris[variant][level], sx, sy, size, spot, 0.8, 0.55 + 0.35 * random());
    end
end

function TCA_BloodUI:drawHaze()
    local random = BL.newRandom(self.data.seed * 29 + 7);
    local s = self:getScale();
    for i = 1, 26 do
        local x = random() * BL.WORLD_W;
        local y = random() * BL.WORLD_H;
        local size = (60 + random() * 120) * s;
        local pink = random();
        local sx, sy = self:worldToScreen(x, y);
        if sx + size > self.viewX and sx - size < self.viewX + self.viewS and sy + size > self.viewY and sy - size < self.viewY + self.viewS then
            self:drawTextureScaled(self.tex.haze, sx - size, sy - size, size * 2, size * 2, 0.3, 0.78 + 0.12 * pink, 0.7, 0.86 - 0.16 * pink);
        end
    end
end

function TCA_BloodUI:drawField()
    self.absX = self:getAbsoluteX();
    self.absY = self:getAbsoluteY();
    local x, y, s = self.viewX, self.viewY, self.viewS;
    self:drawRect(x, y, s, s, 1, 0.93, 0.89, 0.85);
    self:drawHaze();
    local reach = TCA_BloodUI.FIELD * 0.46 + TCA_BloodUI.CELL_MAX * 0.8;
    local tx1 = math.floor((self.camX - reach) / BL.TILE);
    local tx2 = math.floor((self.camX + reach) / BL.TILE);
    local ty1 = math.floor((self.camY - reach) / BL.TILE);
    local ty2 = math.floor((self.camY + reach) / BL.TILE);
    local tiles = {};
    for tx = tx1, tx2 do
        for ty = ty1, ty2 do
            local tile = BL.getTile(self.data, tx, ty);
            if tile then
                table.insert(tiles, tile);
            end
        end
    end
    for layer = 1, BL.LAYERS do
        for i = 1, #tiles do
            self:drawLayer(tiles[i].layers[layer], reach);
        end
    end
    for i = 1, #tiles do
        for j = 1, #tiles[i].special do
            if self.marks[tiles[i].special[j]] then
                self:drawMark(tiles[i].special[j], self.marks[tiles[i].special[j]]);
            end
        end
    end
    local over = clamp((self.data.stain - BL.STAIN_MAX) / (BL.STAIN_LIMIT - BL.STAIN_MAX), 0, 1);
    if over > 0 then
        self:drawRect(x, y, s, s, over * 0.85, 0.2, 0.08, 0.32);
    end
    self:drawLensDirt();
    self:drawTextureScaled(self.tex.eyepiece, x, y, s, s, 1, 1, 1, 1);
end

function TCA_BloodUI:drawLayer(cells, reach)
    for i = 1, #cells do
        local cell = cells[i];
        local dx = cell.x - self.camX;
        local dy = cell.y - self.camY;
        if dx * dx + dy * dy < reach * reach then
            local size = TCA_BloodUI.CELL_SIZES[cell.kind];
            local alpha = 0.04 + 0.96 * self.visibility;
            if cell.kind == "debris" then
                alpha = 0.85;
            elseif cell.kind == "red" or cell.kind == "redodd" then
                alpha = 0.4 + 0.5 * self.visibility;
            end
            self:drawCell(cell, size, alpha);
        end
    end
end

function TCA_BloodUI:drawMark(cell, kind)
    local r1, g1, b1 = 0.75, 0.08, 0.08;
    if kind == "healthy" then
        r1, g1, b1 = 0.08, 0.3, 0.85;
    end
    local sx, sy = self:worldToScreen(cell.x, cell.y);
    local r = (TCA_BloodUI.CELL_SIZES[cell.kind] * cell.size / 2 + 2) * self:getScale();
    for i = 0, 1 do
        self:drawRectBorder(sx - r + i, sy - r + i, (r - i) * 2, (r - i) * 2, 1, r1, g1, b1);
    end
end

function TCA_BloodUI:drawPanelText(text, y, bright)
    self:drawText(text, self.panelX, y, bright, bright, bright, 1, self.fontSmall);
    return y + self.smallH + 4 * self.k;
end

function TCA_BloodUI:drawGaugeCursor(x, y, h, color)
    local k = self.k;
    self:drawRect(x - 2 * k, y - 5 * k, 4 * k, h + 10 * k, 1, 1, 1, 1);
    self:drawRectBorder(x - 2 * k, y - 5 * k, 4 * k, h + 10 * k, 1, color.r, color.g, color.b);
end

function TCA_BloodUI:drawGaugeText(y, text, color, whyKey)
    local cx = self.viewX + self.viewS / 2;
    self:drawTextCentre(text, cx, y - self.mediumH - 10 * self.k, color.r, color.g, color.b, 1, self.fontMedium);
    self:drawTextCentre(getText(whyKey), cx, y + 34 * self.k + self.smallH, 0.65, 0.65, 0.65, 1, self.fontSmall);
end

function TCA_BloodUI:getGaugeRect()
    local x, y, w, h = self:getSlideRect();
    return x, y + h * 1.25 + self.mediumH + 10 * self.k, w, 14 * self.k;
end

function TCA_BloodUI:getPacePosition(ms)
    local fastest = math.log(TCA_BloodUI.PACE_FASTEST_MS);
    local slowest = math.log(TCA_BloodUI.PACE_SLOWEST_MS);
    return clamp((slowest - math.log(ms)) / (slowest - fastest), 0, 1);
end

function TCA_BloodUI:getPaceMs()
    local ms = TCA_BloodUI.PACE_SLOWEST_MS;
    if self.pace > 1 / TCA_BloodUI.PACE_SLOWEST_MS then
        ms = 1 / self.pace;
    end
    return math.max(TCA_BloodUI.PACE_FASTEST_MS, ms);
end

function TCA_BloodUI:drawPaceScale(x, y, w, h)
    local minMs, maxMs = BL.getColumnLimits(self.level);
    local slowEnd = self:getPacePosition(maxMs);
    local fastStart = self:getPacePosition(minMs);
    self:drawRect(x, y, w * slowEnd, h, 1, RED.r, RED.g, RED.b);
    self:drawRect(x + w * slowEnd, y, w * (fastStart - slowEnd), h, 1, GREEN.r, GREEN.g, GREEN.b);
    self:drawRect(x + w * fastStart, y, w * (1 - fastStart), h, 1, RED.r, RED.g, RED.b);
    local textY = y + h + 6 * self.k;
    self:drawText(getText("IGUI_TCA_BloodPaceSlow"), x, textY, 0.8, 0.8, 0.8, 1, self.fontSmall);
    self:drawTextRight(getText("IGUI_TCA_BloodPaceFast"), x + w, textY, 0.8, 0.8, 0.8, 1, self.fontSmall);
end

function TCA_BloodUI:drawPaceGauge()
    local x, y, w, h = self:getGaugeRect();
    local gauge = self:hasGauge();
    if gauge then
        self:drawPaceScale(x, y, w, h);
    end
    local text = "";
    local color = LIGHT_GREEN;
    if self.spreading and self.progress > 0 then
        local ms = self:getPaceMs();
        local column = BL.classifyColumn(ms, self.level);
        text = getText("IGUI_TCA_BloodPaceGood");
        if column == BL.COL_THICK then
            text = getText("IGUI_TCA_BloodPaceSlow");
            color = LIGHT_RED;
        elseif column == BL.COL_THIN then
            text = getText("IGUI_TCA_BloodPaceFast");
            color = LIGHT_RED;
        end
        if gauge then
            self:drawGaugeCursor(x + w * self:getPacePosition(ms), y, h, color);
        end
    end
    self:drawGaugeText(y, text, color, "IGUI_TCA_BloodWhySmear");
end

function TCA_BloodUI:drawStainScale(x, y, w, h)
    local steps = 40;
    for i = 0, steps - 1 do
        local r, g, b = self:getSmearColor(BL.COL_GOOD, (i + 0.5) / steps * BL.STAIN_LIMIT);
        local left = math.floor(x + w * i / steps);
        self:drawRect(left, y, math.floor(x + w * (i + 1) / steps) - left, h, 1, r, g, b);
    end
    local goodX = x + w * BL.STAIN_MIN / BL.STAIN_LIMIT;
    local goodW = w * (BL.STAIN_MAX - BL.STAIN_MIN) / BL.STAIN_LIMIT;
    for i = 0, 1 do
        self:drawRectBorder(goodX - i, y - 2 * self.k - i, goodW + i * 2, h + 4 * self.k + i * 2, 1, LIGHT_GREEN.r, LIGHT_GREEN.g, LIGHT_GREEN.b);
    end
    local textY = y + h + 6 * self.k;
    self:drawText(getText("IGUI_TCA_BloodStainPale"), x, textY, 0.8, 0.8, 0.8, 1, self.fontSmall);
    self:drawTextCentre(getText("IGUI_TCA_BloodStainGood"), goodX + goodW / 2, textY, LIGHT_GREEN.r, LIGHT_GREEN.g, LIGHT_GREEN.b, 1, self.fontSmall);
    self:drawTextRight(getText("IGUI_TCA_BloodStainDark"), x + w, textY, 0.8, 0.8, 0.8, 1, self.fontSmall);
end

function TCA_BloodUI:drawStainGauge()
    local x, y, w, h = self:getGaugeRect();
    local text = "";
    local color = LIGHT_RED;
    if BL.getStainQuality(self.stain) >= 1 then
        color = LIGHT_GREEN;
    end
    if self.staining then
        text = getText(BL.getStainKey(self.stain));
    end
    if self:hasGauge() then
        self:drawStainScale(x, y, w, h);
        self:drawGaugeCursor(x + w * self.stain / BL.STAIN_LIMIT, y, h, color);
    end
    self:drawGaugeText(y, text, color, "IGUI_TCA_BloodWhyStain");
end

function TCA_BloodUI:getSmearLines(cols)
    local thick = BL.countColumns(cols, BL.COL_THICK);
    local thin = BL.countColumns(cols, BL.COL_THIN) - self.unspread;
    local lines = { getText("IGUI_TCA_BloodReadable", math.floor(BL.getSmearQuality(cols) * 100) .. " %") };
    if thick > 0 then
        table.insert(lines, getText("IGUI_TCA_BloodTooThick", thick .. "/" .. BL.COLS));
    end
    if thin > 0 then
        table.insert(lines, getText("IGUI_TCA_BloodTooThin", thin .. "/" .. BL.COLS));
    end
    if self.unspread > 0 then
        table.insert(lines, getText("IGUI_TCA_BloodUnspread", self.unspread .. "/" .. BL.COLS));
    end
    return lines;
end

function TCA_BloodUI:getColsText()
    local text = "";
    for i = 1, BL.COLS do
        text = text .. tostring(math.floor(self.cols[i] or BL.COL_THIN));
    end
    return text;
end

function TCA_BloodUI:drawPrepPanel()
    local y = self.viewY;
    if self.stage == "smear" then
        y = self:drawPanelText(getText("IGUI_TCA_BloodHintFast"), y, 0.75);
        y = self:drawPanelText(getText("IGUI_TCA_BloodHintSlow"), y, 0.75);
        self:drawPanelText(getText("IGUI_TCA_BloodHintOnce"), y, 0.75);
        return;
    end
    y = self:drawPanelText(getText("IGUI_TCA_BloodSmearResult"), y, 1);
    local lines = self:getSmearLines(self:getColsText());
    for i = 1, #lines do
        y = self:drawPanelText(lines[i], y, 0.8);
    end
end

function TCA_BloodUI:drawScopePanel()
    local k = self.k;
    local y = self.viewY;
    y = self:drawPanelText(getText("IGUI_TCA_BloodSample", self.data.code), y, 1);
    local size = TCA_BloodUI.LEGEND_SIZE * k;
    self.unknownRows = {};
    for i = 1, #TCA_BloodUI.LEGEND do
        local label = TCA_BloodUI.LEGEND[i][1];
        local kind = TCA_BloodUI.LEGEND[i][2];
        self:drawRect(self.panelX, y, size, size, 1, 0.93, 0.9, 0.84);
        if TCA_BloodUI.LEGEND_LEARNED[kind] and not self.knowsInfected then
            table.insert(self.unknownRows, y);
            self:drawRect(self.panelX, y, size, size, 1, 0.2, 0.2, 0.22);
            self:drawTextCentre("?", self.panelX + size / 2, y + (size - self.mediumH) / 2, 1, 0.8, 0.35, 1, self.fontMedium);
        else
            self:drawTextureScaled(TCA_BloodUI.cellTex[kind][1][0], self.panelX + 2 * k, y + 2 * k, size - 4 * k, size - 4 * k, 1, 1, 1, 1);
        end
        self:drawText(getText("IGUI_TCA_BloodCell_" .. label), self.panelX + size + 8 * k, y + (size - self.smallH) / 2, 0.85, 0.85, 0.85, 1, self.fontSmall);
        y = y + size + 3 * k;
    end
    y = self:drawPanelText(self:getRatioText(), y, 1);
    y = self:drawPanelText(getText("IGUI_TCA_BloodCoverage", self:getCoverage() .. " %"), y, 1);
    y = y + self:drawMap(y) + 6 * k;
    if self.readable < BL.COLS * BL.ROWS then
        y = self:drawPanelText(getText("IGUI_TCA_BloodReadable", math.floor(self.readable * 100 / (BL.COLS * BL.ROWS)) .. " %"), y, 0.7);
    end
    if TCA_Client.isDebug() then
        self:drawPanelText("DEBUG virus=" .. tostring(math.floor(self.data.count)) .. " bact=" .. tostring(math.floor(self.data.bactCount)) .. " sepsis=" .. tostring(math.floor(self.data.sepsis * 100)) .. " healthy=" .. tostring(math.floor(self.data.healthyLeft * 100)), self.viewY + self.viewS + 6 * k, 0.6);
    end
end

function TCA_BloodUI:drawMap(y)
    local w = self.panelW;
    local cw = w / BL.COLS;
    local h = cw * BL.ROWS;
    for tx = 0, BL.COLS - 1 do
        local column = BL.getColumn(self.data, tx);
        for ty = 0, BL.ROWS - 1 do
            local r, g, b = 0.3, 0.3, 0.34;
            if column == BL.COL_THIN then
                r, g, b = 0.12, 0.12, 0.13;
            elseif column == BL.COL_THICK then
                r, g, b = 0.32, 0.07, 0.07;
            elseif (self.explored[tx .. "," .. ty] or 0) >= TCA_BloodUI.EXPLORE_MS then
                r, g, b = 0.25, 0.6, 0.35;
            end
            self:drawRect(self.panelX + tx * cw, y + ty * cw, cw - 1, cw - 1, 1, r, g, b);
        end
    end
    local px = self.panelX + self.camX / BL.TILE * cw;
    local py = y + self.camY / BL.TILE * cw;
    local r = TCA_BloodUI.FIELD / BL.TILE * cw / 2;
    self:drawRectBorder(px - r, py - r, r * 2, r * 2, 1, 1, 1, 1);
    return h;
end

function TCA_BloodUI:isPipetteShown()
    if self.stage ~= "stain" or not self:getIsVisible() then
        return false;
    end
    if self.staining then
        return true;
    end
    local mx = self:getMouseX();
    local my = self:getMouseY();
    return mx >= self.viewX and my >= self.viewY and mx < self.viewX + self.viewS and my < self.viewY + self.viewS;
end

function TCA_BloodUI:drawPipette()
    local k = self.k;
    local mx = self:getMouseX();
    local my = self:getMouseY();
    local tipY = my - TCA_BloodUI.PIPETTE_LIFT * k;
    if self.staining then
        local size = TCA_BloodUI.DROP_SIZE * k;
        for i = 0, 1 do
            local t = ((getTimestampMs() - self.openTime) / TCA_BloodUI.DROP_MS + i * 0.5) % 1;
            local y = tipY + (my - tipY) * t * t;
            self:drawTextureScaled(self.tex.dyeDrop, mx - size / 2, y - size / 2, size, size, 1, 1, 1, 1);
        end
    end
    local w = TCA_BloodUI.PIPETTE_W * k;
    local h = TCA_BloodUI.PIPETTE_H * k;
    self:drawTextureScaled(self.tex.pipette, mx - w * TCA_BloodUI.PIPETTE_TIP_X, tipY - h * TCA_BloodUI.PIPETTE_TIP_Y, w, h, 1, 1, 1, 1);
end

function TCA_BloodUI.onTickHideCursor()
    local ui = TCA_BloodUI.instance;
    if ui and ui:isPipetteShown() then
        Mouse.setCursorVisible(false);
    end
end

Events.OnTick.Add(TCA_BloodUI.onTickHideCursor);
Events.OnTickEvenPaused.Add(TCA_BloodUI.onTickHideCursor);

function TCA_BloodUI:getWarningKey()
    local stain = self.data.stain;
    if stain < BL.STAIN_MIN then
        return "IGUI_TCA_BloodWarnPale";
    elseif stain > BL.STAIN_MAX then
        return "IGUI_TCA_BloodWarnDark";
    elseif self.dirt >= TCA_BloodUI.DIRT_WARN then
        return "IGUI_TCA_BloodWarnDirt";
    elseif self.found.positive and self.found.bacterial then
        return "IGUI_TCA_BloodWarnBoth";
    end
    return nil;
end

function TCA_BloodUI:drawWarnings()
    local x = self.viewX + self.viewS / 2;
    local y = self.viewY + self.viewS + 6 * self.k;
    local key = self:getWarningKey();
    if key then
        self:drawTextCentre(getText(key), x, y, LIGHT_RED.r, LIGHT_RED.g, LIGHT_RED.b, 1, self.fontSmall);
    elseif self.data.corpse then
        self:drawTextCentre(getText("IGUI_TCA_BloodHintCorpse"), x, y, 0.85, 0.75, 0.5, 1, self.fontSmall);
    end
    local low = math.floor(BL.STAGE_LIMITS[1] * 100) .. " %";
    local high = math.floor(BL.STAGE_LIMITS[2] * 100) .. " %";
    local guide = getText("IGUI_TCA_BloodStageGuide", low, high);
    if self.found.bacterial and not self.found.positive and self.knowsInfected then
        guide = getText("IGUI_TCA_BloodSepsisGuide");
    end
    self:drawTextCentre(guide, self.width / 2, y + self.smallH + 2 * self.k, 0.65, 0.65, 0.65, 1, self.fontSmall);
end

function TCA_BloodUI:drawLegendHelp()
    if self.knowsInfected or not self.unknownRows then
        return;
    end
    local mx = self:getMouseX();
    local my = self:getMouseY();
    local hovered = false;
    for i = 1, #self.unknownRows do
        if my >= self.unknownRows[i] and my <= self.unknownRows[i] + TCA_BloodUI.LEGEND_SIZE * self.k then
            hovered = true;
        end
    end
    if not hovered or mx < self.panelX or mx > self.panelX + self.panelW then
        return;
    end
    local book = getItemNameFromFullType(TCA.Knowledge.TIERS[1].book);
    local text = getText("IGUI_TCA_BloodUnknownCell", book, BL.LEGEND_LEVEL);
    local w = getTextManager():MeasureStringX(self.fontSmall, text) + 12 * self.k;
    local x = math.max(4, math.min(mx, self.width - w - 4));
    local y = my + 16 * self.k;
    self:drawRect(x, y, w, self.smallH + 6 * self.k, 0.95, 0.05, 0.05, 0.06);
    self:drawText(text, x + 6 * self.k, y + 3 * self.k, 1, 1, 1, 1, self.fontSmall);
end

function TCA_BloodUI:drawIdentify()
    if self.level < TCA_BloodUI.IDENTIFY_LEVEL or self.drag then
        return;
    end
    local mx = self:getMouseX();
    local my = self:getMouseY();
    local cell = self:findCellAt(mx, my);
    if not cell then
        return;
    end
    local text = getText("IGUI_TCA_BloodCell_" .. cell.kind);
    local w = getTextManager():MeasureStringX(self.fontSmall, text) + 12 * self.k;
    local x = math.min(mx + 14 * self.k, self.viewX + self.viewS - w);
    local y = my + 14 * self.k;
    self:drawRect(x, y, w, self.smallH + 6 * self.k, 0.9, 0.05, 0.05, 0.06);
    self:drawText(text, x + 6 * self.k, y + 3 * self.k, 1, 1, 1, 1, self.fontSmall);
end

function TCA_BloodUI.getVerdictText(verdict, stage, bactStage)
    local key = TCA_BloodUI.VERDICT_KEYS[verdict];
    if bactStage == 2 and TCA_BloodUI.SEPSIS_KEYS[verdict] then
        key = TCA_BloodUI.SEPSIS_KEYS[verdict];
    elseif bactStage == 1 and verdict == "bacterial" then
        key = "IGUI_TCA_BloodLocal";
    end
    if not key then
        return "?";
    end
    if (verdict == "positive" or verdict == "both") and stage and stage > 0 then
        return getText(key) .. " (" .. getText("IGUI_TCA_BloodStage" .. tostring(math.floor(stage))) .. ")";
    end
    return getText(key);
end

function TCA_BloodUI:drawReport()
    local k = self.k;
    local tm = getTextManager();
    local lines = self:getSmearLines(self.data.cols);
    local stainText = math.floor(BL.getStainQuality(self.data.stain) * 100) .. " % (" .. getText(BL.getStainKey(self.data.stain)) .. ")";
    table.insert(lines, getText("IGUI_TCA_BloodStainQuality", stainText));
    table.insert(lines, getText("IGUI_TCA_BloodCoverage", self:getCoverage() .. " %"));
    table.insert(lines, self:getRatioText());
    for i, kind in ipairs({ "smear", "scope" }) do
        if self.xpTexts[kind] then
            table.insert(lines, self.xpTexts[kind]);
        end
    end
    local title = getText("IGUI_TCA_BloodReport", self.data.code);
    local verdict = TCA_BloodUI.getVerdictText(self.verdict, self.infectionStage, self.bactStage);
    local w = math.max(tm:MeasureStringX(self.fontMedium, title), tm:MeasureStringX(self.fontMedium, verdict));
    for i = 1, #lines do
        w = math.max(w, tm:MeasureStringX(self.fontSmall, lines[i]));
    end
    w = w + 30 * k;
    local h = self.mediumH * 2 + #lines * (self.smallH + 2 * k) + 46 * k;
    local x = self.viewX + (self.viewS - w) / 2;
    local y = self.viewY + (self.viewS - h) / 2;
    self:drawRect(x, y, w, h, 0.92, 0.05, 0.05, 0.06);
    self:drawRectBorder(x, y, w, h, 1, 0.6, 0.6, 0.65);
    y = y + 12 * k;
    self:drawTextCentre(title, x + w / 2, y, 1, 1, 1, 1, self.fontMedium);
    y = y + self.mediumH + 10 * k;
    for i = 1, #lines do
        self:drawTextCentre(lines[i], x + w / 2, y, 0.8, 0.8, 0.8, 1, self.fontSmall);
        y = y + self.smallH + 2 * k;
    end
    self:drawTextCentre(verdict, x + w / 2, y + 10 * k, 1, 0.9, 0.5, 1, self.fontMedium);
end

function TCA_BloodUI:closeSilently()
    BS.close(self.snd);
    local dirt = self.dirt;
    if self.data then
        dirt = dirt + BL.DIRT_PER_USE;
    end
    if self.focusTarget ~= self.focusStart or dirt ~= self.dirt then
        BL.storeMicroscope(self.square, self.focusTarget, dirt);
        self.focusStart = self.focusTarget;
        self.dirt = dirt;
    end
    self:setCapture(false);
    self:setVisible(false);
    self:removeFromUIManager();
    if TCA_BloodUI.instance == self then
        TCA_BloodUI.instance = nil;
    end
end

function TCA_BloodUI.open(character, itemId, isSmear, square)
    if TCA_BloodUI.instance then
        TCA_BloodUI.instance:closeSilently();
    end
    local k = TCA_UIScale.get(TCA_BloodUI.WIDTH, TCA_BloodUI.HEIGHT);
    local w = math.floor(TCA_BloodUI.WIDTH * k);
    local h = math.floor(TCA_BloodUI.HEIGHT * k);
    local x = (getCore():getScreenWidth() - w) / 2;
    local y = (getCore():getScreenHeight() - h) / 2;
    local ui = TCA_BloodUI:new(x, y, w, h, character, itemId, isSmear);
    ui.square = square;
    ui.uiScale = k;
    ui:initialise();
    ui:instantiate();
    TCA_UIDrag.restore(ui, "blood");
    ui:addToUIManager();
    TCA_BloodUI.instance = ui;
    return ui;
end

function TCA_BloodUI:new(x, y, width, height, character, itemId, isSmear)
    local o = ISPanel.new(self, x, y, width, height);
    o.character = character;
    o.itemId = itemId;
    o.isSmear = isSmear;
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 0.95 };
    o.borderColor = { r = 0.5, g = 0.5, b = 0.5, a = 1 };
    o.moveWithMouse = false;
    return o;
end
