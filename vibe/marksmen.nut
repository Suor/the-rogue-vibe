// Archers and throwers. Ideas and numbers are of Tweaks and Fixes: tnf_betterEagleEyes,
// tnf_trueNightOwl, tnf_ammoThrowSpear, tnf_triesBowyer
local mod = ::Vibe.mh;

// These register no mod, only their files tell they are installed. They do their part themselves
local preloads = ::IO.enumerateFiles("scripts/!mods_preload/");
local hasOriginal = @(_name) preloads.find("scripts/!mods_preload/" + _name) != null;

local eagle = "scripts/skills/traits/eagle_eyes_trait";
if (!hasOriginal("tnf_betterEagleEyes")) mod.hook(eagle, function (q) {
    q.onUpdate = @(__original) function (_properties) {
        __original(_properties);
        _properties.HitChanceAdditionalWithEachTile += 1;
        _properties.RangedAttackBlockedChanceMult *= 0.83;
    }
    q.getTooltip = @(__original) function () {
        local tooltip = __original();
        tooltip.push({
            id = 11, type = "text", icon = "ui/icons/hitchance.png"
            text = ::std.Text.positive("+1%") + " chance to hit per tile of distance"
        });
        tooltip.push({
            id = 12, type = "text", icon = "ui/icons/ranged_skill.png"
            text = ::std.Text.positive("17%") + " less likely to hit an obstacle in the way"
        });
        return tooltip;
    }
});

if (!hasOriginal("tnf_trueNightOwl")) {
    mod.hook("scripts/skills/traits/night_owl_trait", function (q) {
        q.getTooltip = @(__original) function () {
            local tooltip = __original();
            tooltip.push({
                id = 11, type = "text", icon = "ui/icons/ranged_skill.png"
                text = "Halves the nighttime penalties to ranged attacks and Ranged Defense"
            });
            return tooltip;
        }
    });
    mod.hook("scripts/skills/special/night_effect", function (q) {
        q.m.Vibe_IsOwl <- false;
        q.onAdded = @(__original) function () {
            __original();
            m.Vibe_IsOwl = getContainer().hasSkill("trait.night_owl");
            // Reforged's penalty in place of the one to Ranged Skill
            if (m.Vibe_IsOwl && "HitChancePerTile" in m) m.HitChancePerTile /= 2;
        }
        q.onUpdate = @(__original) function (_properties) {
            local skill = _properties.RangedSkillMult, defense = _properties.RangedDefenseMult;
            __original(_properties);
            if (!m.Vibe_IsOwl) return;
            _properties.RangedSkillMult = (skill + _properties.RangedSkillMult) / 2;
            _properties.RangedDefenseMult = (defense + _properties.RangedDefenseMult) / 2;
        }
        q.getTooltip = @(__original) function () {
            local tooltip = __original();
            if (m.Vibe_IsOwl) foreach (line in tooltip)
                if ("text" in line) line.text = ::std.Str.replace(line.text, "-30%", "-15%");
            return tooltip;
        }
    });
}

if (!hasOriginal("tnf_ammoThrowSpear")) {
    mod.hook("scripts/items/weapons/throwing_spear", function (q) {
        q.m.Vibe_Icons <- null;
        q.create = @(__original) function () {
            __original();
            m.Value = 400;
            m.Ammo = m.AmmoMax = 1;
            m.AmmoCost = 6;
            m.ItemType = m.ItemType | ::Const.Items.ItemType.Ammo;
            m.Vibe_Icons = [m.IconLarge, m.Icon];
        }
        // As a bundle of javelins
        q.isAmountShown = @() @() true;
        q.getAmountString = @() @() m.Ammo + "/" + m.AmmoMax;
        q.setAmmo = @(__original) function (_ammo) {
            __original(_ammo);
            local has = m.Ammo > 0;
            m.IconLarge = has ? m.Vibe_Icons[0] : "weapons/ranged/javelins_01_bag.png";
            m.Icon = has ? m.Vibe_Icons[1] : "weapons/ranged/javelins_01_bag_70x70.png";
            m.ShowArmamentIcon = has;
            updateAppearance();
        }
        q.onDeserialize = @(__original) function (_in) {
            __original(_in);
            setAmmo(1);  // those saved without the mod have none
        }
        // Known by its id and icon, its text may be translated
        q.getTooltip = @(__original) @() __original().filter(@(_, line) !(line.id == 4
            && "icon" in line && line.icon == "ui/icons/special.png"));
    });
    mod.hook("scripts/skills/actives/throw_spear_skill", function (q) {
        q.isUsable = @(__original) @() getAmmo() > 0 && __original();
        // The game takes the spear off, ours goes back to the hand. An enemy would hold on to it
        q.onUse = @(__original) function (_user, _targetTile) {
            if (_user.getFaction() != ::Const.Faction.Player)
                return __original(_user, _targetTile);
            local items = _user.getItems(), spear = items.getItemAtSlot(::Const.ItemSlot.Mainhand);
            consumeAmmo();
            local ret = __original(_user, _targetTile);
            items.equip(spear);
            return ret;
        }
    });
}

// A bowyer tries again until he makes a masterwork, each one makes his own
local bowyer = "scripts/events/events/bowyer_crafts_masterwork_event";
if (!hasOriginal("tnf_triesBowyer")) mod.hook(bowyer, function (q) {
    // Of the original mod, so campaigns begun with it remember their masters
    local Key = "tnf_masterwork";

    q.create = @(__original) function () {
        __original();
        m.Cooldown = 45.0 * ::World.getTime().SecondsPerDay;
        foreach (screen in m.Screens) if (screen.ID == "B") {
            local start = screen.start;
            screen.start = function (_event) {
                start(_event);
                _event.m.Bowyer.getFlags().add(Key);
            }
        }
    }
    q.onUpdateScore = @(__original) function () {
        __original();
        if (m.Score == 0) return;
        local bros = ::World.getPlayerRoster().getAll().filter(@(_, bro) bro.getLevel() >= 6
            && bro.getBackground().getID() == "background.bowyer" && !bro.getFlags().has(Key));
        m.Bowyer = bros.len() ? bros[::Math.rand(0, bros.len() - 1)] : null;
        m.Score = bros.len() * 4;
    }
});
