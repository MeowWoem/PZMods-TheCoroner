require "TimedActions/ISGrabCorpseAction";

TCA = TCA or {};

TCA.EXTRA_TABLES = {
    ["Morgue_Table"] = true,
    ["Large_Medical_Bed"] = true,
    ["Patient_Chair"] = true,
    ["Dentist_Patient_Chair"] = true,
    ["Long_Metal_Table"] = true,
};

TCA.EXTRA_SPRITES = {};

TCA.EXCLUDED_WORDS = { "Counter" };

TCA.DEFAULT_SURFACE = 34;

TCA.MAX_BODY_DISTANCE = 2.5;

TCA.KEY_HUMAN = "TCA_Human";
TCA.KEY_TURNED = "TCA_Turned";

function TCA.isZombieBody(body)
    if body:getModData()[TCA.KEY_HUMAN] == true then
        return false;
    end
    return body:isZombie();
end

function TCA.isVirusHost(body)
    return TCA.isZombieBody(body) or body:getModData()[TCA.KEY_TURNED] == true;
end


function TCA.isInfected(body)
    local infected = body:getModData()["TCA_Infected"];
    if infected ~= nil then
        return infected == true;
    end
    return TCA.isZombieBody(body);
end

function TCA.getMoveableKey(obj)
    local props = obj:getProperties();
    if not props then
        return nil;
    end
    local custom = props:get("CustomName");
    if not custom or custom == "" then
        return nil;
    end
    local group = props:get("GroupName");
    local key = custom;
    if group and group ~= "" then
        key = group .. " " .. custom;
    end
    key = string.gsub(key, " ", "_");
    return key;
end

local function containsExcludedWord(key)
    if not key then
        return false;
    end
    for _, word in ipairs(TCA.EXCLUDED_WORDS) do
        if string.find(key, word, 1, true) then
            return true;
        end
    end
    return false;
end

function TCA.isTableObject(obj)
    if not obj then
        return false;
    end
    if instanceof(obj, "IsoWorldInventoryObject") or instanceof(obj, "IsoMovingObject") then
        return false;
    end
    local sprite = obj:getSprite();
    if not sprite or not obj:getProperties() then
        return false;
    end
    if obj:isTableTopObject() then
        return false;
    end

    local spriteName = sprite:getName();
    if spriteName and TCA.EXTRA_SPRITES[spriteName] then
        return true;
    end

    local key = TCA.getMoveableKey(obj);
    if key and TCA.EXTRA_TABLES[key] then
        return true;
    end

    if obj:isTableSurface() and not containsExcludedWord(key) then
        return true;
    end
    return false;
end

function TCA.findTableOnSquare(square)
    if not square then
        return nil;
    end
    local objects = square:getObjects();
    for i = 0, objects:size() - 1 do
        local obj = objects:get(i);
        if TCA.isTableObject(obj) then
            return obj;
        end
    end
    return nil;
end

local function getPieceId(obj)
    local key = TCA.getMoveableKey(obj);
    if key then
        return key;
    end
    local sprite = obj:getSprite();
    local name = sprite and sprite:getName() or nil;
    if not name then
        return nil;
    end
    local tileset = string.match(name, "^(.*)_%d+$");
    return tileset or name;
end

local function findNeighbourPiece(tableObj)
    local sq = tableObj:getSquare();
    local id = getPieceId(tableObj);
    if not id then
        return nil, 0, 0;
    end
    local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
    for _, d in ipairs(dirs) do
        local nsq = getCell():getGridSquare(sq:getX() + d[1], sq:getY() + d[2], sq:getZ());
        if nsq then
            local objects = nsq:getObjects();
            for i = 0, objects:size() - 1 do
                local o = objects:get(i);
                if TCA.isTableObject(o) and getPieceId(o) == id then
                    return o, d[1], d[2];
                end
            end
        end
    end
    return nil, 0, 0;
end

