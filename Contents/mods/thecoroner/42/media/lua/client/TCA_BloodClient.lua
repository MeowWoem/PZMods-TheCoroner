require "TCA_Blood";
require "TCA_BloodUI";
require "TCA_BloodCard";
require "TCA_BloodCardUI";
require "TCA_MalaiseClient";
require "TCA_ThermometerClient";
require "TimedActions/TCA_DrawBloodAction";
require "TimedActions/TCA_BloodAnalysisAction";
require "TimedActions/TCA_CleanMicroscopeAction";
require "TimedActions/TCA_BloodCardAction";
require "ISUI/ISModalDialog";

TCA_BloodClient = TCA_BloodClient or {};

local C = TCA_BloodClient;
local BL = TCA.Blood;

function C.setTooltip(option, key, inventory, available)
    option.notAvailable = not available;
    local tooltip;
    if inventory then
        tooltip = ISInventoryPaneContextMenu.addToolTip();
    else
        tooltip = ISWorldObjectContextMenu.addToolTip();
    end
    tooltip.description = getText(key);
    option.toolTip = tooltip;
end

function C.onDrawBody(playerObj, body)
    if not body or not body:getSquare() then
        return;
    end
    local kit = BL.findConsumable(playerObj, BL.KIT_ITEM);
    if kit and luautils.walkAdj(playerObj, body:getSquare(), false) then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, kit);
        ISTimedActionQueue.add(TCA_DrawBloodAction:new(playerObj, body:getX(), body:getY(), body:getZ(), nil));
    end
end

function C.addDrawOption(context, playerObj, body)
    local option = context:addOption(getText("ContextMenu_TCA_DrawBlood"), playerObj, C.onDrawBody, body);
    ISWorldObjectContextMenu.initWorldItemHighlightOption(option, body);
    local block = BL.getDrawBlock(body);
    if block then
        C.setTooltip(option, block);
    elseif not BL.findConsumable(playerObj, BL.KIT_ITEM) then
        C.setTooltip(option, "Tooltip_TCA_NeedBloodKit");
    elseif TCA.isTooDark(playerObj) then
        C.setTooltip(option, "Tooltip_TCA_TooDark");
    end
end

function C.startLiving(playerObj, target)
    local kit = BL.findConsumable(playerObj, BL.KIT_ITEM);
    if not kit or not target or target:isDead() or not target:getCurrentSquare() then
        return;
    end
    if target == playerObj or luautils.walkAdj(playerObj, target:getCurrentSquare(), false) then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, kit);
        local seated = target:isSitting() or target:getVehicle() ~= nil;
        ISTimedActionQueue.add(TCA_DrawBloodAction:new(playerObj, target:getX(), target:getY(), target:getZ(), target, seated));
    end
end

function C.onDrawOther(playerObj, target)
    if not isClient() then
        C.startLiving(playerObj, target);
        return;
    end
    local args = {};
    args.target = target:getOnlineID();
    sendClientCommand(playerObj, "TCA", "bloodRequest", args);
end

function C.onAnalyse(playerObj, square, item)
    if luautils.walkAdj(playerObj, square, false) then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item);
        if item:getFullType() == BL.SAMPLE_ITEM then
            ISInventoryPaneContextMenu.transferIfNeeded(playerObj, BL.findConsumable(playerObj, BL.SLIDES_ITEM));
            ISInventoryPaneContextMenu.transferIfNeeded(playerObj, BL.findConsumable(playerObj, BL.STAIN_ITEM));
        end
        ISTimedActionQueue.add(TCA_BloodAnalysisAction:new(playerObj, square, item));
    end
end

