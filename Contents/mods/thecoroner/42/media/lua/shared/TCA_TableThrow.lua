require "TCA_Shared";

TCA = TCA or {};
TCA.TableThrow = TCA.TableThrow or {};

local T = TCA.TableThrow;

T.CONTAINER_TYPE = "crate";
T.CONTAINER_CAPACITY = 50;
T.LOCAL_TIMEOUT_MS = 15000;
T.serverPending = T.serverPending or {};
T.localPending = T.localPending or {};
T.SYNC_DELAYS_MS = { 2500, 7000 };
T.RESEND_DELAYS_MS = { 1500 };
T.SYNC_DIST = 0.3;
T.syncQueue = T.syncQueue or {};

function T.newContainer(tableObj)
    local container = ItemContainer.new(T.CONTAINER_TYPE, tableObj:getSquare(), tableObj);
    container:setCapacity(T.CONTAINER_CAPACITY);
    container:setExplored(true);
    return container;
end

function T.canThrow(character, tableObj)
    if not character or not character:isDraggingCorpse() then
        return false;
    end
    if not tableObj or not tableObj:getSquare() or tableObj:getObjectIndex() < 0 then
        return false;
    end
    if not TCA.isLongTable(tableObj) or TCA.tableHasBody(tableObj) then
        return false;
    end
    if TCA.getTableClutter(tableObj) then
        return false;
    end
    return true;
end

function T.findCorpseItem(container)
    local items = container:getItems();
    for i = 0, items:size() - 1 do
        local item = items:get(i);
        if item:isHumanCorpse() then
            return item;
        end
    end
    return nil;
end

function T.placeItemOnTable(character, item, container, tableObj)
    container:Remove(item);
    if isServer() and not TCA.tableHasBody(tableObj) and not TCA.getTableClutter(tableObj) and TCA.placeItemBodyOnTable(item, tableObj, character) then
        return true;
    end
    local sq = tableObj:getSquare();
    local body = sq:tryAddCorpseToWorld(item, 0.5, 0.5);
    if not body then
        return false;
    end
    if TCA.tableHasBody(tableObj) or TCA.getTableClutter(tableObj) then
        return false;
    end
    return TCA.placeBodyOnTable(body, tableObj, character);
end

function T.registerServer(character, grappled, tableObj)
    if not character or not grappled or not tableObj then
        return;
    end
    local entry = {};
    entry.grappled = grappled;
    entry.tableObject = tableObj;
    T.serverPending[character:getOnlineID()] = entry;
end

function T.onClientCommand(module, command, player, args)
    if module == "TCA" and command == "tableBodyMissing" and args then
        T.onBodyMissing(args);
        return;
    end
    if module ~= "deadBody" or command ~= "addBody" or not player then
        return;
    end
    local id = player:getOnlineID();
    local entry = T.serverPending[id];
    if not entry then
        return;
    end
    T.serverPending[id] = nil;
    local container = T.newContainer(entry.tableObject);
    local item = entry.grappled:becomeCorpseItem(container, player);
    if not item then
        return;
    end
    T.placeItemOnTable(player, item, container, entry.tableObject);
end

function T.queueSync(x, y, z, delays)
    if not isServer() then
        return;
    end
    local entry = {};
    entry.x = x;
    entry.y = y;
    entry.z = z;
    entry.delays = delays or T.SYNC_DELAYS_MS;
    entry.final = delays ~= nil;
    entry.start = getTimestampMs();
    entry.step = 1;
    table.insert(T.syncQueue, entry);
end

function T.findTableBodies(x, y, z)
    local found = {};
    local sq = getCell():getGridSquare(math.floor(x), math.floor(y), math.floor(z + 0.01));
    if not sq then
        return found, nil;
    end
    local bodies = sq:getDeadBodys();
    for i = 0, bodies:size() - 1 do
        local body = bodies:get(i);
        if not body:isAnimal() and not TCA.isBodyOnFloor(body) and math.abs(body:getX() - x) <= T.SYNC_DIST and math.abs(body:getY() - y) <= T.SYNC_DIST then
            table.insert(found, body);
        end
    end
    return found, sq;
end

function T.onServerSyncTick()
    if #T.syncQueue == 0 then
        return;
    end
    local now = getTimestampMs();
    local queue = T.syncQueue;
    T.syncQueue = {};
    for i = 1, #queue do
        local entry = queue[i];
        if now - entry.start >= entry.delays[entry.step] then
            local bodies, sq = T.findTableBodies(entry.x, entry.y, entry.z);
            if sq then
                local args = {};
                args.x = entry.x;
                args.y = entry.y;
                args.z = entry.z;
                args.present = #bodies > 0;
                args.final = entry.final;
                sendServerCommand("TCA", "tableBody", args);
            end
            entry.step = entry.step + 1;
        end
        if entry.step <= #entry.delays then
            table.insert(T.syncQueue, entry);
        end
    end
end

function T.isResendQueued(x, y, z)
    for i = 1, #T.syncQueue do
        local entry = T.syncQueue[i];
        if entry.final and entry.x == x and entry.y == y and entry.z == z then
            return true;
        end
    end
    return false;
end

function T.onBodyMissing(args)
    local x = tonumber(args.x);
    local y = tonumber(args.y);
    local z = tonumber(args.z);
    if not x or not y or not z or T.isResendQueued(x, y, z) then
        return;
    end
    local bodies = T.findTableBodies(x, y, z);
    if #bodies == 0 then
        return;
    end
    sendCorpse(bodies[#bodies]);
    T.queueSync(x, y, z, T.RESEND_DELAYS_MS);
end

function T.onServerCommand(module, command, args)
    if module ~= "TCA" or command ~= "tableBody" or not args then
        return;
    end
    local bodies, sq = T.findTableBodies(args.x, args.y, args.z);
    if not sq then
        return;
    end
    local keep = 0;
    if args.present then
        keep = 1;
    end
    for i = 1, #bodies - keep do
        sq:removeCorpse(bodies[i], true);
    end
    if keep == 0 then
        return;
    end
    local body = bodies[#bodies];
    if body then
        body:removeFromWorld();
        body:addToWorld();
        body:invalidateCorpse();
        body:setInvalidateNextRender(true);
    elseif not args.final then
        local missing = {};
        missing.x = args.x;
        missing.y = args.y;
        missing.z = args.z;
        sendClientCommand(getPlayer(), "TCA", "tableBodyMissing", missing);
    end
end

function T.watchLocal(character, tableObj, container)
    local entry = {};
    entry.character = character;
    entry.tableObject = tableObj;
    entry.container = container;
    entry.time = getTimestampMs();
    table.insert(T.localPending, entry);
end

function T.onTick()
    if #T.localPending == 0 then
        return;
    end
    local now = getTimestampMs();
    local keep = {};
    for i = 1, #T.localPending do
        local entry = T.localPending[i];
        local item = T.findCorpseItem(entry.container);
        if item then
            T.placeItemOnTable(entry.character, item, entry.container, entry.tableObject);
        elseif now - entry.time < T.LOCAL_TIMEOUT_MS then
            table.insert(keep, entry);
        end
    end
    T.localPending = keep;
end

Events.OnClientCommand.Add(T.onClientCommand);
Events.OnServerCommand.Add(T.onServerCommand);
Events.OnTick.Add(T.onServerSyncTick);
Events.OnTick.Add(T.onTick);