function TCA.getTableFootprint(tableObj)
    local sq = tableObj:getSquare();
    local sx = sq:getX();
    local sy = sq:getY();

    local sprite = tableObj:getSprite();
    local grid = sprite and sprite:getSpriteGrid() or nil;
    if grid then
        local px = grid:getSpriteGridPosX(sprite);
        local py = grid:getSpriteGridPosY(sprite);
        local gw = grid:getWidth();
        local gh = grid:getHeight();
        if px >= 0 and py >= 0 and gw * gh >= 2 then
            return sx - px, sy - py, gw, gh;
        end
    end

    local piece, dx, dy = findNeighbourPiece(tableObj);
    if piece then
        if dx ~= 0 then
            return math.min(sx, sx + dx), sy, 2, 1;
        end
        return sx, math.min(sy, sy + dy), 1, 2;
    end

    return sx, sy, 1, 1;
end

TCA.SURFACE_ITEM_MIN_Z = 0.05;

function TCA.isTableClutterObject(obj)
    if not obj or instanceof(obj, "IsoWorldInventoryObject") or instanceof(obj, "IsoMovingObject") then
        return false;
    end
    if TCA.isTableObject(obj) then
        return false;
    end
    if obj:isTableTopObject() then
        return true;
    end
    return obj:getRenderYOffset() > 0;
end

function TCA.getSquareClutter(sq)
    if not sq then
        return nil;
    end
    if sq:has("IsTableTop") then
        return "object";
    end
    local objects = sq:getObjects();
    for i = 0, objects:size() - 1 do
        if TCA.isTableClutterObject(objects:get(i)) then
            return "object";
        end
    end
    local items = sq:getWorldObjects();
    for i = 0, items:size() - 1 do
        local item = items:get(i);
        if item and item:getOffZ() > TCA.SURFACE_ITEM_MIN_Z then
            return "items";
        end
    end
    return nil;
end

function TCA.getTableClutter(tableObj)
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    local z = tableObj:getSquare():getZ();
    local cell = getCell();
    for dx = 0, w - 1 do
        for dy = 0, h - 1 do
            local clutter = TCA.getSquareClutter(cell:getGridSquare(ox + dx, oy + dy, z));
            if clutter then
                return clutter;
            end
        end
    end
    return nil;
end

function TCA.isLongTable(tableObj)
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    return math.max(w, h) >= 2;
end

TCA.DEBUG = false;

function TCA.debugTable(tableObj)
    if not TCA.DEBUG then
        return;
    end
    local sprite = tableObj:getSprite();
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    print("[TCA] sprite=" .. tostring(sprite and sprite:getName()) .. " cle=" .. tostring(TCA.getMoveableKey(tableObj)) .. " grille=" .. tostring(sprite and sprite:getSpriteGrid() ~= nil) .. " emprise=" .. ox .. "," .. oy .. " " .. w .. "x" .. h);
end

function TCA.getSurfaceZ(tableObj)
    local surf = tableObj:getSurfaceOffsetNoTable();
    if not surf or surf <= 0 then
        surf = TCA.DEFAULT_SURFACE;
    end
    return tableObj:getSquare():getZ() + surf / 96;
end

function TCA.computePlacement(tableObj, character)
    local sq = tableObj:getSquare();
    if not sq then
        return nil;
    end
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    if math.max(w, h) < 2 then
        return nil;
    end
    local z = sq:getZ();
    local cx = ox + w / 2;
    local cy = oy + h / 2;

    local dirX = 1;
    local dirY = 0;
    if h > w then
        dirX = 0;
        dirY = 1;
    elseif h == w and character then
        local dx = math.abs(character:getX() - cx);
        local dy = math.abs(character:getY() - cy);
        if dx > dy then
            dirX = 0;
            dirY = 1;
        end
    end

    local bx = cx - 0.01;
    local by = cy - 0.01;
    local bodySquare = getCell():getGridSquare(math.floor(bx), math.floor(by), z);
    if not bodySquare then
        bodySquare = sq;
    end

    local placement = {};
    placement.x = bx;
    placement.y = by;
    placement.z = TCA.getSurfaceZ(tableObj);
    placement.square = bodySquare;
    placement.dirX = dirX;
    placement.dirY = dirY;
    return placement;
