require "TCA_AutopsyUI";
require "TCA_AutopsyOrgans";
require "TCA_AutopsySound";
require "TCA_BodyRenderer";
require "TCA_Cranial";
require "TCA_UIDrag";
require "TCA_UIScale";

TCA_CranialUI = TCA_AutopsyUI:derive("TCA_CranialUI");

TCA_CranialUI.POSE_STATE = "tca_headtoppose";
TCA_CranialUI.MODEL_DX = 0;
TCA_CranialUI.MODEL_DY = 0;

TCA_CranialUI.VIEW = { x1 = -50, y1 = 146, x2 = 50, y2 = 276 };
TCA_CranialUI.FLAP_TRAVEL = 48;
TCA_CranialUI.FLAP_GRAB_X = 23;
TCA_CranialUI.FOLD_PX = 8;
TCA_CranialUI.FOLD_FADE_FROM = 0.88;
TCA_CranialUI.FOLD_FADE_TO = 0.96;
TCA_CranialUI.FLAP_OUTLINE_STEP = 3;
TCA_CranialUI.FLAP_OUTLINE = {
    left = {
        { x1 = -23.6, x2 = 23.6 },
        { x1 = -23.4, x2 = 23.4 },
        { x1 = -23.2, x2 = 23.1 },
        { x1 = -22.6, x2 = 22.5 },
        { x1 = -21.8, x2 = 21.7 },
        { x1 = -20.7, x2 = 20.6 },
        { x1 = -19.2, x2 = 19.1 },
        { x1 = -18.8, x2 = 18.7 },
        { x1 = -20.0, x2 = 19.9 },
        { x1 = -22.4, x2 = 22.1 },
        { x1 = -22.0, x2 = 21.6 },
        { x1 = -21.1, x2 = 21.1 },
        { x1 = -20.5, x2 = 19.3 },
        { x1 = -19.2, x2 = 18.7 },
        { x1 = -18.2, x2 = 17.3 },
        { x1 = -16.5, x2 = 15.6 },
        { x1 = -16.5, x2 = 15.6 },
    },
    right = {
        { x1 = -23.6, x2 = 23.6 },
        { x1 = -23.4, x2 = 23.4 },
        { x1 = -23.2, x2 = 23.1 },
        { x1 = -22.6, x2 = 22.5 },
        { x1 = -21.8, x2 = 21.8 },
        { x1 = -20.7, x2 = 20.7 },
        { x1 = -19.2, x2 = 19.1 },
        { x1 = -18.6, x2 = 18.6 },
        { x1 = -19.7, x2 = 20.0 },
        { x1 = -22.0, x2 = 22.3 },
        { x1 = -22.2, x2 = 21.1 },
        { x1 = -21.9, x2 = 20.5 },
        { x1 = -21.1, x2 = 19.3 },
        { x1 = -19.9, x2 = 18.2 },
        { x1 = -18.5, x2 = 17.5 },
        { x1 = -16.8, x2 = 14.1 },
        { x1 = -16.8, x2 = 14.1 },
    },
};

TCA_CranialUI.SAW_STROKE_WARN = 24;
TCA_CranialUI.SAW_STROKE_SLIP = 36;
TCA_CranialUI.SAW_DEEP_CHANCE = 20;
TCA_CranialUI.SAW_MAX_SPEED = 0.45;
TCA_CranialUI.SAW_MAX_STEP = 0.5;
TCA_CranialUI.DEPTH_STILL_SPEED = 0.015;
TCA_CranialUI.DEPTH_FILL_MS = 1800;
TCA_CranialUI.DEPTH_DRAIN_MS = 700;
TCA_CranialUI.DEPTH_AFTER_HIT = 0.3;

TCA_CranialUI.CAP_LOOSE_DIST = 45;
TCA_CranialUI.CAP_STIFFNESS = 0.2;

local parent = TCA_AutopsyUI;

local CUT_PASSES = {
    { width = 6.5, color = { r = 0.86, g = 0.8, b = 0.68 } },
    { width = 3, color = { r = 0.05, g = 0.01, b = 0.01 } },
};
local WHITE = { r = 1, g = 1, b = 1 };
local GREEN = { r = 0.2, g = 0.9, b = 0.3 };
local RED = { r = 1, g = 0.2, b = 0.2 };
local BLADE = { r = 0.9, g = 0.9, b = 0.95 };
local STEEL = { r = 0.6, g = 0.62, b = 0.66 };
local HANDLE = { r = 0.25, g = 0.25, b = 0.28 };
local FOLD_SKIN = { r = 0.74, g = 0.7, b = 0.62 };
local FOLD_SHADOW = { r = 0.12, g = 0.03, b = 0.03 };

local function dist(x1, y1, x2, y2)
    local dx = x2 - x1;
    local dy = y2 - y1;
    return math.sqrt(dx * dx + dy * dy);
end

local function clamp01(v)
    return math.max(0, math.min(1, v));
end

function TCA_CranialUI:initialise()
    ISPanel.initialise(self);
    local C = TCA.Cranial;
    TCA_UIScale.apply(self, self.uiScale or 1);
    local k = self.k;
    self.titleY = 10 * k;
    self.instructionsY = self.titleY + self.mediumH + 4 * k;
    self.viewX = 20 * k;
    self.viewY = self.instructionsY + self.smallH + 12 * k;
    self.viewW = self.width - 40 * k;
    self.buttonH = math.max(25 * k, self.smallH + 6);
    self.buttonY = self.height - self.buttonH - 12 * k;
    self.infoY = self.buttonY - 4 * k - self.smallH * 3;
    self.viewH = self.infoY - 6 * k - self.viewY;
    self:setView(TCA_CranialUI.VIEW);
    self.g = k;

    self.segments = C.INCISION;
    self.texSkull = getTexture(C.TEXTURE_SKULL);
    self.texDura = getTexture(C.TEXTURE_DURA);
    self.texBrain = getTexture(C.TEXTURE_BRAIN);
    self.texEmpty = getTexture(C.TEXTURE_EMPTY);
    self.texCapPiece = getTexture(C.CAP.texture);
    self.texBrainPiece = getTexture(C.BRAIN.texture);

    self.toolCheckTime = 0;
    self.flashTime = 0;
    self.messages = {};
    self.finished = false;
    self.mouseDX = 0;
    self.mouseDY = 0;
    self.speed = 0;
    self.dt = 1;
    self.lastTime = getTimestampMs();
    self.bladeX = 0;
    self.bladeY = 0;
    self.phase = {};
    for i = 1, 6 do
        self.phase[i] = ZombRandFloat(0, 6.28);
    end

    local body = TCA.findBodyOnTable(self.tableObject);
    self.organDecay = 0;
    self.organZombie = false;
    if body then
        self.organDecay = TCA.Autopsy.getOrganDecay(body);
        self.organZombie = TCA.isInfected(body);
    end
    self:loadState(C.getState(body));
