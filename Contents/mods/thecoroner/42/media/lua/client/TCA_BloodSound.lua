require "TCA_Sound";

TCA.BloodSound = TCA.BloodSound or {};

local BS = TCA.BloodSound;

BS.DROP = "TCA_BloodDrop";
BS.CLICK = "TCA_FocusClick";
BS.BOTTLE_TAKE = "TCA_BottleTake";
BS.BOTTLE_PUT = "TCA_BottlePut";
BS.SMEAR = "TCA_SmearLoop";
BS.STIR = "TCA_StirLoop";
BS.DRAW = "TCA_BloodDraw";
BS.WIPE = "TCA_LensWipe";
BS.WRITE = "MapAddNote";
BS.MARK = "MapAddSymbol";
BS.PAGE = "PageFlipMagazine";

BS.DROP_GAP_MS = 300;
BS.CLICK_GAP_MS = 45;
BS.CLICK_STEP = 2;
BS.HOLD_MS = 160;
BS.SMOOTH_MS = 70;
BS.FADE_MS = 140;

function BS.new(character)
    local state = {};
    state.character = character;
    state.loops = {};
    state.lastDrop = 0;
    state.lastClick = 0;
    state.delayed = nil;
    return state;
end

function BS.play(state, name)
    TCA.Sound.play(state.character, name);
end

function BS.dripping(state, active, openTime, dropMs)
    if not active then
        state.beat = nil;
        return;
    end
    local now = getTimestampMs();
    local beat = math.floor((now - openTime) * 2 / dropMs);
    if state.beat ~= nil and beat ~= state.beat and now - state.lastDrop >= BS.DROP_GAP_MS then
        state.lastDrop = now;
        BS.play(state, BS.DROP);
    end
    state.beat = beat;
end

function BS.dropLater(state, delay)
    state.delayed = getTimestampMs() + delay;
end

function BS.updateDelayed(state)
    if state.delayed and getTimestampMs() >= state.delayed then
        state.delayed = nil;
        BS.play(state, BS.DROP);
    end
end

function BS.focus(state, value)
    local notch = math.floor(value / BS.CLICK_STEP + 0.5);
    if state.notch == nil then
        state.notch = notch;
        return;
    end
    local now = getTimestampMs();
    if notch ~= state.notch and now - state.lastClick >= BS.CLICK_GAP_MS then
        state.notch = notch;
        state.lastClick = now;
        BS.play(state, BS.CLICK);
    end
end

function BS.stopLoop(state, name)
    local loop = state.loops[name];
    if loop then
        TCA.Sound.fadeOut(state.character, loop.id, loop.volume, BS.FADE_MS);
        state.loops[name] = nil;
    end
end

function BS.loop(state, name, moving, volume, dt)
    local now = getTimestampMs();
    local loop = state.loops[name];
    if not loop then
        if not moving then
            return;
        end
        local id = TCA.Sound.play(state.character, name, 0);
        if not id then
            return;
        end
        loop = { id = id, volume = 0, last = now };
        state.loops[name] = loop;
    end
    if moving then
        loop.last = now;
        loop.target = volume;
    elseif now - loop.last > BS.HOLD_MS then
        BS.stopLoop(state, name);
        return;
    end
    loop.volume = loop.volume + (loop.target - loop.volume) * math.min(1, dt / BS.SMOOTH_MS);
    TCA.Sound.setVolume(state.character, loop.id, loop.volume);
end

function BS.close(state)
    BS.stopLoop(state, BS.SMEAR);
    BS.stopLoop(state, BS.STIR);
    state.delayed = nil;
end
