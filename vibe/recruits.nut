// What Bro Studio does by the settings in defaults, for those who play without it
local mod = ::Vibe.mh;
local Rand = ::std.Rand.using(::std.rng), Player = ::std.Player;

// Vanilla's permanent injuries mostly make a bro useless
local INJURED = ::Hooks.hasMod("mod_perma_hackflow") ? 0.05 : 0;
local MORE_TALENT = 0.6;

// Bros an origin starts with build upon their own talents and have no injuries
local originFrame = -1;
local isOrigin = @() originFrame == ::Time.getFrame();

local isUntalented = function (_bro) {
    local background = _bro.getBackground();
    return background != null && background.isUntalented();
}

mod.hook("scripts/entity/tactical/player", function (q) {
    q.fillTalentValues = @(__original) function () {
        __original();
        if (isOrigin() || !::Vibe.Modes.AutoBattle || isUntalented(this)) return;
        if (Rand.chance(MORE_TALENT)) Player.addTalents(this, 1);
    }
    q.setStartValuesEx = @(__original) function (_backgrounds, _addTraits = true) {
        __original(_backgrounds, _addTraits);
        if (isOrigin() || !_addTraits) return;
        Player.addTraits(this, 1);
        if (Rand.chance(INJURED)) getSkills().add(
            ::new("scripts/skills/" + Rand.choice(::Const.Injury.Permanent).Script));
    }
    q.getHiringCost = @(__original) function () {
        local cost = __original();
        return getSkills().hasSkillOfType(::Const.SkillType.PermanentInjury)
            ? ::Math.ceil(cost * 0.7) : cost;
    }
});

mod.hookTree("scripts/scenarios/world/starting_scenario", function (q) {
    q.onSpawnAssets = @(__original) function () {
        originFrame = ::Time.getFrame();
        __original();
        originFrame = -1;
        foreach (bro in ::World.getPlayerRoster().getAll()) {
            if (!isUntalented(bro))
                Player.fitTalents(bro, 3, ::Vibe.Modes.AutoBattle ? 4 : 3, MORE_TALENT);
            Player.addTraits(bro, 1);
        }
    }
});
