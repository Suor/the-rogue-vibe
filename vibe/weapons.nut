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

    // Half Swording lost its price along with the reach. A greatsword past any armor is enough once
    // a turn
    local PUNCTURE_AP = 2, HALF_SWORD_HIT = -10;
    local isTwoHanded = @(_weapon) _weapon.isItemType(::Const.Items.ItemType.TwoHanded);
    mod.hook("scripts/skills/actives/puncture", function (q) {
        // After the mastery of daggers sets its own cost
        q.onAfterUpdate = @(__original) function (_properties) {
            __original(_properties);
            local weapon = getItem();
            if (!::std.Util.isNull(weapon) && isTwoHanded(weapon)) m.ActionPointCost += PUNCTURE_AP;
        }
    });
    mod.hook("scripts/skills/actives/rf_swordmaster_stance_half_swording_skill", function (q) {
        q.onAnySkillUsed = @(__original) function (_skill, _targetEntity, _properties) {
            __original(_skill, _targetEntity, _properties);
            if (!m.IsOn || !_skill.isAttack()) return;
            local weapon = _skill.getItem();
            if (!::std.Util.isNull(weapon) && ::std.Util.isKindOf(weapon, "weapon")
                && weapon.isWeaponType(::Const.Items.WeaponType.Sword) && !isTwoHanded(weapon))
                _properties.MeleeSkill += HALF_SWORD_HIT;
        }
        q.getTooltip = @(__original) function () {
            local ret = __original();
            ret.push({
                id = 12
                type = "text"
                icon = "ui/icons/action_points.png"
                text = ::Reforged.Mod.Tooltips.parseString("[$ $|Skill+puncture] costs "
                    + ::MSU.Text.colorNegative("+" + PUNCTURE_AP)
                    + " [Action Points|Concept.ActionPoints] with a two-handed sword")
            });
            ret.push({
                id = 13
                type = "text"
                icon = "ui/icons/hitchance.png"
                text = ::MSU.Text.colorNegative(HALF_SWORD_HIT + "%")
                    + " chance to hit with a one-handed sword"
            });
            return ret;
        }
    });
}
