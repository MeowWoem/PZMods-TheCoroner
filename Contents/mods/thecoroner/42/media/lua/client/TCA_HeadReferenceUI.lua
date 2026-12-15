require "ISUI/ISPanel";
require "ISUI/ISButton";
require "ISUI/ISUI3DModel";
require "TCA_Shared";
require "TCA_BodyRenderer";

TCA_HeadReferenceUI = ISPanel:derive("TCA_HeadReferenceUI");
local H = TCA_HeadReferenceUI;

H.MARGIN = 20;
H.SIDE_W = 170;
H.SIDE_H = 410;
H.SIZES = { 256, 512 };
H.MAGENTA = { r = 1, g = 0, b = 1 };
H.ZOOM_FACTOR = 1.1;
H.PAN_STEP = 1;
H.MIN_BOX = 20;
H.MAX_BOX = 400;
H.WAIT_FRAMES = 8;
H.AFTER_FRAMES = 4;
H.RECT_FILE = "TCA_head_templates.txt";

-- 42.23: getFileReader/getFileWriter are deprecated in favour of the per-mod
-- storage (Zomboid/mod_storage/thecoroner). Its reader still finds files the
-- old API wrote in Zomboid/Lua.
local function getStorage()
    local ok, storage = pcall(getModStorage);
    if ok then
        return storage;
    end
    return nil;
end

H.FILE_PREFIX = "TCA_head_";
H.POSE_AUTOPSY = "tca_autopsypose";
H.POSE_TOP = "tca_headtoppose";
H.TOP_DIRS = { "S", "E", "N", "W" };

H.VIEWS = {
    { id = "face", dir = "S", pose = "tca_autopsypose", cx = 0, cy = 28, size = 100 },
    { id = "profile_e", dir = "E", pose = "tca_autopsypose", cx = 0, cy = 28, size = 100 },
    { id = "back", dir = "N", pose = "tca_autopsypose", cx = 0, cy = 28, size = 100 },
    { id = "profile_w", dir = "W", pose = "tca_autopsypose", cx = 0, cy = 28, size = 100 },
    { id = "top", dir = "S", pose = "tca_headtoppose", cx = 0, cy = 256, size = 100 },
};

local GRID = { r = 0, g = 0, b = 0 };
local CENTER = { r = 1, g = 0.1, b = 0.1 };

local function round(v, step)
    return math.floor(v / step + 0.5) * step;
end

local function fmt(v)
    return string.format("%.1f", v);
end

local function getDirection(name)
    return IsoDirections[name];
end

local function makeDefaultState()
    local state = { viewIndex = 1, sizeIndex = 2, showGuides = true, hair = false, topDir = 1, boxes = {} };
    for _, v in ipairs(H.VIEWS) do
        state.boxes[v.id] = { cx = v.cx, cy = v.cy, size = v.size };
    end
    return state;
end

function H:initialise()
    ISPanel.initialise(self);
    self.size = H.SIZES[self.state.sizeIndex];
    self.maxPan = math.floor(self.size / 4);
    local smallH = getTextManager():getFontHeight(UIFont.Small);
    local titleH = getTextManager():getFontHeight(UIFont.Medium);
    self.infoY = 10 + titleH + 4;
    self.canvasX = H.MARGIN + self.maxPan;
    self.canvasY = self.infoY + smallH * 3 + 10;
    self.sideX = self.canvasX + self.size + self.maxPan + H.MARGIN;
    self.bodyInfo = "";
    self.message = "";
    self.exportQueue = nil;
end

function H:addButton(x, y, w, title, onClick)
    local btn = ISButton:new(x, y, w, 22, title, self, onClick);
    btn:initialise();
    btn:instantiate();
    self:addChild(btn);
    return btn;
end

function H:addRow(y, onMinus, onPlus)
    local small = 30;
    local x = self.sideX + H.SIDE_W - small * 2 - 4;
    self:addButton(x, y, small, "-", onMinus);
    self:addButton(x + small + 4, y, small, "+", onPlus);
end