end

local function isBodyOnFloor(body)
    local bsq = body:getSquare();
    if not bsq then
        return false;
    end
    if bsq:HasStairs() or bsq:hasSlopedSurface() then
        return true;
    end
    return body:getZ() - bsq:getZ() < 0.05;
end

TCA.isBodyOnFloor = isBodyOnFloor;

TCA.FIND_BODY_DIST = 0.75;

function TCA.findBodyAt(x, y, z)
    if not x or not y or not z then
        return nil;
    end
    local sq = getCell():getGridSquare(math.floor(x), math.floor(y), math.floor(z + 0.01));
    if not sq then
        return nil;
    end
    local best = nil;
    local bestDist = TCA.FIND_BODY_DIST;
    local list = sq:getStaticMovingObjects();
    for i = 0, list:size() - 1 do
        local o = list:get(i);
        if instanceof(o, "IsoDeadBody") and not o:isAnimal() then
            local dx = o:getX() - x;
            local dy = o:getY() - y;
            local d = math.sqrt(dx * dx + dy * dy);
            if d <= bestDist then
                best = o;
                bestDist = d;
            end
        end
    end
    return best;
end

function TCA.getSquaresAround(tableObj, radius)
    local squares = {};
    local sq = tableObj:getSquare();
    local z = sq:getZ();
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    for x = ox - radius, ox + w - 1 + radius do
        for y = oy - radius, oy + h - 1 + radius do
            local s = getCell():getGridSquare(x, y, z);
            if s then
                table.insert(squares, s);
            end
        end
    end
    return squares;
end

function TCA.tableHasBody(tableObj)
    local squares = TCA.getSquaresAround(tableObj, 0);
    for _, s in ipairs(squares) do
        local list = s:getStaticMovingObjects();
        for i = 0, list:size() - 1 do
            local o = list:get(i);
            if instanceof(o, "IsoDeadBody") and not isBodyOnFloor(o) then
                return true;
            end
        end
    end
    return false;
end

function TCA.findBodiesNearTable(tableObj)
    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    local cx = ox + w / 2;
    local cy = oy + h / 2;
    local found = {};
    local squares = TCA.getSquaresAround(tableObj, 2);
    for _, s in ipairs(squares) do
        local list = s:getStaticMovingObjects();
        for i = 0, list:size() - 1 do
            local o = list:get(i);
            if instanceof(o, "IsoDeadBody") and not o:isAnimal() and isBodyOnFloor(o) then
                local dx = o:getX() - cx;
                local dy = o:getY() - cy;
                local dist = math.sqrt(dx * dx + dy * dy);
                if dist <= TCA.MAX_BODY_DISTANCE + math.max(w, h) / 2 then
                    local entry = {};
                    entry.body = o;
                    entry.dist = dist;
                    table.insert(found, entry);
                end
            end
        end
    end
    table.sort(found, TCA.compareBodyDistance);
    local bodies = {};
    for i = 1, #found do
        bodies[i] = found[i].body;
    end
    return bodies;
end

function TCA.compareBodyDistance(a, b)
    return a.dist < b.dist;
end

