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

local COLORS_RESOLVE = 5;
local COLORS_VALUE = 1.1;

// The variant a paint set gives, by shield and banner
local ourVariants = {};
local function inOurColors(_shield) {
    // a scenario battle has no company
    if (!("onPaintInCompanyColors" in _shield) || !("Assets" in ::World)
        || ::World.Assets == null) return false;
    local key = _shield.ClassName + ":" + ::World.Assets.getBannerID();
    if (!(key in ourVariants)) {
        local painted = ::new(::IO.scriptFilenameByHash(_shield.ClassNameHash));
        painted.onPaintInCompanyColors();
        ourVariants[key] <- painted.m.Variant;
    }
    return _shield.m.Variant == ourVariants[key];
}

mod.hook("scripts/items/shields/shield", function (q) {
    q.onUpdateProperties = @(__original) function (_properties) {
        __original(_properties);
        if (inOurColors(this)) _properties.Bravery += COLORS_RESOLVE;
    }
    q.getValue = @(__original) function () {
        local value = __original();
        return inOurColors(this) ? ::Math.round(value * COLORS_VALUE) : value;
    }
    q.getTooltip = @(__original) function () {
        local ret = __original();
        if (inOurColors(this)) ret.push({
            id = 10
            type = "text"
            icon = "ui/icons/bravery.png"
            text = ::MSU.Text.colorPositive("+" + COLORS_RESOLVE)
                + " Resolve for the company colors"
        });
        return ret;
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

// Camps and Artifacts' shields: vanilla condition and the one it gives them under Reforged
local artifacts = {
    artifact_golden_round_shield = [50, 300]
    artifact_orc_heavy_shield = [72, 300]
    artifact_schract_shield = [48, 180]
    artifact_sipar_shield = [60, 300]
}
mod.hookTree("scripts/items/shields/shield", function (q) {
    q.create = @(__original) function () {
        __original();
        if (!(ClassName in artifacts)) return;
        local row = artifacts[ClassName];
        // A roll doubles it at most, 3.6.2 and older leave it vanilla
        if (m.ConditionMax <= row[0] * 2) return;
        m.Condition = m.ConditionMax = ::Math.round(m.ConditionMax * row[0] / row[1]) * 1.0;
    }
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
