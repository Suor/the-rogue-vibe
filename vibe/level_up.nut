local mod = ::Vibe.mh;
local _ = "Rosetta" in getroottable() ? ::Rosetta._ : @(s) s;

::Const.XP.MaxLevelWithPerkpoints = 15;
// Level 15 takes 2.5 times the experience of 11, the last one with a perk usually
local XP_MULT = 2;

// Cards to choose from, changed by skills
local CHOICES = 3, MAX_CHOICES = 4;
local CHANGES = {
    ["trait.bright"] = 1,
    ["trait.dumb"] = -1,
    ["trait.determined"] = -1,
    ["injury.brain_damage"] = -1,
    ["perk.student"] = 1,
    ["background.barbarian"] = -1,
    ["background.wildman"] = -1,
    ["background.hackflows_berserker"] = -1,
    ["background.historian"] = 1,
    ["background.apprentice"] = 1,
    ["trait.cocky"] = -1,
    ["trait.old"] = -1,
    // Crock Pot, Pandora's Hobby, Nonhuman Recruits
    ["trait.cp_creative"] = 1,
    ["trait.ph_keener_trait"] = 1,
    ["background.ph_converted_barbarian"] = -1,
    ["background.nhr_orc_young"] = -1,
    ["background.nhr_orc_warrior"] = -1,
    ["background.nhr_orc_berserker"] = -1,
    ["background.nhr_unhold"] = -1,
    ["background.nhr_unhold_bog"] = -1,
    ["background.nhr_unhold_frost"] = -1,
};
// From and to, another one each level
local RANDOM_CHANGES = {
    ["trait.mad"] = [-1, 1],
    ["trait.irrational"] = [-1, 1],
    ["injury.traumatized"] = [-1, 0],
};

local function getChoices(_bro) {
    local skills = _bro.getSkills(), ret = CHOICES;
    foreach (id, change in CHANGES) if (skills.hasSkill(id)) ret += change;
    // Has the same id as other indebted
    local background = _bro.getBackground();
    if (background != null && background.ClassName == "slave_barbarian_background") ret--;
    // Seeded, so that reopening the screen doesn't reroll
    foreach (id, range in RANDOM_CHANGES) if (skills.hasSkill(id))
        ret += ::Reforged.Math.randWithSeed(range[0], range[1], _bro.getUID(), id,
                                            _bro.m.LevelUpsSpent, _bro.getPerkPointsSpent());
    return ::Math.min(MAX_CHOICES, ::Math.max(1, ret));
}

// What a brother favors and excludes, a char per attribute: "+", "-" or "0",
// and the attributes on the cards offered to him: "0,2,4,5,6;..."
local FAVOR = "Vibe.Favor", UPS = "Vibe.Ups";

mod.hook("scripts/ui/global/data_helper", function (q) {
    q.convertEntityToUIData = @(__original) function (_entity, _activeEntity) {
        local ret = __original(_entity, _activeEntity);
        if (_entity == null) return ret;
        local flags = _entity.getFlags();
        ret.vibe <- {
            Choices = getChoices(_entity)
            Favor = flags.has(FAVOR) ? flags.get(FAVOR) : ""
            Ups = flags.has(UPS) ? flags.get(UPS) : ""
            Mins = ::Const.AttributesLevelUp.map(@(a) a.Min)
            Texts = {
                LevelUp = _("Level Up")
                FavorTitle = _("Choose Inclinations")
                Favor = _("Favor some attributes, exclude others. This is for life!")
            }
        };
        return ret;
    }
});
mod.hook("scripts/ui/screens/character/character_screen", function (q) {
    q.onVibeLevelUpSave <- function (_data) {
        local flags = ::Tactical.getEntityByID(_data[0]).getFlags();
        flags.set(FAVOR, _data[1]);
        flags.set(UPS, _data[2]);
    }
});

// Levels come faster, so 15 costs and scares enemies as 11 did
local function getOldLevel(_level) {
    local last = ::Const.XP.MaxLevelWithPerkpoints;
    return _level > last ? _level - last + 11 : 1 + (_level - 1) * 10.0 / (last - 1);
}
// The game and most mods count veteran levels from 11, Hardened from the last one with a perk
local VETERAN_AFTER = ::Hooks.hasMod("mod_hardened") ? ::Const.XP.MaxLevelWithPerkpoints : 11;
local function getWageMult(_level) {
    local old = getOldLevel(_level);
    return ::Math.pow(1.1, ::Math.minf(old, 11) - ::Math.min(_level, VETERAN_AFTER))
        * ::Math.pow(1.03, ::Math.maxf(0, old - 11) - ::Math.max(0, _level - VETERAN_AFTER));
}

mod.hook("scripts/entity/tactical/player", function (q) {
    q.addXP = @(__original) function (_xp, _scale = true) {
        __original(_xp * XP_MULT, _scale);
    }
    q.getDailyCost = @(__original) function () {
        // It rounds the result, so not after
        local p = m.CurrentProperties, mult = p.DailyWageMult;
        p.DailyWageMult = mult * getWageMult(getLevel());
        local ret = __original();
        p.DailyWageMult = mult;
        return ret;
    }
    q.MV_getStrengthRaw = @(__original) function () {
        // Formulas differ: Hardened's grows by 20% a level up to the last one with a perk
        local level = m.Level, last = ::Const.XP.MaxLevelWithPerkpoints;
        m.Level = getOldLevel(level);
        ::Const.XP.MaxLevelWithPerkpoints = 11;
        local ret = __original();
        m.Level = level;
        ::Const.XP.MaxLevelWithPerkpoints = last;
        return ret;
    }
    // Brothers from before the mod have rolls up to level 11 only, the rest go after them
    q.onDeserialize = @(__original) function (_in) {
        __original(_in);
        if (m.Attributes.len() == 0) return;
        local lacks = ::Const.XP.MaxLevelWithPerkpoints - m.Level + m.LevelUps
            - m.Attributes[0].len();
        if (lacks <= 0) return;
        fillAttributeLevelUpValues(lacks);
        foreach (i, rolls in m.Attributes) {
            m.Attributes[i] = rolls.slice(lacks);
            m.Attributes[i].extend(rolls.slice(0, lacks));
        }
    }
});