function C.addItemOptions(menu, playerObj, square, fullType, key, dark)
    local items = playerObj:getInventory():getAllTypeRecurse(fullType);
    for i = 0, items:size() - 1 do
        local item = items:get(i);
        local code = tostring(item:getModData()["TCA_B_code"] or "?");
        local option = menu:addOption(getText(key, code), playerObj, C.onAnalyse, square, item);
        if dark then
            C.setTooltip(option, "Tooltip_TCA_TooDark");
        elseif not BL.isUsableItem(item) then
            C.setTooltip(option, "Tooltip_TCA_BloodItemEmpty");
        elseif fullType == BL.SAMPLE_ITEM and not BL.canPrepare(playerObj) then
            C.setTooltip(option, "Tooltip_TCA_NeedSlideStain");
        end
    end
end

function C.onCleanMicroscope(playerObj, square)
    local cleaner = BL.findCleaner(playerObj);
    if cleaner and luautils.walkAdj(playerObj, square, false) then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, cleaner);
        ISTimedActionQueue.add(TCA_CleanMicroscopeAction:new(playerObj, square:getX(), square:getY(), square:getZ()));
    end
end

function C.addCleanOption(menu, playerObj, square)
    local dirt = BL.readDirt(square);
    if dirt <= 0 then
        return;
    end
    local option = menu:addOption(getText("ContextMenu_TCA_CleanLens", math.floor(dirt * 100) .. " %"), playerObj, C.onCleanMicroscope, square);
    C.setTooltip(option, "Tooltip_TCA_CleanLens", false, BL.findCleaner(playerObj) ~= nil);
end

function C.addAnalysisMenu(context, playerObj, square)
    local option = context:addOption(getText("ContextMenu_TCA_BloodAnalysis"));
    local menu = ISContextMenu:getNew(context);
    context:addSubMenu(option, menu);
    local inv = playerObj:getInventory();
    if inv:getAllTypeRecurse(BL.SAMPLE_ITEM):size() + inv:getAllTypeRecurse(BL.SMEAR_ITEM):size() == 0 then
        C.setTooltip(menu:addOption(getText("ContextMenu_TCA_NoSample")), "Tooltip_TCA_NeedBloodSample");
    end
    local dark = TCA.isTooDark(playerObj);
    C.addItemOptions(menu, playerObj, square, BL.SAMPLE_ITEM, "ContextMenu_TCA_PrepareSmear", dark);
    C.addItemOptions(menu, playerObj, square, BL.SMEAR_ITEM, "ContextMenu_TCA_ExamineSmear", dark);
    C.addCleanOption(menu, playerObj, square);
end

function C.findMicroscopeSquare(worldobjects)
    for i = 1, #worldobjects do
        local square = worldobjects[i]:getSquare();
        if BL.findMicroscope(square) then
            return square;
        end
    end
    return nil;
end

function C.onFillWorldObjectContextMenu(player, context, worldobjects, test)
    local playerObj = getSpecificPlayer(player);
    if test or not playerObj or playerObj:isDead() or playerObj:getVehicle() then
        return;
    end
    local square = C.findMicroscopeSquare(worldobjects);
    if square then
        C.addAnalysisMenu(context, playerObj, square);
    end
    local fetch = ISWorldObjectContextMenu.fetchVars;
    local target = fetch and fetch.clickedPlayer;
    if not target or target == playerObj or target:isDead() or target:isAnimal() or not TCA.Sandbox.isLivingBloodTestAllowed() then
        return;
    end
    if BL.findConsumable(playerObj, BL.KIT_ITEM) then
        context:addOption(getText("ContextMenu_TCA_DrawBloodOf", target:getDisguisedDisplayName()), playerObj, C.onDrawOther, target);
    end
end

function C.onGroupCard(playerObj, item)
    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, item);
    if item:getFullType() == BL.SAMPLE_ITEM then
        ISInventoryPaneContextMenu.transferIfNeeded(playerObj, BL.findConsumable(playerObj, TCA.BloodCard.KIT_ITEM));
    end
    ISTimedActionQueue.add(TCA_BloodCardAction:new(playerObj, item));
end