end

function TCA_CranialUI:loadState(state)
    local C = TCA.Cranial;
    self.step = state.step;
    self.complete = state.step >= C.STEP_INCISED;
    self.segIndex = math.min(state.segIndex, #self.segments);
    self.segProgress = state.segProgress;
    if self.complete then
        self.segIndex = #self.segments;
        self.segProgress = 1;
    end
    self.cutPaths = C.decodePaths(state.paths);
    self.devCount = state.accSamples;
    self.devSum = (1 - state.accuracy) * parent.WARN_DIST * state.accSamples;
    self.openL = state.front;
    self.openR = state.rear;
    if state.step >= C.STEP_OPENED then
        self.openL = 1;
        self.openR = 1;
    end
    self.tears = state.tears;
    self.pullSide = nil;
    self.pullSpeed = 0;
    self.pullStartMouseY = 0;
    self.edge = state.edge;
    self.bladeRank = state.blade;
    self.preDamage = {};
    self.cuts = state.cuts;

    self.saw = C.decodeSaw(state.saw);
    self.sawWork = {};
    for i = 1, C.SECTORS do
        self.sawWork[i] = 0;
    end
    self.ribActive = nil;
    self.sawDepth = 0;
    self.sawStroke = 0;

    self.organDamage = state.damage;
    self.organCurrentDamage = state.damage;
    self.organFly = nil;
    self.organDrag = nil;
    self.organSnap = nil;
    self.cutting = false;
    self.warn = false;

    self.stage = C.getStageFor(self.step, C.countSaw(self.saw));
    self.stageTime = getTimestampMs();
    self:resetCurrentOrgan();
    self:loadAttachWork(state.attach);
    self.savedKey = self:getResultKey(self:buildResult());
end

function TCA_CranialUI:createChildren()
    parent.createChildren(self);
    if not TCA_Client.isDebug() then
        return;
    end
    local k = self.k;
    local size = 24 * k;
    local x = self.viewX + 4 * k;
    local y = self.viewY + self.viewH - size - 4 * k;
    local moves = { { "<", -1, 0 }, { ">", 1, 0 }, { "^", 0, -1 }, { "v", 0, 1 } };
    for i, move in ipairs(moves) do
        local btn = TCA_UIScale.button(self, x + (i - 1) * (size + 2 * k), y, size, size, move[1], self, TCA_CranialUI.onDebugMoveModel);
        btn.moveX = move[2];
        btn.moveY = move[3];
        self:addChild(btn);
    end
end

function TCA_CranialUI:onDebugMoveModel(button)
    TCA_CranialUI.MODEL_DX = TCA_CranialUI.MODEL_DX + button.moveX;
    TCA_CranialUI.MODEL_DY = TCA_CranialUI.MODEL_DY + button.moveY;
    self:applyModelCamera();
    print("TCA: cranial model offset " .. tostring(TCA_CranialUI.MODEL_DX) .. ", " .. tostring(TCA_CranialUI.MODEL_DY));
end

function TCA_CranialUI:createBodyModel()
    self.model = nil;
    local body = TCA.findBodyOnTable(self.tableObject);
    if not body or not TCA_BodyRenderer.USE_MODEL then
        return;
    end
    local desc = TCA_BodyRenderer.buildDescFromBody(body);
    local visual = desc:getHumanVisual();
    visual:setHairModel("Bald");
    visual:setBeardModel("");
    local model = TCA_BodyRenderer.createModel(self, self.viewX, self.viewY, self.viewW, self.viewH);
    model.forwardTo = self;
    model.frozen = true;
    model.javaObject:setAnimate(false);
    model:setDirection(IsoDirections.N);
    model:setAnimSetName(TCA_BodyRenderer.POSE_ANIMSET);
    model:setState(TCA_CranialUI.POSE_STATE);
    model:setSurvivorDesc(desc);
    self.model = model;
    self:applyModelCamera();
end

function TCA_CranialUI:applyModelCamera()
    if not self.model then
        return;
    end
    local view = {};
    view.scale = self.scale;
    view.offX = self.offX + TCA_CranialUI.MODEL_DX * self.scale;
    view.offY = self.offY + TCA_CranialUI.MODEL_DY * self.scale;
    TCA_BodyRenderer.applyCamera(self.model, view);
end

function TCA_CranialUI:getDebugPosition()
    local positions = { incision = 0, open = 1, saw = 2, cap = 3, dura = 4, brain = 5, done = 6 };
    return positions[self.stage] or 0;
end

function TCA_CranialUI:debugGoTo(pos)
    local C = TCA.Cranial;
    pos = math.max(0, math.min(pos, C.DEBUG_LAST));
    TCA_Client.debugSetCranial(self.character, self.tableObject, pos);
    local fake = { data = {} };
    function fake:getModData()
        return self.data;
    end
    function fake:transmitModData()
    end
    C.applyDebugPosition(fake, pos);
    self:loadState(C.getState(fake));
    self:refreshTools(true);
end

function TCA_CranialUI:setStage(stage)
    local C = TCA.Cranial;
    local steps = { open = C.STEP_INCISED, saw = C.STEP_OPENED, dura = C.STEP_CAP, brain = C.STEP_DURA, done = C.STEP_DONE };
    if steps[stage] and steps[stage] > self.step then
        self.step = steps[stage];
    end
    self.sawDepth = 0;
    parent.setStage(self, stage);
end

function TCA_CranialUI:advance(stage)
    self:setStage(stage);
    self:resetCurrentOrgan();
    self:commitProgress();
end

function TCA_CranialUI:refreshTools(force)
    local now = getTimestampMs();
    if not force and now - self.toolCheckTime < parent.TOOL_CHECK_MS then
        return;
    end
    self.toolCheckTime = now;
    if not self.cutting then
        if self.stage == "incision" then
            self:refreshIncisionTool();
        elseif self.stage == "open" then
            self.forcepsTool = TCA.Autopsy.findForceps(self.character);
            self.hasForceps = self.forcepsTool ~= nil;
        elseif self.stage == "saw" then
            self.ribTool, self.ribMode, self.ribDef = TCA.Cranial.findSaw(self.character);
        elseif self:isOrganStage() then
            self.hasScalpel = TCA.Autopsy.findScalpel(self.character) ~= nil;
        end
    end
    if self.stage == "done" then
        self.finishButton:setTitle(getText("IGUI_TCA_Finish"));
    else
        self.finishButton:setTitle(getText("IGUI_TCA_Stop"));
    end
end

function TCA_CranialUI:isOrganStage()
    return self.stage == "dura" or self.stage == "brain";
end

function TCA_CranialUI:getCurrentOrgan()
    if self.stage == "dura" then
        return TCA.Cranial.DURA;
    elseif self.stage == "brain" then
        return TCA.Cranial.BRAIN;
    end
    return nil;
end

function TCA_CranialUI:needsScalpelForOrgans()
    return self:isOrganStage() and self:countAttachesLeft() > 0 and not self.organDrag;
end

function TCA_CranialUI:isOverOrgan(organ, x, y)
    local bx, by = self:toBody(x, y);
    return TCA.Cranial.contains(organ, bx, by);
end

function TCA_CranialUI:getHoverOrgan()
    if self.stage ~= "brain" or self.organDrag or self.organSnap or self.organFly or self:findAttachAt(self.bladeX, self.bladeY) then
        return nil;
    end
    if self:isOverOrgan(TCA.Cranial.BRAIN, self:getMouseX(), self:getMouseY()) then
        return TCA.Cranial.BRAIN;
    end
    return nil;
end

function TCA_CranialUI:tryNickOrgan()
end

function TCA_CranialUI:attachSlip(key)
    if self.stage == "dura" then
        key = "IGUI_TCA_DuraNick";
    end
    parent.attachSlip(self, key);
end

function TCA_CranialUI:getProgress()
    if self.complete then
        return 1;
    end
    return TCA.Cranial.getFraction(self.segIndex, self.segProgress);
end

function TCA_CranialUI:getEdgeScreenY(side)
    local travel = TCA_CranialUI.FLAP_TRAVEL;
    local y = TCA.Cranial.CENTER_Y;
    if side == "left" then
        y = y + travel * self.openL;
    else
        y = y - travel * self.openR;
    end
    local _, sy = self:toScreen(0, y);
    return sy;
end

function TCA_CranialUI:isSideOpen(side)
    if side == "left" then
        return self.openL >= TCA.Cranial.OPEN_DONE;
    end
    return self.openR >= TCA.Cranial.OPEN_DONE;
end

function TCA_CranialUI:findOpenEdgeAt(x, y)
    local bx = self:toBody(x, y);
    if math.abs(bx) > TCA_CranialUI.FLAP_GRAB_X then
        return nil;
    end
    local grab = parent.GRAB_RADIUS * self.g;
    local front = math.abs(y - self:getEdgeScreenY("left"));
    local rear = math.abs(y - self:getEdgeScreenY("right"));
    local frontOk = not self:isSideOpen("left") and front <= grab;
    local rearOk = not self:isSideOpen("right") and rear <= grab;
    if frontOk and rearOk then
        if math.abs(front - rear) < 1 then
            return "pending";
        elseif front < rear then
            return "left";
        end
        return "right";
    elseif frontOk then
        return "left";
    elseif rearOk then
        return "right";
    end
    return nil;
end

function TCA_CranialUI:updateOpen()
    if not self.cutting or not self.pullSide then
        self.pullSpeed = 0;
        return;
    end
    local bx, by = self:toBody(self.bladeX, self.bladeY);
    if math.abs(bx) > TCA_CranialUI.FLAP_GRAB_X + 4 then
        self:loseGrip();
        return;
    end
    if self.pullSide == "pending" then
        local my = self:getMouseY();
        local decide = parent.SIDE_DECIDE * self.g;
        if my > self.pullStartMouseY + decide then
            self.pullSide = "left";
        elseif my < self.pullStartMouseY - decide then
            self.pullSide = "right";
        else
            return;
        end
    end

    local side = self.pullSide;
    local dir = 1;
    if side == "right" then
        dir = -1;
    end
    self.pullSpeed = self.pullSpeed * 0.7 + (math.max(self.mouseDY * dir, 0) / self.dt) * 0.3;
    local tearSpeed = parent.TEAR_SPEED * self.edge;
    if self.pullSpeed > tearSpeed then
        self:tearSkin();
        return;
    end
    if self.pullSpeed > tearSpeed * 0.75 then
        self.warn = true;
    end
    if (self.bladeY - self:getEdgeScreenY(side)) * dir < -parent.GRIP_DIST * self.g then
        self:loseGrip();
        return;
    end

    local p = clamp01((by - TCA.Cranial.CENTER_Y) * dir / TCA_CranialUI.FLAP_TRAVEL);
    if side == "left" then
        self.openL = math.max(self.openL, p);
    else
        self.openR = math.max(self.openR, p);
    end
    if self:isSideOpen(side) then
        if side == "left" then
            self.openL = 1;
        else
            self.openR = 1;
        end
        self:releaseFlap();
        if self:isSideOpen("left") and self:isSideOpen("right") then
            self:advance("saw");
        end
    end
end

function TCA_CranialUI:getSectorFrame(index, progress)
    local C = TCA.Cranial;
    local angle = C.getSectorAngle(index, progress);
    local x, y = C.getSawPoint(angle);
    local tx = -math.sin(angle) * C.SAW_LINE.rx;
    local ty = math.cos(angle) * C.SAW_LINE.ry;
    local len = math.sqrt(tx * tx + ty * ty);
    local sx, sy = self:toScreen(x, y);
    return sx, sy, tx / len, ty / len, len * self.scale * 2 * math.pi / C.SECTORS;
end

function TCA_CranialUI:getSectorMarker(index)
    if self:isOscillating() then
        return self:getSectorFrame(index, self.sawWork[index]);
    end
    return self:getSectorFrame(index, 0.5);
end

function TCA_CranialUI:isSectorReady(index)
    if self.saw[index] then
        return false;
    end
    if not self:isOscillating() or self.sawWork[index] > 0 then
        return true;
    end
    local prev = index - 1;
    if prev < 1 then
        prev = TCA.Cranial.SECTORS;
    end
    return self.saw[prev] or TCA.Cranial.countSaw(self.saw) == 0;
end

function TCA_CranialUI:findSectorAt(x, y)
    local best = nil;
    local bestDist = parent.START_RADIUS * self.g;
    for i = 1, TCA.Cranial.SECTORS do
        if self:isSectorReady(i) then
            local sx, sy = self:getSectorMarker(i);
            local d = dist(x, y, sx, sy);
            if d <= bestDist then
                best = i;
                bestDist = d;
            end
        end
    end
    return best;
end

function TCA_CranialUI:hurtBrain(key)
    self.cutting = false;
    self.ribActive = nil;
    self:damageOrgan(key);
end

function TCA_CranialUI:sawSlip()
    self.cutting = false;
    self.ribActive = nil;
    if self:isOscillating() then
        self:addBadMessage("IGUI_TCA_SkullSawSlip");
        return;
    end
    if ZombRand(100) < TCA_CranialUI.SAW_DEEP_CHANCE then
        self:hurtBrain("IGUI_TCA_SawTooDeep");
    end
    if ZombRand(100) < self:getRibParam("cutChance", parent.SAW_CUT_CHANCE) then
        self:slip("IGUI_TCA_SawSlipHurt");
    else
        self:addBadMessage("IGUI_TCA_SkullSawSlip");
    end
end

function TCA_CranialUI:finishSector(index)
    local C = TCA.Cranial;
    local oscillating = self:isOscillating();
    self.saw[index] = true;
    self.sawWork[index] = 1;
    self.cutting = false;
    self.ribActive = nil;
    self:commitProgress();
    if C.countSaw(self.saw) >= C.SECTORS then
        self:playRibCrack();
        self:setStage("cap");
        return;
    end
    self:refreshTools(true);
    local nextIndex = index % C.SECTORS + 1;
    if oscillating and self:isOscillating() and not self.saw[nextIndex] then
        self.cutting = true;
        self.ribActive = nextIndex;
    end
end

function TCA_CranialUI:updateDepth()
    if self.speed < TCA_CranialUI.DEPTH_STILL_SPEED then
        self.sawDepth = self.sawDepth + self.dt / TCA_CranialUI.DEPTH_FILL_MS;
    else
        self.sawDepth = math.max(0, self.sawDepth - self.dt / TCA_CranialUI.DEPTH_DRAIN_MS);
    end
    if self.sawDepth > 0.6 then
        self.warn = true;
    end
    if self.sawDepth >= 1 then
        self.sawDepth = TCA_CranialUI.DEPTH_AFTER_HIT;
        self:hurtBrain("IGUI_TCA_SawTooDeep");
        return false;
    end
    return true;
end

function TCA_CranialUI:updateOscillatingCut()
    local index = self.ribActive;
    if self.speed > TCA_CranialUI.SAW_MAX_SPEED then
        self:sawSlip();
        return;
    end
    local work = self.sawWork[index];
    local sx, sy, tx, ty, len = self:getSectorFrame(index, work);
    local dx = self.bladeX - sx;
    local dy = self.bladeY - sy;
    local along = (dx * tx + dy * ty) / len;
    local px, py = self:getSectorFrame(index, math.max(work, math.min(1, work + along)));
    local off = dist(self.bladeX, self.bladeY, px, py);
    if off > self:getRibSlipDist() then
        self:sawSlip();
        return;
    end
    if not self:updateDepth() then
        return;
    end
    if off > self:getRibWarnDist() then
        self.warn = true;
        return;
    end
    if along > 0 and along <= TCA_CranialUI.SAW_MAX_STEP then
        self.sawWork[index] = math.min(1, work + along);
    end
    if self.sawWork[index] >= parent.SEGMENT_DONE then
        self:finishSector(index);
    end
end

function TCA_CranialUI:updateHandSaw()
    local index = self.ribActive;
    local sx, sy, tx, ty = self:getSectorFrame(index, 0.5);
    local dx = self.bladeX - sx;
    local dy = self.bladeY - sy;
    local along = math.abs(dx * tx + dy * ty);
    local side = math.abs(dx * -ty + dy * tx);
    local slipMul = self:getRibParam("slipMul", 1) * self.g;
    if side > self:getRibSlipDist() or along > TCA_CranialUI.SAW_STROKE_SLIP * slipMul then
        self:sawSlip();
        return;
    end
    if side > self:getRibWarnDist() or along > TCA_CranialUI.SAW_STROKE_WARN * slipMul then
        self.warn = true;
        return;
    end
    self.sawStroke = self.mouseDX * tx + self.mouseDY * ty;
    self.sawWork[index] = self.sawWork[index] + math.abs(self.sawStroke) / self:getSawTravel();
    if self.sawWork[index] >= 1 then
        self:finishSector(index);
    end
end

function TCA_CranialUI:updateSkullSaw()
    self.sawStroke = 0;
    if not self.cutting or not self.ribActive or not self.ribMode then
        self.sawDepth = math.max(0, self.sawDepth - self.dt / TCA_CranialUI.DEPTH_DRAIN_MS);
        return;
    end
    if self:isOscillating() then
        self:updateOscillatingCut();
    else
        self:updateHandSaw();
    end
end

function TCA_CranialUI:pieceMouseDown(piece, x, y)
    if self.organFly or not self:isOverOrgan(piece, x, y) then
        return;
    end
    self.cutting = true;
    self.organSnap = nil;
    self.organDrag = { grabX = x, grabY = y, dx = 0, dy = 0, speed = 0, rough = false, loose = false };
    self.lastMouseX = x;
    self.lastMouseY = y;
    self.lastTime = getTimestampMs();
end

function TCA_CranialUI:flyPiece(piece, tex)
    local drag = self.organDrag;
    self.organFly = { piece = piece, tex = tex, dx = drag.dx, dy = drag.dy, time = getTimestampMs() };
    self.organDrag = nil;
    self.organSnap = nil;
    self.cutting = false;
end

function TCA_CranialUI:updatePieces()
    local now = getTimestampMs();
    if self.organFly and now - self.organFly.time >= parent.ORGAN_FLY_MS then
        self.organFly = nil;
    end
    if self.organSnap and now - self.organSnap.time >= parent.ORGAN_SNAP_MS then
        self.organSnap = nil;
    end
end

function TCA_CranialUI:updateCap()
    if not self.cutting or not self.organDrag then
        return;
    end
    local drag = self.organDrag;
    local dx = self:getMouseX() - drag.grabX;
    local dy = self:getMouseY() - drag.grabY;
    local d = dist(0, 0, dx, dy) / self.g;
    if not drag.loose and d >= TCA_CranialUI.CAP_LOOSE_DIST then
        drag.loose = true;
        self:playRibCrack();
    end
    local follow = 1;
    if not drag.loose then
        follow = TCA_CranialUI.CAP_STIFFNESS;
    end
    drag.dx = dx * follow;
    drag.dy = dy * follow;
    if drag.loose and d >= parent.EXTRACT_DIST then
        self:flyPiece(TCA.Cranial.CAP, self.texCapPiece);
        self:advance("dura");
    end
end

function TCA_CranialUI:updateDura()
    if self.cutting and self.attachActive then
        self:updateAttachCut();
    end
    if self:countAttachesLeft() == 0 then
        self:playSkinRip();
        self:advance("brain");
    end
end

function TCA_CranialUI:updateBrain()
    if not self.cutting then
        return;
    end
    if self.attachActive then
        self:updateAttachCut();
    elseif self.organDrag then
        self:updateOrganDrag();
    end
end

function TCA_CranialUI:extractOrgan()
    self:flyPiece(TCA.Cranial.BRAIN, self.texBrainPiece);
    self:playSkinRip();
    self:advance("done");
end

function TCA_CranialUI:updateStage()
    self:updateBlade();
    self.warn = false;
    self:refreshTools(false);
    self:updatePieces();
    if self.stage == "incision" then
        self:updateCut();
        if self.stage == "open" then
            self:commitProgress();
        end
    elseif self.stage == "open" then
        self:updateOpen();
    elseif self.stage == "saw" then
        self:updateSkullSaw();
    elseif self.stage == "cap" then
        self:updateCap();
    elseif self.stage == "dura" then
        self:updateDura();
    elseif self.stage == "brain" then
        self:updateBrain();
    end
    self:updateSound();
end

function TCA_CranialUI:onMouseDown(x, y)
    if self.stage == "incision" or self.stage == "open" then
        self.pullStartMouseY = y;
        return parent.onMouseDown(self, x, y);
    end
    if not self.cutting and TCA_UIDrag.begin(self, x, y) then
        return true;
    end
    if self.stage == "saw" and self.ribMode then
        local index = self:findSectorAt(self.bladeX, self.bladeY);
        if index then
            self.cutting = true;
            self.ribActive = index;
            self.lastMouseX = x;
            self.lastMouseY = y;
            self.lastTime = getTimestampMs();
        end
    elseif self.stage == "cap" then
        self:pieceMouseDown(TCA.Cranial.CAP, x, y);
    elseif self:isOrganStage() and (self.stage == "brain" or self:countAttachesLeft() > 0) then
        self:organMouseDown(x, y);
    end
    return true;
end

function TCA_CranialUI:releaseTool()
    if self.stage == "cap" or self:isOrganStage() then
        self:organRelease();
    end
    self.cutting = false;
    self.ribActive = nil;
    self.pullSide = nil;
end

function TCA_CranialUI:onMouseUp(x, y)
    TCA_UIDrag.finish(self, "cranial");
    self:releaseTool();
    return true;
end

function TCA_CranialUI:onMouseUpOutside(x, y)
    return self:onMouseUp(x, y);
end

function TCA_CranialUI:drawBody()
    if self.model then
        self:drawRect(self.viewX, self.viewY, self.viewW, self.viewH, 1, TCA_BodyRenderer.STEEL.r, TCA_BodyRenderer.STEEL.g, TCA_BodyRenderer.STEEL.b);
        return;
    end
    local C = TCA.Cranial;
    self:drawRect(self.viewX, self.viewY, self.viewW, self.viewH, 1, TCA_BodyRenderer.STEEL.r, TCA_BodyRenderer.STEEL.g, TCA_BodyRenderer.STEEL.b);
    local cx, cy = self:toScreen(C.CENTER_X, C.CENTER_Y);
    self:fillCircleScreen(cx, cy, C.HEAD.ry * self.scale, TCA_BodyRenderer.SKIN, 1);
end

function TCA_CranialUI:drawLayer(tex, alpha)
    if not tex or alpha <= 0 then
        return;
    end
    local canvas = TCA.Cranial.CANVAS;
    local x, y = self:toScreen(canvas.x1, canvas.y1);
    self:drawTextureScaled(tex, x, y, (canvas.x2 - canvas.x1) * self.scale, (canvas.y2 - canvas.y1) * self.scale, alpha, 1, 1, 1);
end

function TCA_CranialUI:getPieceOffset()
    if self.organDrag then
        return true, self.organDrag.dx, self.organDrag.dy;
    end
    if self.organSnap then
        local t = 1 - clamp01((getTimestampMs() - self.organSnap.time) / parent.ORGAN_SNAP_MS);
        return true, self.organSnap.dx * t, self.organSnap.dy * t;
    end
    return false, 0, 0;
end

function TCA_CranialUI:drawLayers()
    local C = TCA.Cranial;
    local stage = self.stage;
    local moving, offX, offY = self:getPieceOffset();
    if stage == "saw" then
        self:drawLayer(self.texSkull, 1);
    elseif stage == "cap" then
        if moving then
            self:drawLayer(self.texDura, 1);
            self:drawPieceTexture(C.CAP, self.texCapPiece, offX, offY, 1);
        else
            self:drawLayer(self.texSkull, 1);
        end
    elseif stage == "dura" then
        self:drawLayer(self.texDura, 1);
    elseif stage == "brain" then
        if moving then
            self:drawLayer(self.texEmpty, 1);
            self:drawPieceTexture(C.BRAIN, self.texBrainPiece, offX, offY, 1);
        else
            self:drawLayer(self.texBrain, 1);
            self:drawLayer(self.texDura, 1 - self:getStageFade(400));
        end
    elseif stage == "done" then
        self:drawLayer(self.texEmpty, 1);
    end
    if self.organFly then
        self:drawOrganFly();
    end
end

function TCA_CranialUI:getFlapOutline(side, offset)
    local outline = TCA_CranialUI.FLAP_OUTLINE[side];
    local pos = math.max(0, offset) / TCA_CranialUI.FLAP_OUTLINE_STEP;
    local index = math.min(math.floor(pos) + 1, #outline - 1);
    local t = math.min(pos - index + 1, 1);
    local a = outline[index];
    local b = outline[index + 1];
    return a.x1 + (b.x1 - a.x1) * t, a.x2 + (b.x2 - a.x2) * t;
end

function TCA_CranialUI:drawFlapFold(side, progress)
    if progress <= 0 or progress >= TCA.Cranial.OPEN_DONE then
        return;
    end
    local dir = 1;
    if side == "right" then
        dir = -1;
    end
    local offset = TCA_CranialUI.FLAP_TRAVEL * progress;
    local x, xEnd = self:getFlapOutline(side, offset);
    local fade = clamp01((TCA_CranialUI.FOLD_FADE_TO - progress) / (TCA_CranialUI.FOLD_FADE_TO - TCA_CranialUI.FOLD_FADE_FROM));
    if fade <= 0 then
        return;
    end
    local sy = self:getEdgeScreenY(side);
    local g = self.g;
    local w = TCA_CranialUI.FOLD_PX * g;
    while x < xEnd do
        local x2 = math.min(x + 3, xEnd);
        local sxa = self:toScreen(x, 0);
        local sxb = self:toScreen(x2, 0);
        local ya = sy + self:getFoldWobble(x * 2) * 2 * g;
        local yb = sy + self:getFoldWobble(x2 * 2) * 2 * g;
        for i = 1, 3 do
            local off = -dir * i * 2 * g;
            self:thickLineScreen(sxa, ya + off, sxb, yb + off, 2 * g, FOLD_SHADOW, 0.32 * fade / i);
        end
        self:thickLineScreen(sxa, ya + dir * w * 0.5, sxb, yb + dir * w * 0.5, w, FOLD_SKIN, 0.95 * fade);
        self:thickLineScreen(sxa, ya + dir * w, sxb, yb + dir * w, 1.5 * g, FOLD_SHADOW, 0.4 * fade);
        x = x2;
    end
end

function TCA_CranialUI:drawOpening()
    local y1 = self:getEdgeScreenY("right");
    local y2 = self:getEdgeScreenY("left");
    if y2 - y1 >= 1 then
        self:clearStencilRect();
        self:setStencilRect(self.viewX, y1, self.viewW, y2 - y1);
        self:drawLayer(self.texSkull, 1);
        self:clearStencilRect();
        self:setStencilRect(self.viewX, self.viewY, self.viewW, self.viewH);
    end
    self:drawFlapFold("left", self.openL);
    self:drawFlapFold("right", self.openR);
    if not self.cutting and self.hasForceps and self:findOpenEdgeAt(self.bladeX, self.bladeY) then
        self:fillCircleScreen(self.bladeX, self.bladeY, 7 * self.g, GREEN, 0.35);
    end
end

function TCA_CranialUI:drawSectorCut(index, from, to)
    local steps = 4;
    for _, pass in ipairs(CUT_PASSES) do
        local prevX, prevY = self:getSectorFrame(index, from);
        for i = 1, steps do
            local x, y = self:getSectorFrame(index, from + (to - from) * i / steps);
            self:thickLineScreen(prevX, prevY, x, y, pass.width * self.g, pass.color, 1);
            prevX = x;
            prevY = y;
        end
    end
end

function TCA_CranialUI:drawSectorDots(index, from)
    local size = 2.5 * self.g;
    for i = 0, 3 do
        local t = i / 4;
        if t >= from then
            local x, y = self:getSectorFrame(index, t);
            self:drawRect(x - size / 2, y - size / 2, size, size, 0.85, WHITE.r, WHITE.g, WHITE.b);
        end
    end
end

function TCA_CranialUI:drawSawLine()
    local oscillating = self:isOscillating();
    local pulse = 0.5 + 0.5 * math.sin(getTimestampMs() / 200);
    local hover = nil;
    if not self.cutting and self.ribMode then
        hover = self:findSectorAt(self.bladeX, self.bladeY);
    end
    local g = self.g;
    for i = 1, TCA.Cranial.SECTORS do
        if self.saw[i] then
            self:drawSectorCut(i, 0, 1);
        else
            local work = self.sawWork[i];
            if oscillating and work > 0 then
                self:drawSectorCut(i, 0, work);
                self:drawSectorDots(i, work);
            elseif work > 0 then
                self:drawSectorDots(i, 0);
                self:drawSectorCut(i, 0.5 - work / 2, 0.5 + work / 2);
            else
                self:drawSectorDots(i, 0);
            end
        end
    end
    if not self.ribMode then
        return;
    end
    for i = 1, TCA.Cranial.SECTORS do
        if self:isSectorReady(i) and not (oscillating and self.ribActive and self.ribActive ~= i) then
            local c = WHITE;
            local alpha = 0.3;
            if i == hover or i == self.ribActive then
                c = GREEN;
                alpha = 0.6;
            end
            local x, y = self:getSectorMarker(i);
            self:fillCircleScreen(x, y, (4 + pulse * 2) * g, c, alpha);
        end
    end
end

function TCA_CranialUI:drawDepthGauge()
    if not self:isOscillating() then
        return;
    end
    local k = self.k;
    local w = 120 * k;
    local h = 8 * k;
    local x = self.viewX + self.viewW - w - 10 * k;
    local y = self.viewY + self.viewH - h - 10 * k;
    local depth = clamp01(self.sawDepth);
    self:drawTextRight(getText("IGUI_TCA_SawDepth"), x + w, y - self.smallH - 2 * k, 1, 1, 1, 0.9, self.fontSmall);
    self:drawRect(x, y, w, h, 0.8, 0.05, 0.05, 0.06);
    self:drawRect(x, y, w * depth, h, 1, 0.3 + 0.7 * depth, 0.9 - 0.75 * depth, 0.2);
    self:drawRectBorder(x, y, w, h, 1, 0.5, 0.5, 0.52);
end

function TCA_CranialUI:drawPieceOutline(piece, alpha)
    local C = TCA.Cranial;
    local steps = 40;
    local prevX, prevY = self:toScreen(C.CENTER_X + piece.rx, C.CENTER_Y);
    for i = 1, steps do
        local angle = i / steps * 2 * math.pi;
        local x, y = self:toScreen(C.CENTER_X + math.cos(angle) * piece.rx, C.CENTER_Y + math.sin(angle) * piece.ry);
        self:thickLineScreen(prevX, prevY, x, y, 2 * self.g, GREEN, alpha);
        prevX = x;
        prevY = y;
    end
end

function TCA_CranialUI:drawPieceHint(piece)
    if self:getPieceOffset() or self.organFly then
        return;
    end
    local alpha = 0.15 + 0.25 * (0.5 + 0.5 * math.sin(getTimestampMs() / 300));
    if self:isOverOrgan(piece, self:getMouseX(), self:getMouseY()) then
        alpha = 0.8;
    end
    self:drawPieceOutline(piece, alpha);
end

function TCA_CranialUI:drawStageOverlay()
    if self.stage == "incision" then
        self:drawIncisions(1);
    elseif self.stage == "open" then
        self:drawIncisions(1);
        self:drawOpening();
    elseif self.stage == "saw" then
        self:drawSawLine();
        self:drawDepthGauge();
    elseif self.stage == "cap" then
        if not self:getPieceOffset() then
            self:drawSawLine();
        end
        self:drawPieceHint(TCA.Cranial.CAP);
    elseif self:isOrganStage() then
        if self.stage == "brain" and self:countAttachesLeft() == 0 then
            self:drawPieceHint(TCA.Cranial.BRAIN);
        end
        self:drawAttaches();
    end
end

function TCA_CranialUI:drawHandSaw(c)
    local x = self.bladeX;
    local y = self.bladeY;
    local tx = 0;
    local ty = 1;
    local index = self.ribActive or self:findSectorAt(x, y);
    if index then
        local _, _, fx, fy = self:getSectorFrame(index, 0.5);
        tx = fx;
        ty = fy;
    end
    if tx < 0 or (tx == 0 and ty < 0) then
        tx = -tx;
        ty = -ty;
    end
    local g = self.g;
    self:thickLineScreen(x - tx * 20 * g, y - ty * 20 * g, x + tx * 20 * g, y + ty * 20 * g, 4 * g, c, 1);
    for k = -18, 14, 4 do
        self:thickLineScreen(x + (tx * k - ty * 2) * g, y + (ty * k + tx * 2) * g, x + (tx * (k + 2) - ty * 4) * g, y + (ty * (k + 2) + tx * 4) * g, g, STEEL, 1);
    end
    self:thickLineScreen(x + tx * 20 * g, y + ty * 20 * g, x + tx * 36 * g, y + ty * 36 * g, 8 * g, HANDLE, 1);
end

function TCA_CranialUI:drawTool()
    local c = BLADE;
    if self.warn then
        c = RED;
    end
    if self.stage == "saw" then
        if self:isOscillating() then
            self:drawOscillatingSaw(c);
        elseif self.ribMode then
            self:drawHandSaw(c);
        end
    elseif self:isOrganStage() then
        if self.hasScalpel and self:needsScalpelForOrgans() then
            self:drawScalpel(c);
        end
    else
        parent.drawTool(self);
    end
end

function TCA_CranialUI:isToolShown()
    if self.stage == "saw" then
        return self.ribMode ~= nil;
    elseif self:isOrganStage() then
        return self.hasScalpel and self:needsScalpelForOrgans();
    end
    return parent.isToolShown(self);
end

function TCA_CranialUI.onTickHideCursor()
    local ui = TCA_CranialUI.instance;
    if ui and ui:wantsHiddenCursor() then
        Mouse.setCursorVisible(false);
    end
end

Events.OnTick.Add(TCA_CranialUI.onTickHideCursor);
Events.OnTickEvenPaused.Add(TCA_CranialUI.onTickHideCursor);

function TCA_CranialUI:getTitleText()
    if self.stage == "incision" or self.stage == "open" then
        return getText("IGUI_TCA_CranialTitleScalp");
    elseif self.stage == "saw" or self.stage == "cap" then
        return getText("IGUI_TCA_CranialTitleSkull");
    end
    return getText("IGUI_TCA_CranialTitleBrain");
end

function TCA_CranialUI:getInstructionText()
    local stage = self.stage;
    if stage == "incision" then
        return getText("IGUI_TCA_Instructions");
    elseif stage == "open" then
        return getText("IGUI_TCA_InstrScalp");
    elseif stage == "saw" then
        if self:isOscillating() then
            return getText("IGUI_TCA_InstrSkullOscillating");
        end
        return getText("IGUI_TCA_InstrSkullSaw");
    elseif stage == "cap" then
        return getText("IGUI_TCA_InstrSkullCap");
    elseif stage == "dura" then
        return getText("IGUI_TCA_InstrDura");
    elseif stage == "brain" then
        if self:countAttachesLeft() > 0 then
            return getText("IGUI_TCA_InstrBrainCut");
        end
        return getText("IGUI_TCA_InstrBrainLift");
    end
    return getText("IGUI_TCA_InstrCranialDone");
end

function TCA_CranialUI:getMissingToolText()
    local missing = false;
    if self.stage == "incision" then
        missing = not self.incisionTool;
    elseif self.stage == "open" then
        missing = not self.hasForceps;
    elseif self.stage == "saw" then
        missing = not self.ribMode;
    elseif self:isOrganStage() then
        missing = self:needsScalpelForOrgans() and not self.hasScalpel;
    end
    if missing then
        return getText(TCA.Cranial.getMissingToolKey(self.stage));
    end
    return nil;
end

function TCA_CranialUI:drawInfo()
    if self.stage == "incision" or self.stage == "open" then
        parent.drawInfo(self);
        return;
    end
    local left = 20 * self.k;
    local right = self.width - 20 * self.k;
    local y = self.infoY;
    local h = self.smallH;
    self:drawText(getText("IGUI_TCA_BrainDamage", self.organDamage), left, y, 1, 1, 1, 1, self.fontSmall);
    if self.stage == "saw" or self.stage == "cap" then
        self:drawText(getText("IGUI_TCA_SkullCut", TCA.Cranial.countSaw(self.saw), TCA.Cranial.SECTORS), left, y + h, 1, 1, 1, 1, self.fontSmall);
        if self.ribTool then
            self:drawText(getText("IGUI_TCA_Tool", self.ribTool:getDisplayName()), left, y + h * 2, 0.8, 0.8, 0.8, 1, self.fontSmall);
        end
    end
    self:drawTextRight(getText("IGUI_TCA_Cuts", self.cuts), right, y, 1, 0.6, 0.6, 1, self.fontSmall);
    self:drawTextRight(self:getTremorLabel(self:getTremorAmplitude()), right, y + h, 0.8, 0.8, 1, 1, self.fontSmall);
end

function TCA_CranialUI:render()
    ISPanel.render(self);
    self:setStencilRect(self.viewX, self.viewY, self.viewW, self.viewH);
    self:drawLayers();
    self:drawStageOverlay();
    self:clearStencilRect();
    self:drawRectBorder(self.viewX, self.viewY, self.viewW, self.viewH, 1, 0.3, 0.3, 0.32);
    if self:isMouseInside() or self.cutting then
        self:drawTool();
    end
    local elapsed = getTimestampMs() - self.flashTime;
    if elapsed < 300 then
        self:drawRect(0, 0, self.width, self.height, 0.35 * (1 - elapsed / 300), 0.8, 0, 0);
    end
    if self.stage == "done" and not self.organFly then
        self:drawReport();
    end
    self:drawMessages();
    self:drawMissingToolTooltip();
    self:drawOrganTooltip();
end

function TCA_CranialUI:getReportLines()
    local acc = self:getAccuracy();
    local lines = {};
    table.insert(lines, { label = getText("IGUI_TCA_ReportAccuracy"), value = math.floor(acc * 100) .. " %" });
    local edgeKey = self:getEdgeKey();
    if edgeKey then
        table.insert(lines, { label = getText("IGUI_TCA_ReportEdges"), value = getText(edgeKey) });
    end
    table.insert(lines, { label = getText("IGUI_TCA_ReportTears"), value = tostring(self.tears) });
    table.insert(lines, { label = getText("IGUI_TCA_ReportBrain"), value = tostring(self.organDamage) });
    table.insert(lines, { label = getText("IGUI_TCA_ReportCuts"), value = tostring(self.cuts) });
    return lines, TCA.Autopsy.computeScore(acc, self.tears, self.organDamage, self.cuts);
end

function TCA_CranialUI:buildResult()
    local C = TCA.Cranial;
    local result = {};
    result.step = self.step;
    result.segIndex = self.segIndex;
    result.segProgress = self.segProgress;
    if self.complete then
        result.segIndex = #self.segments + 1;
        result.segProgress = 0;
    end
    result.paths = C.encodePaths(self.cutPaths);
    result.accuracy = self:getAccuracy();
    result.accSamples = self.devCount;
    result.front = self.openL;
    result.rear = self.openR;
    result.tears = self.tears;
    result.saw = C.encodeSaw(self.saw);
    result.attach = self:getAttachString();
    result.damage = self.organDamage;
    result.cuts = self.cuts;
    return result;
end

function TCA_CranialUI:getResultKey(result)
    local parts = {};
    for i, field in ipairs(TCA.Cranial.FIELDS) do
        parts[i] = tostring(result[field]);
    end
    return table.concat(parts, "/");
end

function TCA_CranialUI:commitProgress()
    local result = self:buildResult();
    local key = self:getResultKey(result);
    if key == self.savedKey then
        return;
    end
    self.savedKey = key;
    TCA_Client.commitCranial(self.character, self.tableObject, result);
end

function TCA_CranialUI:wantsOscillating()
    return self.stage == "saw" and self:isOscillating();
end

function TCA_CranialUI:isManualSawing()
    return self.stage == "saw" and self.ribMode == "saw" and self.cutting and self.ribActive ~= nil;
end

function TCA_CranialUI:updateSaw()
    local dy = self.mouseDY;
    self.mouseDY = self.sawStroke or 0;
    parent.updateSaw(self);
    self.mouseDY = dy;
end

function TCA_CranialUI:getScalpelMetric()
    if self.stage == "incision" then
        return self:getProgress();
    end
    if self:isOrganStage() then
        local total = 0;
        for _, work in pairs(self.attachWork) do
            total = total + work;
        end
        return total;
    end
    return nil;
end

function TCA_CranialUI:getPeelState()
    if self.stage == "open" then
        return parent.getPeelState(self);
    end
    if self.stage == "brain" and self.organDrag then
        local drag = self.organDrag;
        return dist(0, 0, drag.dx, drag.dy), self.cutting, drag.speed / parent.ORGAN_ROUGH_SPEED;
    end
    return nil, false, 0;
end

function TCA_CranialUI:closeSilently()
    self:stopSounds();
    self:setVisible(false);
    self:removeFromUIManager();
    if TCA_CranialUI.instance == self then
        TCA_CranialUI.instance = nil;
    end
end

function TCA_CranialUI.open(character, tableObject)
    if TCA_CranialUI.instance then
        TCA_CranialUI.instance:closeSilently();
    end
    local k = TCA_UIScale.get(parent.WIDTH, parent.HEIGHT);
    local w = math.floor(parent.WIDTH * k);
    local h = math.floor(parent.HEIGHT * k);
    local x = (getCore():getScreenWidth() - w) / 2;
    local y = (getCore():getScreenHeight() - h) / 2;
    local ui = TCA_CranialUI:new(x, y, w, h, character, tableObject);
    ui.uiScale = k;
    ui:initialise();
    ui:instantiate();
    TCA_UIDrag.restore(ui, "cranial");
    ui:addToUIManager();
    TCA_CranialUI.instance = ui;
    return ui;
end
