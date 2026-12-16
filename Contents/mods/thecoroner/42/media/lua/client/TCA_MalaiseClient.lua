require "TCA_Malaise";
require "TimedActions/ISTimedActionQueue";

TCA_MalaiseClient = TCA_MalaiseClient or {};

local Q = TCA_MalaiseClient;

Q.VARIABLE = "TCA_Fainted";
Q.SICK_MS = 100000;
Q.WEAK_MS = 50000;
Q.EASE_MS = 30000;
Q.SICK_FORCE = 1;
Q.WEAK_FORCE = 0.6;
Q.RADIUS_CLEAR = 14;
Q.RADIUS_BLUR = 4;
Q.RADIUS_WAVE = 1.5;
Q.WAVE_MS = 1300;

Q.FAINT_MS = 9000;
Q.FALL_MS = 3000;
Q.FADE_SECONDS = 2;
Q.OTHERS_MS = 20000;

Q.dizzy = Q.dizzy or {};
Q.fainted = Q.fainted or {};
Q.others = Q.others or {};

local function mix(a, b, t)
    return a + (b - a) * t;
end

function Q.startDizzy(player, duration, force)
    local num = player:getPlayerNum();
    local state = Q.dizzy[num];
    if state and state.left > duration then
        return;
    end
    if not state then
        triggerEvent("OnOverrideSearchManager", true, num);
    end
    state = {};
    state.left = duration;
    state.force = force;
    state.time = 0;
    Q.dizzy[num] = state;
end

function Q.stopDizzy(num)
    Q.dizzy[num] = nil;
    getSearchMode():setEnabled(num, false);
    triggerEvent("OnOverrideSearchManager", false, num);
end

function Q.updateDizzy(num, state, dt)
    state.left = state.left - dt;
    state.time = state.time + dt;
    if state.left <= 0 then
        Q.stopDizzy(num);
        return;
    end
    local force = state.force * math.min(1, state.left / Q.EASE_MS);
    local radius = mix(Q.RADIUS_CLEAR, Q.RADIUS_BLUR + Q.RADIUS_WAVE * math.sin(state.time / Q.WAVE_MS), force);
    local mode = getSearchMode():getSearchModeForPlayer(num);
    mode:getBlur():setTargets(0.9 * force, 0.9 * force);
    mode:getDesat():setTargets(0.4 * force, 0.4 * force);
    mode:getDarkness():setTargets(0.45 * force, 0.45 * force);
    mode:getRadius():setTargets(radius, radius);
    mode:getGradientWidth():setTargets(4, 4);
    getSearchMode():setEnabled(num, true);
end

function Q.startFaint(player)
    local num = player:getPlayerNum();
    if Q.fainted[num] or player:getVehicle() or player:isDead() then
        return;
    end
    local state = {};
    state.time = 0;
    state.lying = false;
    Q.fainted[num] = state;
    ISTimedActionQueue.clear(player);
    player:setVariable(Q.VARIABLE, true);
    player:setVariable("BumpDone", false);
    player:setBumpFall(true);
    player:setKnockedDown(true);
    player:setBannedAttacking(true);
    UIManager.setFadeBeforeUI(num, true);
    UIManager.FadeOut(num, Q.FADE_SECONDS);
end

function Q.stopFaint(player, num)
    Q.fainted[num] = nil;
    player:setVariable(Q.VARIABLE, false);
    player:setVariable("BumpDone", true);
    player:setBumpFall(false);
    player:setKnockedDown(false);
    player:setBannedAttacking(false);
    UIManager.FadeIn(num, Q.FADE_SECONDS);
    if isClient() then
        sendClientCommand(player, "TCA", "wokeUp", {});
    end
end

function Q.updateFaint(player, num, state, dt)
    state.time = state.time + dt;
    local name = string.lower(tostring(player:getCurrentActionContextStateName()));
    local down = name == "getup" or name == "knockeddown";
    if name == "getup" then
        state.lying = true;
        player:setFallOnFront(true);
        player:setSitOnGround(false);
    end
    local disturbed = not down and (state.lying or state.time > Q.FALL_MS);
    if player:isDead() or disturbed or state.time >= Q.FAINT_MS then
        Q.stopFaint(player, num);
        return;
    end
    player:setBannedAttacking(true);
end

function Q.receive(player, out)
    if not player then
        return;
    end
    if out.faint then
        HaloTextHelper.addBadText(player, getText("IGUI_TCA_MalaiseFaint"));
        Q.startFaint(player);
    elseif out.sick then
        HaloTextHelper.addBadText(player, getText("IGUI_TCA_MalaiseSick"));
    end
    if out.weak then
        HaloTextHelper.addBadText(player, getText("IGUI_TCA_MalaiseWeak"));
    end
    if out.sick then
        Q.startDizzy(player, Q.SICK_MS, Q.SICK_FORCE);
    elseif out.weak then
        Q.startDizzy(player, Q.WEAK_MS, Q.WEAK_FORCE);
    end
end

function Q.onPlayerUpdate(player)
    local num = player:getPlayerNum();
    local dizzy = Q.dizzy[num];
    local fainted = Q.fainted[num];
    if (not dizzy and not fainted) or not player:isLocalPlayer() then
        return;
    end
    local now = getTimestampMs();
    local state = dizzy or fainted;
    local dt = math.max(0, math.min(200, now - (state.last or now)));
    if fainted then
        fainted.last = now;
        Q.updateFaint(player, num, fainted, dt);
    end
    if dizzy then
        dizzy.last = now;
        Q.updateDizzy(num, dizzy, dt);
    end
end

function Q.onPlayerDeath(player)
    local num = player:getPlayerNum();
    if Q.fainted[num] then
        Q.stopFaint(player, num);
    end
    if Q.dizzy[num] then
        Q.stopDizzy(num);
    end
end

function Q.showOther(args)
    local other = getPlayerByOnlineID(tonumber(args.id) or -1);
    if not other or other:isLocalPlayer() then
        return;
    end
    local down = args.down == true;
    if down then
        other:setFallOnFront(true);
    end
    other:setVariable(Q.VARIABLE, down);
    Q.others[args.id] = nil;
    if down then
        Q.others[args.id] = { player = other, time = getTimestampMs() };
    end
end

function Q.onTick()
    for id, entry in pairs(Q.others) do
        if getTimestampMs() - entry.time > Q.OTHERS_MS then
            entry.player:setVariable(Q.VARIABLE, false);
            Q.others[id] = nil;
            return;
        end
    end
end

function Q.onServerCommand(module, command, args)
    if module ~= "TCA" or not args then
        return;
    end
    if command == "malaise" then
        Q.receive(getPlayer(), args);
    elseif command == "fainted" then
        Q.showOther(args);
    end
end

Events.OnPlayerUpdate.Add(Q.onPlayerUpdate);
Events.OnPlayerDeath.Add(Q.onPlayerDeath);
Events.OnServerCommand.Add(Q.onServerCommand);
Events.OnTick.Add(Q.onTick);
