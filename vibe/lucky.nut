local mod = ::Vibe.mh;

local SURVIVE = 0.25; // of the deaths
local LOOT = 25;
local REROLL = 33;

local function isLucky(_actor) {
    return !::std.Util.isNull(_actor) && _actor.getSkills().hasSkill("trait.lucky");
}

mod.hook("scripts/skills/traits/lucky_trait", function (q) {
    q.getTooltip = @(__original) function () {
        local ret = __original();
        ret.push({
            id = 10
            type = "text"
            icon = "ui/icons/special.png"
            text = "Better chances here and there"
        });
        return ret;
    }
});

mod.hook("scripts/entity/tactical/player", function (q) {
    // A share of the remaining risk: stacks with anything and never makes a bro immortal
    q.isReallyKilled = @(__original) function (_fatalityType) {
        local props = m.CurrentProperties, mult = props.SurviveWithInjuryChanceMult;
        local usual = ::Const.Combat.SurviveWithInjuryChance, chance = usual * mult;
        if (chance <= 0 || chance >= 100 || !isLucky(this)) return __original(_fatalityType);

        props.SurviveWithInjuryChanceMult = (chance + (100 - chance) * SURVIVE) / usual;
        local ret = __original(_fatalityType);
        props.SurviveWithInjuryChanceMult = mult;
        return ret;
    }
});

// Reforged hides the killer from the loot functions
local luckyKillFrame = null;
mod.hook("scripts/entity/tactical/actor", function (q) {
    q.kill = @(__original) function (_killer = null, _skill = null,
            _fatalityType = ::Const.FatalityType.None, _silent = false) {
        local outer = luckyKillFrame;
        luckyKillFrame = isLucky(_killer) ? ::Time.getFrame() : null;
        __original(_killer, _skill, _fatalityType, _silent);
        luckyKillFrame = outer;
    }
});
mod.hook("scripts/states/world/asset_manager", function (q) {
    q.getExtraLootChance = @(__original) function () {
        return __original() + (luckyKillFrame == ::Time.getFrame() ? LOOT : 0);
    }
});

if (::Hooks.hasMod("backgroundBonuses")) {
    local copy = @(_attributes) _attributes.map(@(values) clone values);
    local function total(_attributes) {
        local sum = 0;
        foreach (values in _attributes) foreach (value in values) sum += value;
        return sum;
    }

    // Gamblers roll a die for their attributes on level up
    mod.hook("scripts/skills/backgrounds/gambler_background", function (q) {
        q.onUpdateLevel = @(__original) function () {
            local actor = getContainer().getActor();
            if (!isLucky(actor) || ::Math.rand(1, 100) > REROLL) return __original();

            local before = copy(actor.m.Attributes);
            __original();
            local first = actor.m.Attributes;
            actor.m.Attributes = before;
            __original();
            if (total(first) > total(actor.m.Attributes)) actor.m.Attributes = first;
        }
    });
}
