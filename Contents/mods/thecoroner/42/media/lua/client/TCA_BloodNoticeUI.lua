require "ISUI/ISPanel";
require "TCA_BloodCard";
require "TCA_BloodSound";
require "TCA_UIDrag";
require "TCA_UIScale";

TCA_BloodNoticeUI = ISPanel:derive("TCA_BloodNoticeUI");

TCA_BloodNoticeUI.WIDTH = 760;
TCA_BloodNoticeUI.HEIGHT = 500;
TCA_BloodNoticeUI.RESULT_W = 250;
TCA_BloodNoticeUI.WELL_R = 17;
TCA_BloodNoticeUI.CLUMPS = 12;

TCA_BloodNoticeUI.STEPS = {
    { title = "IGUI_TCA_KitNoticeBlood", lines = { "IGUI_TCA_CardHintBlood1", "IGUI_TCA_CardHintBlood2" } },
    { title = "IGUI_TCA_KitNoticeReagents", lines = { "IGUI_TCA_CardHintReagent1", "IGUI_TCA_CardHintReagent2" } },
    { title = "IGUI_TCA_KitNoticeMix", lines = { "IGUI_TCA_CardHintMix1", "IGUI_TCA_CardHintMix2" } },
    { title = "IGUI_TCA_KitNoticeRead", lines = { "IGUI_TCA_KitNoticeRock", "IGUI_TCA_CardGuide", "IGUI_TCA_CardRule3", "IGUI_TCA_KitNoticeOld" } },
};

TCA_BloodNoticeUI.RESULTS = {
    { a = true, b = false, group = "A" },
    { a = false, b = true, group = "B" },
    { a = true, b = true, group = "AB" },
    { a = false, b = false, group = "O" },
};

local K = TCA.BloodCard;
local BL = TCA.Blood;

function TCA_BloodNoticeUI:initialise()
    ISPanel.initialise(self);
    TCA_UIScale.apply(self, self.uiScale or 1);
    local k = self.k;
    self.margin = 22 * k;
    self.titleY = 14 * k;
    self.viewY = self.titleY + self.mediumH + 12 * k;
    self.buttonH = math.max(25 * k, self.smallH + 6);
    self.buttonY = self.height - self.buttonH - 14 * k;
    self.resultW = TCA_BloodNoticeUI.RESULT_W * k;
    self.resultX = self.width - self.margin - self.resultW;
    self.textW = self.resultX - self.margin - 22 * k;
    self.liquid = getTexture("media/textures/blood/card_liquid.png");
    self.clump = getTexture("media/textures/blood/card_clump_1.png");
    self.wrapped = {};
    local random = BL.newRandom(11);
    self.spots = {};
    for i = 1, TCA_BloodNoticeUI.CLUMPS do
        local angle = random() * math.pi * 2;
        local reach = math.sqrt(random()) * 0.62;
        self.spots[i] = { x = math.cos(angle) * reach, y = math.sin(angle) * reach, size = 0.2 + 0.14 * random() };
    end
end

function TCA_BloodNoticeUI:createChildren()
    ISPanel.createChildren(self);
    local w = 180 * self.k;
    self.closeButton = TCA_UIScale.button(self, (self.width - w) / 2, self.buttonY, w, self.buttonH, getText("IGUI_TCA_Finish"), self, TCA_BloodNoticeUI.onClose);
    self:addChild(self.closeButton);
end

function TCA_BloodNoticeUI:drawInk(text, x, y, font)
    self:drawText(text, x, y, 0.1, 0.11, 0.16, 1, font);
end

function TCA_BloodNoticeUI:getStepText(key)
    if key == "IGUI_TCA_CardGuide" then
        return getText(key, K.READ_MIN .. " s", K.READ_MAX .. " s");
    end
    return getText(key);
end

function TCA_BloodNoticeUI:drawParagraph(text, x, y, width)
    local lines = TCA_BloodCardUI.getWrapped(self, text, width);
    for i = 1, #lines do
        self:drawInk(lines[i], x, y, self.fontSmall);
        y = y + self.smallH;
    end
    return y + 3 * self.k;
end

function TCA_BloodNoticeUI:drawWell(cx, cy, clumped)
    local r = TCA_BloodNoticeUI.WELL_R * self.k;
    self:drawTextureScaled(self.liquid, cx - r * 1.16, cy - r * 1.16, r * 2.32, r * 2.32, 1, 1, 1, 1);
    if not clumped then
        self:drawTextureScaled(self.liquid, cx - r, cy - r, r * 2, r * 2, 1, 0.68, 0.1, 0.11);
        return;
    end
    self:drawTextureScaled(self.liquid, cx - r, cy - r, r * 2, r * 2, 0.35, 0.68, 0.1, 0.11);
    for i = 1, #self.spots do
        local spot = self.spots[i];
        local s = spot.size * r;
        self:drawTextureScaled(self.clump, cx + spot.x * r - s, cy + spot.y * r - s, s * 2, s * 2, 1, 0.42, 0.02, 0.04);
    end
end

function TCA_BloodNoticeUI:drawSteps()
    local y = self.viewY;
    for i = 1, #TCA_BloodNoticeUI.STEPS do
        local step = TCA_BloodNoticeUI.STEPS[i];
        self:drawInk(i .. ". " .. getText(step.title), self.margin, y, self.fontMedium);
        y = y + self.mediumH + 2 * self.k;
        for n = 1, #step.lines do
            y = self:drawParagraph(self:getStepText(step.lines[n]), self.margin + 10 * self.k, y, self.textW - 10 * self.k);
        end
        y = y + 6 * self.k;
    end
    return y;
end