function TCA.findBodyNearTable(tableObj, character)
    local playerID = nil;
    if character then
        if isMultiplayer() then
            playerID = character:getOnlineID();
        else
            playerID = character:getPlayerNum();
        end
    end

    local ox, oy, w, h = TCA.getTableFootprint(tableObj);
    local cx = ox + w / 2;
    local cy = oy + h / 2;
    local best = nil;
    local bestDist = 9999;
    local mine = nil;

    local squares = TCA.getSquaresAround(tableObj, 2);
    for _, s in ipairs(squares) do
        local list = s:getStaticMovingObjects();
        for i = 0, list:size() - 1 do
            local o = list:get(i);
            if instanceof(o, "IsoDeadBody") and not o:isAnimal() and isBodyOnFloor(o) then
                local dx = o:getX() - cx;
                local dy = o:getY() - cy;
                local dist = math.sqrt(dx * dx + dy * dy);
                if dist <= TCA.MAX_BODY_DISTANCE + math.max(w, h) / 2 then
                    if playerID ~= nil and o:getModData()["lastPlayerGrabbed"] == playerID then
                        mine = o;
                    end
                    if dist < bestDist then
                        best = o;
                        bestDist = dist;
                    end
                end
            end
        end
    end

    return mine or best;
end

function TCA.findBodyOnTable(tableObj)
    local squares = TCA.getSquaresAround(tableObj, 0);
    for _, s in ipairs(squares) do
        local list = s:getStaticMovingObjects();
        for i = 0, list:size() - 1 do
            local o = list:get(i);
            if instanceof(o, "IsoDeadBody") and not isBodyOnFloor(o) then
                return o;
            end
        end
    end
    return nil;
end

function TCA.relocateBody(body, square, x, y, z, dirX, dirY, onTable)
    if not body or not square then
        return false;
    end
    if not isClient() and TCA.DeathTime then
        TCA.DeathTime.ensure(body);
    end
    local item = body:getItem();
    if not item then
        return false;
    end
    local newBody = item:loadCorpseFromByteData(nil);
    if not newBody then
        return false;
    end

    local newData = newBody:getModData();
    for k, v in pairs(body:getModData()) do
        newData[k] = v;
    end

    local oldSquare = body:getSquare();
    if oldSquare then
        oldSquare:removeCorpse(body, false);
    end
    if body:getStaticMovingObjectIndex() >= 0 then
        return false;
    end
    TCA.addPlacedBody(newBody, square, x, y, z, dirX, dirY, onTable);
    return true;
end

function TCA.addPlacedBody(newBody, square, x, y, z, dirX, dirY, onTable)
    newBody:setX(x);
    newBody:setY(y);
    newBody:setZ(z);
    newBody:setSquare(square);
    newBody:setCurrent(square);
    if dirX and dirY then
        newBody:setForwardDirection(dirX, dirY);
    end
    newBody:setFallOnFront(false);
    if TCA.DEBUG and newBody:getDiedBoneTransforms() then
        print("TCA: corpse keeps a ragdoll death pose");
    end
    newBody:getModData()["lastPlayerGrabbed"] = nil;
    if onTable then
        newBody:getModData()["TCA_OnTable"] = true;
    else
        newBody:getModData()["TCA_OnTable"] = nil;
    end

    square:addCorpse(newBody, false);
    newBody:invalidateCorpse();
    newBody:setInvalidateNextRender(true);
    if onTable and not isClient() and TCA.Rot then
        TCA.Rot.applyPending(newBody);
        TCA.Rot.register(square);
        TCA.Rot.guardBody(newBody);
        TCA.Rot.log("body placed on table at " .. TCA.Rot.describeBody(newBody) .. ", protected = " .. tostring(TCA.Rot.isOnTable(newBody)));
    end

    if isServer() then
        sendCorpse(newBody);
        if onTable and TCA.TableThrow then
            TCA.TableThrow.queueSync(x, y, z);
        end
    end
end

function TCA.placeItemBodyOnTable(item, tableObj, character)
    local p = TCA.computePlacement(tableObj, character);
    if not p then
        return false;
    end
    local newBody = item:loadCorpseFromByteData(nil);
    if not newBody then
        return false;
    end
    TCA.DeathTime.ensure(newBody);
    TCA.addPlacedBody(newBody, p.square, p.x, p.y, p.z, p.dirX, p.dirY, true);
    return true;
end