function C.addGroupOption(context, playerObj, item)
    local isCard = item:getFullType() == TCA.BloodCard.CARD_ITEM;
    if not isCard and not TCA.BloodCard.getSampleGroup(item) then
        return;
    end
    local key = "ContextMenu_TCA_BloodType";
    if isCard then
        key = TCA.BloodCard.isUnfinished(item) and "ContextMenu_TCA_ResumeCard" or "ContextMenu_TCA_ViewCard";
    end
    local option = context:addOption(getText(key), playerObj, C.onGroupCard, item);
    if TCA.isTooDark(playerObj) then
        C.setTooltip(option, "Tooltip_TCA_TooDark", true);
    elseif not isCard and not TCA.BloodCard.canStart(playerObj, item) then
        C.setTooltip(option, "Tooltip_TCA_NeedGroupKit", true);
    end
end

function C.addNoticeOption(context, playerObj)
    local option = context:addOption(getText("ContextMenu_TCA_ReadNotice"), playerObj, TCA_BloodNoticeUI.open);
    if not TCA.BloodCard.canReadNotice(playerObj) then
        C.setTooltip(option, "Tooltip_TCA_CannotRead", true);
    elseif TCA.isTooDark(playerObj) then
        C.setTooltip(option, "Tooltip_TCA_TooDark", true);
    end
end

function C.onFillInventoryMenu(player, context, items)
    local playerObj = getSpecificPlayer(player);
    local actual = ISInventoryPane.getActualItems(items);
    if not playerObj or #actual ~= 1 or not playerObj:getInventory():containsRecursive(actual[1]) then
        return;
    end
    local fullType = actual[1]:getFullType();
    if fullType == BL.SAMPLE_ITEM or fullType == TCA.BloodCard.CARD_ITEM then
        C.addGroupOption(context, playerObj, actual[1]);
        return;
    end
    if fullType == TCA.BloodCard.KIT_ITEM then
        C.addNoticeOption(context, playerObj);
        return;
    end
    if fullType ~= BL.KIT_ITEM or not TCA.Sandbox.isLivingBloodTestAllowed() then
        return;
    end
    local option = context:addOption(getText("ContextMenu_TCA_DrawOwnBlood"), playerObj, C.startLiving, playerObj);
    if TCA.isTooDark(playerObj) then
        C.setTooltip(option, "Tooltip_TCA_TooDark", true);
    else
        C.setTooltip(option, "Tooltip_TCA_DrawOwnBlood", true, true);
    end
    if TCA_Client.isDebug() and not isClient() then
        context:addOption("DEBUG: malaise", playerObj, TCA.Malaise.apply, true, false, false);
        context:addOption("DEBUG: too many tubes", playerObj, TCA.Malaise.apply, false, true, false);
        context:addOption("DEBUG: faint", playerObj, TCA.Malaise.apply, true, false, true);
    end
end

function C.onAnswerRequest(target, button)
    local args = {};
    args.requester = button.parent.requesterId;
    args.ok = button.internal == "YES";
    sendClientCommand(getPlayer(), "TCA", "bloodAnswer", args);
end

function C.receiveRequest(args)
    local requester = getPlayerByOnlineID(args.requester);
    if not requester then
        return;
    end
    local text = getText("IGUI_TCA_BloodRequest", requester:getDisguisedDisplayName());
    local modal = ISModalDialog:new(getCore():getScreenWidth() / 2 - 175, getCore():getScreenHeight() / 2 - 75, 350, 150, text, true, nil, C.onAnswerRequest);
    modal:initialise();
    modal:addToUIManager();
    modal.requesterId = args.requester;
    modal.moveWithMouse = true;
    modal:bringToTop();
end

function C.receiveAnswer(args)
    local target = getPlayerByOnlineID(args.target);
    if not target then
        return;
    end
    if args.ok then
        C.startLiving(getPlayer(), target);
    else
        HaloTextHelper.addBadText(getPlayer(), getText("IGUI_TCA_TempRefused", target:getDisguisedDisplayName()));
    end
end

