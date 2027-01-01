local mod = ::Vibe.mh;
local _ = "Rosetta" in getroottable() ? ::Rosetta._ : @(s) s;

::Const.CharacterProperties.IsAffectedByReach = false;

// Perks whose own effect is only about reach. Hardened's ones do other things
local hasHardened = ::Hooks.hasMod("mod_hardened");
local hidden = hasHardened ? {} : {
    "perk.rf_formidable_approach": "perk_rf_formidable_approach"
    "perk.rf_rattle": "perk_rf_rattle"
    "perk.rf_sweeping_strikes": "perk_rf_sweeping_strikes"
    "perk.rf_whirling_death": "perk_rf_whirling_death"
};

foreach (id, script in hidden) {
    mod.hook("scripts/skills/perks/" + script, function (q) {
        q.onAdded = @(__original) function () {
            __original();
            // Players' ones are refunded on load
            if (!::MSU.isKindOf(getContainer().getActor(), "player")) removeSelf();
        }
    });
}

// Reforged fills the groups after hooks
::Vibe.hideReachPerks <- function () {
    foreach (id, _ in hidden)
        foreach (group in ::DynamicPerks.PerkGroups.LookupMap)
            if (group.hasPerk(id)) group.removePerk(id);
    // Vanilla's one, not about reach despite the name, in place of Sweeping Strikes
    if (!hasHardened) ::DynamicPerks.PerkGroups.findById("pg.rf_power")
        .addPerk("perk.reach_advantage", 5);
}

// Trees are saved perk by perk, those from before Reach Advantage came back lack it
local function completePower(_tree) {
    foreach (row in ::DynamicPerks.PerkGroups.findById("pg.rf_power").getTree())
        foreach (id in row) if (id != "perk.reach_advantage" && !_tree.hasPerk(id)) return;
    if (!_tree.hasPerk("perk.reach_advantage")) _tree.addPerk("perk.reach_advantage", 5);
}

mod.hook("scripts/entity/tactical/player", function (q) {
    q.onDeserialize = @(__original) function (_in) {
        __original(_in);
        foreach (id, _ in hidden) {
            if (getPerkTree().hasPerk(id)) getPerkTree().removePerk(id);

            local perk = getSkills().getSkillByID(id);
            if (perk == null) continue;
            if (perk.isRefundable()) {
                m.PerkPoints++;
                m.PerkPointsSpent--;
                setPerkTier(getPerkTier() - 1);
            }
            getSkills().removeByID(id);
        }
        if (!hasHardened) completePower(getPerkTree());
    }
});

mod.hook("scripts/skills/perks/perk_rf_bolster", function (q) {
    q.m.RequiredWeaponReach = null;
    q.m.RequiredWeaponType = ::Const.Items.WeaponType.Polearm;
});
// Hardened's Ghostlike has no reach
if (!hasHardened) mod.hook("scripts/skills/perks/perk_rf_ghostlike", function (q) {
    q.isDamageEnabled = @() function () {
        if (!hasValidStaminaModifier()) return false;
        local weapon = getContainer().getActor().getMainhandItem();
        return weapon == null || weapon.isItemType(::Const.Items.ItemType.MeleeWeapon)
            && weapon.isItemType(::Const.Items.ItemType.OneHanded);
    }
});

// Reforged weakened it since a net also halves reach
mod.hook("scripts/skills/effects/net_effect", function (q) {
    q.m.MeleeDefenseMult = 0.55;
});

if (!hasHardened) {
    // Reforged lowered these for the long reach they have
    local Actor = ::Const.Tactical.Actor;
    foreach (name in ["Lindwurm" "Unhold" "UnholdBog" "UnholdFrost"]) Actor[name].MeleeDefense = 10;
    foreach (name in ["Lindwurm" "UnholdFrost"]) Actor[name].MeleeSkill = 75;
    foreach (name in ["Thrall" "Warrior" "Huskarl" "Hero" "Shaman"]) {
        Actor["RF_Draugr" + name].MeleeSkill += 5;
        Actor["RF_Draugr" + name].MeleeDefense += 5;
    }

    // Reforged gives less reach for a part of the damage penalty
    mod.hook("scripts/skills/traits/tiny_trait", function (q) {
        q.onUpdate = @(__original) function (_properties) {
            local mult = _properties.MeleeDamageMult;
            __original(_properties);
            _properties.MeleeDamageMult = mult * 0.85;
        }
        q.getTooltip = @(__original) function () {
            local ret = __original();
            foreach (entry in ret)
                if (entry.id == 12) entry.text = ::MSU.String.replace(entry.text, "10%", "15%");
            return ret;
        }
    });
}

mod.hook("scripts/skills/special/rf_polearm_adjacency", function (q) {
    q.getTooltip = @(__original) function () {
        local ret = __original();
        local reach = ::Reforged.Mod.Tooltips.parseString(
            _(" with lower [Reach|Concept.Reach] than you"));
        foreach (entry in ret)
            if (entry.id == 10) entry.text = ::MSU.String.replace(entry.text, reach, "");
        return ret;
    }
    // Reforged counts only enemies with lower reach
    q.getModifierForSkill = @() function (_skill) {
        local user = getContainer().getActor();
        if (!isEnabledForSkill(_skill) || !user.isPlacedOnMap()) return 0;

        local allies = 0, enemies = 0;
        foreach (other in ::Tactical.Entities.getAdjacentActors(user.getTile())) {
            if (::Math.abs(other.getTile().Level - user.getTile().Level) > 1) continue;
            if (other.isAlliedWith(user)) allies++;
            else enemies++;
        }
        return m.MeleeSkillModifierPerAlly * ::Math.max(0, allies - m.NumAlliesToIgnore)
            + m.MeleeSkillModifierPerEnemy * ::Math.max(0, enemies - m.NumEnemiesToIgnore);
    }
});

// An empty span keeps the vision on the right
::Reforged.TacticalTooltip.getReachElement = @(_actor) "<span></span>";

mod.hook("scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar", function (q) {
    q.convertEntityToUIData = @(__original) function (_entity, isLastEntity = false) {
        local ret = __original(_entity, isLastEntity);
        ret.morale = _entity.getMoraleState();
        ret.moraleMax = ::Const.MoraleState.COUNT - 1;
        ret.moraleLabel = ::Const.MoraleStateName[_entity.getMoraleState()];
        return ret;
    }
});
