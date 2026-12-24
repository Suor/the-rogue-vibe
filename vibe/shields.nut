local mod = ::Vibe.mh, vanilla = ::Vibe.Vanilla;

mod.hookTree("scripts/items/shields/shield", function (q) {
    q.create = @(__original) function () {
        __original();
        if (ClassName in vanilla.shields)
            foreach (key, value in vanilla.shields[ClassName]) m[key] = value;
    }
});

mod.hook("scripts/items/shields/shield", function (q) {
    q.RF_getDefenseMult = @() function () {
        return 1.0;
    }
    // Reforged doubles the damage to cancel Shield Expert's halving
    q.applyShieldDamage = @(__original) function (_damage, _playHitSound = true) {
        if (getContainer().getActor().getCurrentProperties().IsSpecializedInShields)
            _damage *= 0.5;
        __original(_damage, _playHitSound);
    }
});

// Reforged's own shield, its condition is on the scale of the doubled ancient ones
mod.hook("scripts/items/shields/rf_draugr/rf_draugr_round_shield", function (q) {
    q.create = @(__original) function () {
        __original();
        m.Condition = m.ConditionMax = 24;
    }
});

// The thresholds are for Reforged's 150 condition, vanilla's is 40
mod.hook("scripts/items/shields/special/craftable_schrat_shield", function (q) {
    q.m.SpawnSaplingConditionThreshold = 30;
    q.m.SpawnSaplingConditionLoss = 15;
});

::Vibe.restoreVanilla("scripts/items/shields/named/named_shield");
mod.hook("scripts/items/shields/named/named_shield", function (q) {
    q.onDeserialize = @(__original) function (_in) {
        local rolledMax = m.ConditionMax;
        __original(_in);
        // Rolls differ by 1.6 times at most, a bigger condition was saved without this mod
        if (m.ConditionMax > rolledMax * 1.7) {
            m.Condition = ::Math.ceil(m.Condition * rolledMax / m.ConditionMax);
            m.ConditionMax = rolledMax;
        }
    }
});

::Vibe.restoreVanilla("scripts/skills/actives/split_shield");
::Vibe.restoreVanilla("scripts/skills/actives/shieldwall");
mod.hook("scripts/skills/actives/throw_spear_skill", function (q) {
    q.m.FatigueDamage = 0;
});
mod.hook("scripts/skills/actives/rf_hook_shield_skill", function (q) {
    q.onAdded = @(__original) function () {
        __original();
        removeSelf();
    }
});
