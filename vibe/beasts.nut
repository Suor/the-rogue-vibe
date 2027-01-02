local mod = ::Vibe.mh;

// Percents for each of the two stages of a spider's growth
local GROWN_PENETRATION = 5, GROWN_SIZE = 10;

// Hardened makes its own spiders
if (!::Hooks.hasMod("mod_hardened"))
    mod.hook("scripts/entity/tactical/enemies/spider", function (q) {
        q.onInit = @(__original) function () {
            __original();
            // Vanilla's growth by days is back instead of it
            getSkills().removeByID("perk.rf_between_the_ribs");
            if (::Tactical.State.isScenarioMode()) return;

            local day = ::World.getTime().Days, scaling = ::Const.World.Scaling.Beasts;
            local stage = day >= scaling.WebknechtStatIncreaseDay ? 2
                : day >= scaling.WebknechtDamageIncreaseDay ? 1 : 0;
            m.BaseProperties.DamageDirectAdd += stage * GROWN_PENETRATION / 100.0;
            // Spider eggs set the size of hatchlings later
            setSize(m.Size * (1 + stage * GROWN_SIZE / 100.0));
            getSkills().update();
        }
    });