function H:createChildren()
    ISPanel.createChildren(self);

    self.model = TCA_BodyRenderer.createModel(self, self.canvasX - self.maxPan, self.canvasY, self.size + self.maxPan * 2, self.size);
    self.model.frozen = false;

    local x = self.sideX;
    local w = H.SIDE_W;
    local y = self.canvasY;

    self.viewButton = self:addButton(x, y, w, "", H.onCycleView);
    y = y + 28;
    self.topDirButton = self:addButton(x, y, w, "", H.onCycleTopDir);
    y = y + 28;
    self.hairButton = self:addButton(x, y, w, "", H.onToggleHair);
    y = y + 28;
    self.guidesButton = self:addButton(x, y, w, "", H.onToggleGuides);
    y = y + 28;
    self.sizeButton = self:addButton(x, y, w, "", H.onCycleSize);
    y = y + 36;

    self.rowZoomY = y;
    self:addRow(y, H.onZoomMinus, H.onZoomPlus);
    y = y + 26;
    self.rowXY = y;
    self:addRow(y, H.onXMinus, H.onXPlus);
    y = y + 26;
    self.rowYY = y;
    self:addRow(y, H.onYMinus, H.onYPlus);
    y = y + 30;
    self.resetButton = self:addButton(x, y, w, getText("IGUI_TCA_HeadRefReset"), H.onResetBox);
    y = y + 28;
    self.reloadButton = self:addButton(x, y, w, getText("IGUI_TCA_RefReload"), H.onReloadBody);
    y = y + 36;
    self.exportButton = self:addButton(x, y, w, getText("IGUI_TCA_HeadRefExport"), H.onExportView);
    y = y + 28;
    self.exportAllButton = self:addButton(x, y, w, getText("IGUI_TCA_HeadRefExportAll", #H.VIEWS), H.onExportAll);

    self.closeButton = self:addButton(x, self.canvasY + math.max(self.size, H.SIDE_H) - 22, w, getText("IGUI_TCA_RefClose"), H.onClose);

    self:loadBody();
    self:applyView();
end

function H:getView()
    return H.VIEWS[self.state.viewIndex];
end

function H:getBox()
    return self.state.boxes[self:getView().id];
end

function H:getDirectionName()
    local v = self:getView();
    if v.id == "top" then
        return H.TOP_DIRS[self.state.topDir];
    end
    return v.dir;
end

function H:updateButtons()
    local v = self:getView();
    self.viewButton:setTitle(getText("IGUI_TCA_HeadRefView_" .. v.id));
    self.topDirButton:setTitle(getText("IGUI_TCA_HeadRefTopDir", self:getDirectionName()));
    self.topDirButton:setVisible(v.id == "top");
    if self.state.hair then
        self.hairButton:setTitle(getText("IGUI_TCA_HeadRefHairOn"));
    else
        self.hairButton:setTitle(getText("IGUI_TCA_HeadRefHairOff"));
    end
    if self.state.showGuides then
        self.guidesButton:setTitle(getText("IGUI_TCA_RefGuidesOn"));
    else
        self.guidesButton:setTitle(getText("IGUI_TCA_RefGuidesOff"));
    end
    self.sizeButton:setTitle(getText("IGUI_TCA_HeadRefSize", self.size, self.size));
end

function H:applyHair()
    local hv = self.desc:getHumanVisual();
    if self.state.hair then
        hv:setHairModel(self.hairModel);
        hv:setBeardModel(self.beardModel);
    else
        hv:setHairModel("Bald");
        hv:setBeardModel("");
    end
    self.model:setSurvivorDesc(self.desc);
end

function H:loadBody()
    local body = nil;
    if self.tableObject then
        body = TCA.findBodyOnTable(self.tableObject);
    end
    if body then
        self.desc = TCA_BodyRenderer.buildDescFromBody(body);
        local hv = body:getHumanVisual();
        self.bodyInfo = getText("IGUI_TCA_RefBodyInfo", tostring(hv:getSkinTexture()), tostring(hv:getHairModel()));
    else
        self.desc = SurvivorFactory.CreateSurvivor();
        self.desc:getWornItems():clear();
        self.bodyInfo = getText("IGUI_TCA_RefNoBody");
    end
    local hv = self.desc:getHumanVisual();
    self.hairModel = hv:getHairModel();
    self.beardModel = hv:getBeardModel() or "";
    self:applyHair();
end

function H:applyCamera()
    local b = self:getBox();
    local scale = self.size / b.size;
    local mx = self.model:getX();
    local my = self.model:getY();
    local mw = self.model:getWidth();
    local mh = self.model:getHeight();
    local c = TCA_BodyRenderer.CANVAS;
    local ui = { scale = scale };
    ui.offX = mx + mw / 2 - (c.x1 + c.x2) / 2 * scale;
    ui.offY = my + mh / 2 - b.cy * scale;
    local zoom, offX, offY = TCA_BodyRenderer.computeCamera(ui, mx, my, mw, mh);
    self.model:setZoom(zoom);
    self.model:setXOffset(offX);
    self.model:setYOffset(offY);
end

function H:applyModelPosition()
    local b = self:getBox();
    local scale = self.size / b.size;
    local pan = b.cx * scale;
    if pan > self.maxPan then
        pan = self.maxPan;
    elseif pan < -self.maxPan then
        pan = -self.maxPan;
    end
    self.model:setX(self.canvasX - self.maxPan - pan);
    self:applyCamera();
end

function H:applyView()
    local v = self:getView();
    self.model:setAnimSetName(TCA_BodyRenderer.POSE_ANIMSET);
    self.model:setState(v.pose);
    self.model:setDirection(getDirection(self:getDirectionName()));
    self:applyModelPosition();
    self:updateButtons();
end

function H:onCycleView()
    self.state.viewIndex = self.state.viewIndex + 1;
    if self.state.viewIndex > #H.VIEWS then
        self.state.viewIndex = 1;
    end
    self:applyView();
end

function H:onCycleTopDir()
    self.state.topDir = self.state.topDir + 1;
    if self.state.topDir > #H.TOP_DIRS then
        self.state.topDir = 1;
    end
    self:applyView();
end

function H:onToggleHair()
    self.state.hair = not self.state.hair;
    self:applyHair();
    self:updateButtons();
end

function H:onToggleGuides()
    self.state.showGuides = not self.state.showGuides;
    self:updateButtons();
end

function H:onCycleSize()
    self.state.sizeIndex = self.state.sizeIndex + 1;
    if self.state.sizeIndex > #H.SIZES then
        self.state.sizeIndex = 1;
    end
    local state = self.state;
    local tableObject = self.tableObject;
    self:onClose();
    H.open(tableObject, state);
end

function H:changeBoxSize(factor)
    local b = self:getBox();
    b.size = round(b.size * factor, 0.5);
    if b.size < H.MIN_BOX then
        b.size = H.MIN_BOX;
    elseif b.size > H.MAX_BOX then
        b.size = H.MAX_BOX;
    end
    self:applyModelPosition();
end

function H:moveBox(dx, dy)
    local b = self:getBox();
    b.cx = b.cx + dx;
    b.cy = b.cy + dy;
    local limit = self.maxPan * b.size / self.size;
    if b.cx > limit then
        b.cx = round(limit, 0.5);
    elseif b.cx < -limit then
        b.cx = round(-limit, 0.5);
    end
    self:applyModelPosition();
end

function H:onZoomMinus()
    self:changeBoxSize(H.ZOOM_FACTOR);
end

function H:onZoomPlus()
    self:changeBoxSize(1 / H.ZOOM_FACTOR);
end

function H:onXMinus()
    self:moveBox(-H.PAN_STEP, 0);
end

function H:onXPlus()
    self:moveBox(H.PAN_STEP, 0);
end

function H:onYMinus()
    self:moveBox(0, -H.PAN_STEP);
end

function H:onYPlus()
    self:moveBox(0, H.PAN_STEP);
end

function H:onResetBox()
    local v = self:getView();
    self.state.boxes[v.id] = { cx = v.cx, cy = v.cy, size = v.size };
    self:applyModelPosition();
end

function H:onReloadBody()
    self:loadBody();
end

function H:getFileName(view)
    return H.FILE_PREFIX .. view.id .. "_" .. tostring(self.size) .. ".png";
end

function H:startExport(indices)
    self.exportQueue = indices;
    self.exportCount = 0;
    self.exportFailed = false;
    self.exportReturn = self.state.viewIndex;
    self.exportPhase = "wait";
    self.exportFrames = H.WAIT_FRAMES;
    self.message = getText("IGUI_TCA_HeadRefExporting");
    local storage = getStorage();
    local writer = storage and storage:writer(H.RECT_FILE);
    if writer then
        writer:close();
    end
    self.state.viewIndex = indices[1];
    self:applyView();
end

function H:onExportView()
    if self.exportQueue then
        return;
    end
    self:startExport({ self.state.viewIndex });
end

function H:onExportAll()
    if self.exportQueue then
        return;
    end
    local indices = {};
    for i = 1, #H.VIEWS do
        table.insert(indices, i);
    end
    self:startExport(indices);
end

function H:writeRect(name)
    local storage = getStorage();
    local writer = storage and storage:appender(H.RECT_FILE);
    if not writer then
        return;
    end
    local x = self:getAbsoluteX() + self.canvasX;
    local y = self:getAbsoluteY() + self.canvasY;
    local line = name .. " " .. tostring(x) .. " " .. tostring(y) .. " " .. tostring(self.size) .. " " .. tostring(self.size);
    line = line .. " " .. tostring(getCore():getScreenWidth()) .. " " .. tostring(getCore():getScreenHeight()) .. "\n";
    writer:write(line);
    writer:close();
end

function H:takeShot(name)
    local core = getCore();
    local ok = pcall(core.TakeFullScreenshot, core, name);
    if not ok then
        self.exportFailed = true;
        return;
    end
    self:writeRect(name);
    self.exportCount = self.exportCount + 1;
end

function H:finishExport()
    self.exportQueue = nil;
    if self.exportFailed then
        self.message = getText("IGUI_TCA_HeadRefExportFailed");
    else
        self.message = getText("IGUI_TCA_HeadRefExported", self.exportCount, H.RECT_FILE);
    end
    self.state.viewIndex = self.exportReturn;
    self:applyView();
end

function H:updateExport()
    if not self.exportQueue then
        return;
    end
    if self.exportFrames > 0 then
        self.exportFrames = self.exportFrames - 1;
        return;
    end
    if self.exportPhase == "wait" then
        self:takeShot(self:getFileName(self:getView()));
        table.remove(self.exportQueue, 1);
        self.exportPhase = "after";
        self.exportFrames = H.AFTER_FRAMES;
        return;
    end
    if #self.exportQueue == 0 or self.exportFailed then
        self:finishExport();
        return;
    end
    self.state.viewIndex = self.exportQueue[1];
    self:applyView();
    self.exportPhase = "wait";
    self.exportFrames = H.WAIT_FRAMES;
end

function H:onClose()
    self:setVisible(false);
    self:removeFromUIManager();
    H.instance = nil;
end

function H:toCanvas(rx, ry)
    local b = self:getBox();
    local scale = self.size / b.size;
    local x = self.canvasX + self.size / 2 + (rx - b.cx) * scale;
    local y = self.canvasY + self.size / 2 + (ry - b.cy) * scale;
    return x, y;
end

function H:drawGuides()
    local b = self:getBox();
    local half = b.size / 2;
    local scale = self.size / b.size;
    for rx = math.ceil((b.cx - half) / 10) * 10, b.cx + half, 10 do
        local a = 0.12;
        if rx % 50 == 0 then
            a = 0.3;
        end
        local sx = self:toCanvas(rx, b.cy);
        self:drawRect(sx, self.canvasY, 1, self.size, a, GRID.r, GRID.g, GRID.b);
    end
    for ry = math.ceil((b.cy - half) / 10) * 10, b.cy + half, 10 do
        local a = 0.12;
        if ry % 50 == 0 then
            a = 0.3;
        end
        local _, sy = self:toCanvas(b.cx, ry);
        self:drawRect(self.canvasX, sy, self.size, 1, a, GRID.r, GRID.g, GRID.b);
    end
    local cx = self.canvasX + math.floor(self.size / 2);
    local cy = self.canvasY + math.floor(self.size / 2);
    local arm = math.max(6, math.floor(4 * scale));
    self:drawRect(cx - arm, cy, arm * 2 + 1, 1, 1, CENTER.r, CENTER.g, CENTER.b);
    self:drawRect(cx, cy - arm, 1, arm * 2 + 1, 1, CENTER.r, CENTER.g, CENTER.b);
end

function H:prerender()
    ISPanel.prerender(self);
    local b = self:getBox();
    local smallH = getTextManager():getFontHeight(UIFont.Small);
    local scale = self.size / b.size;

    self:drawText(getText("IGUI_TCA_HeadRefTitle"), H.MARGIN, 10, 1, 1, 1, 1, UIFont.Medium);
    self:drawText(getText("IGUI_TCA_HeadRefCanvas", self.size, self.size, fmt(scale)), H.MARGIN, self.infoY, 0.85, 0.85, 0.85, 1, UIFont.Small);
    self:drawText(getText("IGUI_TCA_HeadRefBox", fmt(b.cx), fmt(b.cy), fmt(b.size)), H.MARGIN, self.infoY + smallH, 0.85, 0.85, 0.85, 1, UIFont.Small);
    local info = self.bodyInfo;
    if self.message ~= "" then
        info = self.message;
    end
    self:drawText(info, H.MARGIN, self.infoY + smallH * 2, 0.7, 0.9, 1, 1, UIFont.Small);

    local m = H.MAGENTA;
    self:drawRect(self.canvasX, self.canvasY, self.size, self.size, 1, m.r, m.g, m.b);

    local x = self.sideX;
    self:drawText(getText("IGUI_TCA_HeadRefZoom"), x, self.rowZoomY + 3, 1, 1, 1, 1, UIFont.Small);
    self:drawText(getText("IGUI_TCA_HeadRefPanX"), x, self.rowXY + 3, 1, 1, 1, 1, UIFont.Small);
    self:drawText(getText("IGUI_TCA_HeadRefPanY"), x, self.rowYY + 3, 1, 1, 1, 1, UIFont.Small);
end

function H:render()
    ISPanel.render(self);
    self:updateExport();
    if self.state.showGuides and not self.exportQueue then
        self:setStencilRect(self.canvasX, self.canvasY, self.size, self.size);
        self:drawGuides();
        self:clearStencilRect();
    end
    self:drawRectBorder(self.canvasX - 1, self.canvasY - 1, self.size + 2, self.size + 2, 1, 1, 1, 1);
end

function H.open(tableObject, state)
    if H.instance then
        H.instance:onClose();
    end
    state = state or H.lastState or makeDefaultState();
    H.lastState = state;
    local size = H.SIZES[state.sizeIndex];
    local maxPan = math.floor(size / 4);
    local smallH = getTextManager():getFontHeight(UIFont.Small);
    local titleH = getTextManager():getFontHeight(UIFont.Medium);
    local w = H.MARGIN + maxPan + size + maxPan + H.MARGIN + H.SIDE_W + H.MARGIN;
    local h = 10 + titleH + 4 + smallH * 3 + 10 + math.max(size, H.SIDE_H) + H.MARGIN;
    local x = math.floor((getCore():getScreenWidth() - w) / 2);
    local y = math.floor((getCore():getScreenHeight() - h) / 2);
    local ui = H:new(x, y, w, h, tableObject, state);
    ui:initialise();
    ui:instantiate();
    ui:addToUIManager();
    H.instance = ui;
    return ui;
end

function H:new(x, y, width, height, tableObject, state)
    local o = ISPanel.new(self, x, y, width, height);
    o.tableObject = tableObject;
    o.state = state;
    o.backgroundColor = { r = 0.08, g = 0.08, b = 0.09, a = 1 };
    o.borderColor = { r = 0.5, g = 0.5, b = 0.5, a = 1 };
    o.moveWithMouse = true;
    return o;
end
