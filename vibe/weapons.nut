// Swords and spears are as precise as in vanilla. Reforged halved that for their longer reach,
// which is off here, and Hardened gives them a bonus for the reach alone
local mod = ::Vibe.mh;
local hasHardened = ::Hooks.hasMod("mod_hardened");

local bonuses = hasHardened ? {slash = 10, thrust = 10}
    : {slash = 10, gash_skill = 10, thrust = 20};
foreach (name, value in bonuses) {
    local bonus = value;
    mod.hook("scripts/skills/actives/" + name, function (q) {
        q.getHitChanceModifier = @() @() bonus;
        // Reforged before 0.10
        q.create = @(__original) function () {
            __original();
            if ("MeleeSkillAdd" in m) m.MeleeSkillAdd = bonus;
        }
    });
}

local spear = "scripts/skills/perks/perk_mastery_spear";
if (hasHardened) {
    local MASTERY = 10;
    local isSpear = function (_skill) {
        if (!_skill.isAttack() || _skill.isRanged()) return false;
        local weapon = _skill.getItem();
        return !::std.Util.isNull(weapon) && ::std.Util.isKindOf(weapon, "weapon")
            && weapon.isWeaponType(::Const.Items.WeaponType.Spear);
    }
    mod.hook(spear, function (q) {
        q.onAnySkillUsed = @(__original) function (_skill, _targetEntity, _properties) {
            __original(_skill, _targetEntity, _properties);
            if (isSpear(_skill)) _properties.MeleeSkill += MASTERY;
        }
        q.onGetHitFactors = @(__original) function (_skill, _targetTile, _tooltip) {
            __original(_skill, _targetTile, _tooltip);
            if (isSpear(_skill)) _tooltip.push({
                icon = "ui/tooltips/positive.png"
                text = ::std.Text.positive(MASTERY + "%") + " " + getName()
            });
        }
    });
} else {
    mod.hook(spear, function (q) {
        // Reforged gives a free attack each turn, too much with the precision back
        q.onTurnStart = @(__original) function () {
            __original();
            m.IsSpent = true;
        }
    });
    // Pays off for a skilled bro only, to others a spear is a simple weapon
    mod.hook("scripts/skills/perks/perk_rf_king_of_all_weapons", function (q) {
        q.getChance = @() function () {
            local skill = getContainer().getActor().getCurrentProperties().getMeleeSkill();
            return ::Math.max(0, skill - 50);
        }
    });
}
