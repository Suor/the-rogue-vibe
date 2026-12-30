local mod = ::Vibe.mh;

local MORE = 4; // With auto-battle
local FRONT = 18, RESERVE = 9; // Places the game has

mod.hook("scripts/states/world/asset_manager", function (q) {
    q.getBrothersMaxInCombat = @(__original) function () {
        if (!::Vibe.Modes.AutoBattle) return __original();
        return ::Math.min(__original() + MORE, FRONT);
    }
    q.getBrothersMax = @(__original) function () {
        if (!::Vibe.Modes.AutoBattle) return __original();
        return ::Math.min(__original() + MORE, getBrothersMaxInCombat() + RESERVE);
    }
    // It reads the field, Hardened makes it ask the method itself
    if (!::Hooks.hasMod("mod_hardened")) q.updateFormation = @(__original) function (...) {
        local limit = m.BrothersMaxInCombat;
        m.BrothersMaxInCombat = getBrothersMaxInCombat();
        vargv.insert(0, this);
        __original.acall(vargv);
        m.BrothersMaxInCombat = limit;
    }
});
