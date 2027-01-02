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
        // Not a new shield: making one draws from Math.rand
        local brush = {
            variant = null
            function setVariant(_v) { variant = _v; }
            function updateAppearance() {}
        };
        brush.setdelegate(_shield);
        brush.onPaintInCompanyColors();
        ourVariants[key] <- brush.variant;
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

// A blocked hit wears the shield by what hits: a weapon's weight, damage of a beast. The idea is of
// Passive Shield Damage https://www.nexusmods.com/battlebrothers/mods/746
local MAX_WEAR = 4, WEIGHT_PER_WEAR = 4.0, DAMAGE_PER_WEAR = 20.0;
local AXE_MASTERY_MULT = 1.5;
// Armor damage of a bow, a crossbow or a throwing weapon to wear 2
local STRONG_SHOT = 33;

// More is for Split Shield
local toWear = @(_value) ::Math.max(1, ::Math.min(MAX_WEAR, ::Math.round(_value)));

// Shield Expert halves it later, in applyShieldDamage()
local function getWear(_user, _target, _skill) {
    local weapon = _skill.m.IsWeaponSkill ? _user.getMainhandItem() : null;
    if (weapon == null) {
        local p = _user.getSkills().buildPropertiesForUse(_skill, _target);
        return toWear((p.DamageRegularMin + p.DamageRegularMax) / 2 / DAMAGE_PER_WEAR);
    }
    if (weapon.isItemType(::Const.Items.ItemType.RangedWeapon)) {
        local damage = (weapon.m.RegularDamage + weapon.m.RegularDamageMax) / 2.0;
        return (weapon.isWeaponType(::Const.Items.WeaponType.Bow)
            || weapon.isWeaponType(::Const.Items.WeaponType.Crossbow)
            || weapon.isWeaponType(::Const.Items.WeaponType.Throwing))
            && damage * weapon.m.ArmorDamageMult >= STRONG_SHOT ? 2 : 1;
    }

    local wear = toWear(-weapon.m.StaminaModifier / WEIGHT_PER_WEAR);
    return weapon.isWeaponType(::Const.Items.WeaponType.Axe)
        && _user.getCurrentProperties().IsSpecializedInAxes
        ? ::Math.ceil(wear * AXE_MASTERY_MULT) : wear;
}

// Replaces the original as it logs 1 damage always
mod.hook("scripts/skills/skill", function (q) {
    q.onShieldHit = @() function (_info) {
        local shield = _info.Shield, user = _info.User, target = _info.TargetEntity;
        local sounds = _info.Skill.m.SoundOnHitShield;
        if (sounds.len() != 0)
            ::Sound.play(sounds[::Math.rand(0, sounds.len() - 1)],
                ::Const.Sound.Volume.Skill * m.SoundVolume, user.getPos());

        local before = shield.getCondition();
        shield.applyShieldDamage(getWear(user, target, _info.Skill), sounds.len() == 0);
        local worn = before - shield.getCondition(), isDestroyed = shield.getCondition() == 0;

        if (!user.isHiddenToPlayer()) {
            local who = ::Const.UI.getColorizedEntityName(user);
            local whose = ::Const.UI.getColorizedEntityName(target);
            if (isDestroyed)
                ::Tactical.EventLog.logEx(who + " has destroyed " + whose + "'s shield");
            else ::Tactical.EventLog.logEx(
                who + " has hit " + whose + "'s shield for " + worn + " damage");
        }
        if (!isDestroyed && !::Tactical.getNavigator().isTravelling(target))
            ::Tactical.getShaker().shake(target, user.getTile(), 2,
                ::Const.Combat.ShakeEffectSplitShieldColor,
                ::Const.Combat.ShakeEffectSplitShieldHighlight,
                ::Const.Combat.ShakeEffectSplitShieldFactor, 1.0, ["shield_icon"], 1.0);

        target.getItems().onShieldHit(user, this);

        local reach = user.getSkills().getSkillByID("perk.reach_advantage");
        if (reach != null) reach.onTargetHit(_info.Skill, target, ::Const.BodyPart.Body, 0, 0);
    }
});
