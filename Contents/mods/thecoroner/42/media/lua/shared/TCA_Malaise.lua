require "TCA_Shared";
require "TCA_Sandbox";
require "TCA_Exam";
require "TCA_DeathTime";

TCA = TCA or {};
TCA.Malaise = TCA.Malaise or {};

local M = TCA.Malaise;

M.DRAWS = "TCA_BloodDraws";
M.WINDOW_HOURS = 24;
M.SAFE_TUBES = 3;

M.RISK = 0.05;
M.RISK_MAX = 0.6;
M.RISK_HEMOPHOBIC = 4;
M.RISK_HUNGER = 1.5;
M.RISK_THIRST = 1.3;
M.RISK_FATIGUE = 1.5;
M.RISK_ROOKIE = 1.5;
M.RISK_EXPERT = 0.7;
M.RISK_SEATED = 0.35;
M.RISK_TUBES = 2;
M.NEED_LEVEL = 0.25;
M.FATIGUE_LEVEL = 0.6;
M.ROOKIE_LEVEL = 2;
M.EXPERT_LEVEL = 6;
M.FAINT_CHANCE = 0.35;

M.SICKNESS = 38;
M.ENDURANCE_SICK = 0.25;
M.ENDURANCE_WEAK = 0.35;
M.ENDURANCE_FLOOR = 0.15;
M.FATIGUE_WEAK = 0.15;
M.THIRST_WEAK = 0.12;

function M.countTube(target)
    local draws = ModData.getOrCreate(M.DRAWS);
    local key = TCA.Exam.getObserverKey(target);
    local now = TCA.DeathTime.now();
    local kept = {};
    if type(draws[key]) == "table" then
        for i = 1, #draws[key] do
            local time = tonumber(draws[key][i]);
            if time and now - time < M.WINDOW_HOURS then
                table.insert(kept, time);
            end
        end
    end
    table.insert(kept, now);
    draws[key] = kept;
    return #kept;
end

function M.getRisk(drawer, target, seated, tubes)
    local stats = target:getStats();
    local level = drawer:getPerkLevel(Perks.Doctor);
    local risk = M.RISK;
    if target:hasTrait(CharacterTrait.HEMOPHOBIC) then
        risk = risk * M.RISK_HEMOPHOBIC;
    end
    if stats:get(CharacterStat.HUNGER) > M.NEED_LEVEL then
        risk = risk * M.RISK_HUNGER;
    end
    if stats:get(CharacterStat.THIRST) > M.NEED_LEVEL then
        risk = risk * M.RISK_THIRST;
    end
    if stats:get(CharacterStat.FATIGUE) > M.FATIGUE_LEVEL then
        risk = risk * M.RISK_FATIGUE;
    end
    if level < M.ROOKIE_LEVEL then
        risk = risk * M.RISK_ROOKIE;
    elseif level >= M.EXPERT_LEVEL then
        risk = risk * M.RISK_EXPERT;
    end
    if tubes > M.SAFE_TUBES then
        risk = risk * M.RISK_TUBES;
    end
    if seated then
        risk = risk * M.RISK_SEATED;
    end
    return math.min(M.RISK_MAX, risk);
end

function M.syncStat(target, stat)
    if isServer() then
        syncPlayerStats(target, SyncPlayerStatsPacket.getBitMaskForStat(stat));
    end
end

function M.raiseStat(target, stat, wanted)
    local missing = wanted - target:getStats():get(stat);
    if missing > 0 then
        target:getStats():add(stat, missing);
        M.syncStat(target, stat);
    end
end

function M.addStat(target, stat, amount)
    target:getStats():add(stat, amount);
    M.syncStat(target, stat);
end

function M.tire(target, amount)
    local stats = target:getStats();
    local room = stats:get(CharacterStat.ENDURANCE) - M.ENDURANCE_FLOOR;
    if room > 0 then
        stats:remove(CharacterStat.ENDURANCE, math.min(room, amount));
        M.syncStat(target, CharacterStat.ENDURANCE);
    end
end

function M.apply(target, sick, weak, faint)
    if sick then
        M.raiseStat(target, CharacterStat.FOOD_SICKNESS, M.SICKNESS);
        M.tire(target, M.ENDURANCE_SICK);
    end
    if weak then
        M.tire(target, M.ENDURANCE_WEAK);
        M.addStat(target, CharacterStat.FATIGUE, M.FATIGUE_WEAK);
        M.addStat(target, CharacterStat.THIRST, M.THIRST_WEAK);
    end
    local out = {};
    out.sick = sick;
    out.weak = weak;
    out.faint = faint;
    if isServer() then
        sendServerCommand(target, "TCA", "malaise", out);
        if faint then
            M.broadcast(target, true);
        end
    elseif TCA_MalaiseClient then
        TCA_MalaiseClient.receive(target, out);
    end
end

function M.broadcast(target, down)
    local args = {};
    args.id = target:getOnlineID();
    args.down = down;
    sendServerCommand("TCA", "fainted", args);
end

function M.afterDraw(drawer, target, seated)
    local tubes = M.countTube(target);
    if not TCA.Sandbox.areBloodDrawEffectsEnabled() then
        return;
    end
    local weak = tubes > M.SAFE_TUBES;
    local sick = ZombRandFloat(0, 1) < M.getRisk(drawer, target, seated, tubes);
    local faint = sick and not seated and target:hasTrait(CharacterTrait.HEMOPHOBIC) and ZombRandFloat(0, 1) < M.FAINT_CHANCE;
    if sick or weak then
        M.apply(target, sick, weak, faint);
    end
end

function M.onClientCommand(module, command, player, args)
    if module == "TCA" and command == "wokeUp" and player then
        M.broadcast(player, false);
    end
end

Events.OnClientCommand.Add(M.onClientCommand);