function C.getXpText(out)
    local key = out.kind == "smear" and "IGUI_TCA_BloodXpSmear" or "IGUI_TCA_BloodXpTest";
    if out.reason then
        return getText(key, getText("IGUI_TCA_BloodXp" .. tostring(out.reason)));
    end
    local xp = math.floor((tonumber(out.xp) or 0) * 10 + 0.5) / 10;
    if xp <= 0 then
        return nil;
    end
    return getText(key, "+" .. tostring(xp));
end

function C.receiveXp(out)
    local text = C.getXpText(out);
    if out.kind == "card" and TCA_BloodCardUI.instance then
        TCA_BloodCardUI.instance.xpText = text;
        TCA_BloodCardUI.instance.reportLines = nil;
    elseif out.kind ~= "card" and TCA_BloodUI.instance then
        TCA_BloodUI.instance.xpTexts[out.kind] = text;
    end
end

function C.onServerCommand(module, command, args)
    if module ~= "TCA" or not args then
        return;
    end
    if command == "bloodRequest" then
        C.receiveRequest(args);
    elseif command == "bloodAnswer" then
        C.receiveAnswer(args);
    elseif command == "bloodSmear" and TCA_BloodUI.instance then
        TCA_BloodUI.instance:onSmearReady(tonumber(args.id) or -1);
    elseif command == "bloodXp" then
        C.receiveXp(args);
    elseif command == "cardReady" and TCA_BloodCardUI.instance then
        TCA_BloodCardUI.instance:onCardReady(tonumber(args.id) or -1);
    end
end

function C.requestStart(playerObj, sampleId)
    if not isClient() then
        return BL.startSmear(playerObj, sampleId);
    end
    local args = {};
    args.id = sampleId;
    sendClientCommand(playerObj, "TCA", "bloodStart", args);
    return true;
end

function C.requestFinish(playerObj, cols, stain)
    if not isClient() then
        local item = BL.finishSmear(playerObj, cols, stain);
        return item and item:getID() or -1;
    end
    local args = {};
    args.cols = cols;
    args.stain = stain;
    sendClientCommand(playerObj, "TCA", "bloodFinish", args);
    return nil;
end

function C.requestConclude(playerObj, smearId, verdict, coverage, marks, healthy, stage, bactStage)
    if not isClient() then
        BL.conclude(playerObj, smearId, verdict, coverage, marks, healthy, stage, bactStage);
        return;
    end
    local args = {};
    args.id = smearId;
    args.verdict = verdict;
    args.coverage = coverage;
    args.marks = marks;
    args.healthy = healthy;
    args.stage = stage;
    args.bactStage = bactStage;
    sendClientCommand(playerObj, "TCA", "bloodConclude", args);
end

function C.requestCardStart(playerObj, sampleId)
    if not isClient() then
        local card = TCA.BloodCard.start(playerObj, sampleId);
        return card and card:getID() or -1;
    end
    if not TCA.BloodCard.canStart(playerObj, playerObj:getInventory():getItemWithID(sampleId)) then
        return -1;
    end
    local args = {};
    args.id = sampleId;
    sendClientCommand(playerObj, "TCA", "cardStart", args);
    return nil;
end

function C.requestCardConclude(playerObj, args)
    if not isClient() then
        TCA.BloodCard.conclude(playerObj, args);
        return;
    end
    sendClientCommand(playerObj, "TCA", "cardConclude", args);
end

function C.requestCardSave(playerObj, cardId, state)
    TCA.BloodCard.save(playerObj, cardId, state);
    if isClient() then
        local args = {};
        args.id = cardId;
        args.state = state;
        sendClientCommand(playerObj, "TCA", "cardSave", args);
    end
end

Events.OnFillWorldObjectContextMenu.Add(C.onFillWorldObjectContextMenu);
Events.OnFillInventoryObjectContextMenu.Add(C.onFillInventoryMenu);
Events.OnServerCommand.Add(C.onServerCommand);