function TCA_BloodNoticeUI:drawResults()
    local k = self.k;
    local x = self.resultX;
    local y = self.viewY;
    local row = TCA_BloodNoticeUI.WELL_R * 2.32 * k + 7 * k;
    self:drawRect(x - 12 * k, y, 1, self.buttonY - y - 12 * k, 1, 0.7, 0.69, 0.63);
    self:drawInk(getText("IGUI_TCA_KitNoticeResult"), x, y, self.fontMedium);
    y = y + self.mediumH + 8 * k;
    for i, clumped in ipairs({ true, false }) do
        self:drawWell(x + 20 * k, y + row / 2, clumped);
        self:drawInk(getText(clumped and "IGUI_TCA_KitNoticeClumped" or "IGUI_TCA_KitNoticeSmooth"), x + 48 * k, y + (row - self.smallH) / 2, self.fontSmall);
        y = y + row;
    end
    y = y + 8 * k;
    local columnA = x + self.resultW * 0.18;
    local columnB = x + self.resultW * 0.5;
    local columnGroup = x + self.resultW * 0.85;
    self:drawTextCentre(getText("IGUI_TCA_CardWell_a"), columnA, y, 0.1, 0.11, 0.16, 1, self.fontSmall);
    self:drawTextCentre(getText("IGUI_TCA_CardWell_b"), columnB, y, 0.1, 0.11, 0.16, 1, self.fontSmall);
    y = y + self.smallH + 3 * k;
    for i = 1, #TCA_BloodNoticeUI.RESULTS do
        local result = TCA_BloodNoticeUI.RESULTS[i];
        self:drawRect(x, y - 2 * k, self.resultW, 1, 1, 0.8, 0.79, 0.73);
        self:drawWell(columnA, y + row / 2, result.a);
        self:drawWell(columnB, y + row / 2, result.b);
        self:drawTextCentre(result.group, columnGroup, y + (row - self.mediumH) / 2, 0.1, 0.11, 0.16, 1, self.fontMedium);
        y = y + row;
    end
    self:drawRect(x, y - 2 * k, self.resultW, 1, 1, 0.8, 0.79, 0.73);
    return self:drawParagraph(getText("IGUI_TCA_CardRule4"), x, y + 6 * k, self.resultW);
end

function TCA_BloodNoticeUI:prerender()
    TCA_UIDrag.update(self);
    ISPanel.prerender(self);
    self:drawTextCentre(getText("IGUI_TCA_KitNoticeTitle"), self.width / 2, self.titleY, 0.1, 0.11, 0.16, 1, self.fontMedium);
    self:drawRect(self.margin, self.viewY - 7 * self.k, self.width - self.margin * 2, 1, 1, 0.45, 0.45, 0.45);
end

function TCA_BloodNoticeUI:render()
    ISPanel.render(self);
    self.bottom = math.max(self:drawSteps(), self:drawResults());
end

function TCA_BloodNoticeUI:onMouseDown(x, y)
    if TCA_UIDrag.begin(self, x, y) then
        self:setCapture(true);
    end
    return true;
end

function TCA_BloodNoticeUI:onMouseUp(x, y)
    self:setCapture(false);
    TCA_UIDrag.finish(self, "bloodNotice");
    return true;
end

function TCA_BloodNoticeUI:onMouseUpOutside(x, y)
    self:onMouseUp(x, y);
end

function TCA_BloodNoticeUI:onRightMouseDown(x, y)
    return true;
end

function TCA_BloodNoticeUI:onRightMouseUp(x, y)
    return true;
end

function TCA_BloodNoticeUI:onMouseWheel(del)
    return true;
end

function TCA_BloodNoticeUI.isUnderMouse()
    local ui = TCA_BloodNoticeUI.instance;
    if not ui then
        return false;
    end
    local x = ui:getMouseX();
    local y = ui:getMouseY();
    return x >= 0 and y >= 0 and x < ui.width and y < ui.height;
end

function TCA_BloodNoticeUI:onClose()
    K.learnNotice(self.character);
    self:closeSilently();
end

function TCA_BloodNoticeUI:closeSilently()
    self:setCapture(false);
    self:setVisible(false);
    self:removeFromUIManager();
    if TCA_BloodNoticeUI.instance == self then
        TCA_BloodNoticeUI.instance = nil;
    end
end

function TCA_BloodNoticeUI.open(character)
    if TCA_BloodNoticeUI.instance then
        TCA_BloodNoticeUI.instance:closeSilently();
    end
    local k = TCA_UIScale.get(TCA_BloodNoticeUI.WIDTH, TCA_BloodNoticeUI.HEIGHT);
    local w = math.floor(TCA_BloodNoticeUI.WIDTH * k);
    local h = math.floor(TCA_BloodNoticeUI.HEIGHT * k);
    local ui = TCA_BloodNoticeUI:new((getCore():getScreenWidth() - w) / 2, (getCore():getScreenHeight() - h) / 2, w, h, character);
    ui.uiScale = k;
    ui:initialise();
    ui:instantiate();
    TCA_UIDrag.restore(ui, "bloodNotice");
    ui:addToUIManager();
    ui:bringToTop();
    TCA_BloodNoticeUI.instance = ui;
    TCA.Sound.play(character, TCA.BloodSound.PAGE);
    return ui;
end

function TCA_BloodNoticeUI:new(x, y, width, height, character)
    local o = ISPanel.new(self, x, y, width, height);
    o.character = character;
    o.backgroundColor = { r = 0.93, g = 0.92, b = 0.86, a = 1 };
    o.borderColor = { r = 0.35, g = 0.35, b = 0.33, a = 1 };
    o.moveWithMouse = false;
    return o;
end