function TCA.addGrabBody(item, sq, character)
    local dx = character:getX() - sq:getX();
    local dy = character:getY() - sq:getY();
    if not isServer() then
        return sq:tryAddCorpseToWorld(item, dx, dy, false);
    end
    local newBody = item:loadCorpseFromByteData(nil);
    if not newBody then
        return nil;
    end
    newBody:setX(character:getX());
    newBody:setY(character:getY());
    newBody:setZ(sq:getApparentZ(dx, dy));
    newBody:setSquare(sq);
    newBody:setCurrent(sq);
    newBody:setDoRender(false);
    sq:addCorpse(newBody, false);
    return newBody;
end

function TCA.placeBodyOnTable(body, tableObj, character)
    if not body or not tableObj then
        return false;
    end
    local p = TCA.computePlacement(tableObj, character);
    if not p then
        return false;
    end
    return TCA.relocateBody(body, p.square, p.x, p.y, p.z, p.dirX, p.dirY, true);
end

function TCA.grabBodyFromTable(body, character)
    if not body or not character then
        return false;
    end
    local sq = character:getCurrentSquare();
    if not sq then
        return false;
    end
    if not isClient() and TCA.DeathTime then
        TCA.DeathTime.ensure(body);
    end
    if not isClient() and TCA.Exam and TCA.Exam.snapshotHeat then
        TCA.Exam.snapshotHeat(body);
    end
    local oldData = body:getModData();
    oldData["TCA_OnTable"] = nil;
    oldData["lastPlayerGrabbed"] = nil;
    local item = body:getItem();
    if not item then
        return false;
    end
    local oldX = body:getX();
    local oldY = body:getY();
    local oldZ = body:getZ();
    local oldSquare = body:getSquare();
    if oldSquare then
        oldSquare:removeCorpse(body, isServer());
    end
    if body:getStaticMovingObjectIndex() >= 0 then
        return false;
    end
    local newBody = TCA.addGrabBody(item, sq, character);
    if not newBody then
        return false;
    end
    local newData = newBody:getModData();
    for k, v in pairs(oldData) do
        newData[k] = v;
    end
    newBody:setFallOnFront(false);
    forceDropHeavyItems(character);
    character:pickUpCorpse(newBody, "PickUpCorpseItem");
    if not character:isGrappling() then
        newBody:setDoRender(true);
        if isServer() then
            sq:removeCorpse(newBody, false);
            sq:addCorpse(newBody, false);
            sendCorpse(newBody);
        end
    end
    if isServer() and TCA.TableThrow then
        TCA.TableThrow.queueSync(oldX, oldY, oldZ);
    end
    return true;
end

function TCA.isTooDark(character)
    if not character or not instanceof(character, "IsoPlayer") then
        return false;
    end
    return character:tooDarkToRead();
end

function TCA.warnTooDark(action)
    if action.darkWarned then
        return;
    end
    action.darkWarned = true;
    HaloTextHelper.addBadText(action.character, getText("IGUI_TCA_TooDark"));
end

function TCA.isBodyOnTableSurface(body)
    return body ~= nil and instanceof(body, "IsoDeadBody") and not TCA.isBodyOnFloor(body);
end

function TCA.grabCorpseIsValid(self)
    if TCA.isBodyOnTableSurface(self.corpseBody) then
        if not isServer() and not self.TCA_warned then
            self.TCA_warned = true;
            local path = getText("ContextMenu_TCA_Menu") .. " > " .. getText("ContextMenu_TCA_RemoveFromTable");
            HaloTextHelper.addBadText(self.character, getText("IGUI_TCA_UseRemoveFromTable", path));
        end
        return false;
    end
    return TCA.originalGrabCorpseIsValid(self);
end

function TCA.hookGrabCorpse()
    if TCA.originalGrabCorpseIsValid ~= nil or not ISGrabCorpseAction then
        return;
    end
    TCA.originalGrabCorpseIsValid = ISGrabCorpseAction.isValid;
    ISGrabCorpseAction.isValid = TCA.grabCorpseIsValid;
end

TCA.hookGrabCorpse();
