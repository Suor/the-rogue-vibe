// Resilient resists effects, Nine Lives gives a better chance to survive being struck down,
// nobody swallows or drags an indomitable one. Ideas and numbers are of Tweaks and Fixes:
// tnf_resistFXResilient, tnf_survivorNineLives, tnf_noSwallowIndomitable
local mod = ::Vibe.mh;
local _ = "Rosetta" in getroottable() ? ::Rosetta._ : @(s) s;

// Percents
local RESIST = 33;
local SURVIVE = 61;

// The original mod, if still installed, does its part itself
local hasResist = !::Hooks.hasMod("tnf_resistFXResilient");
local hasSurvive = !::Hooks.hasMod("tnf_survivorNineLives");
local hasHold = !::Hooks.hasMod("tnf_noSwallowIndomitable");

// By faction, as autopilot takes control from the player
local function resists(_actor) {
    if (!::Tactical.isActive() || _actor.getFaction() != ::Const.Faction.Player
        || !_actor.getSkills().hasSkill("perk.hold_out")
        || ::Math.rand(1, 100) > RESIST) return false;
    ::Tactical.EventLog.log(::Const.UI.getColorizedEntityName(_actor) + " resisted the effect!");
    return true;
}

if (hasResist) {
    foreach (name in ["acid" "bleeding" "chilled" "dazed" "disarmed" "distracted" "goblin_poison"
                      "hex_slave" "holy_water" "horrified" "insect_swarm" "lindwurm_acid"
                      "overwhelmed" "shellshocked" "sleeping" "spider_poison" "staggered"
                      "stunned"]) {
        mod.hook("scripts/skills/effects/" + name + "_effect", function (q) {
            q.onAdded = @(__original) function () {
                if (resists(getContainer().getActor())) removeSelf();
                else __original();
            }
        });
    }
    // Strike Down sets its turns next, vanilla takes a weak reference to nothing for a container
    mod.hook("scripts/skills/effects/stunned_effect", function (q) {
        q.setTurns = @(__original) function (_turns) {
            if (!::std.Util.isNull(getContainer())) __original(_turns);
        }
    });

    // Their effects can't be simply removed: these come with a skill to break free or swap factions
    foreach (name in ["charm_skill" "rf_beckon_skill" "kraken_ensnare_skill"]) {
        mod.hook("scripts/skills/actives/" + name, function (q) {
            q.onUse = @(__original) function (_user, _targetTile) {
                return !resists(_targetTile.getEntity()) && __original(_user, _targetTile);
            }
        });
    }
    // An immune target is a miss: the net is spent, the web needs a rest
    foreach (name in ["throw_net" "web_skill"]) {
        mod.hook("scripts/skills/actives/" + name, function (q) {
            q.onUse = @(__original) function (_user, _targetTile) {
                local target = _targetTile.getEntity(), props = target.getCurrentProperties();
                if (props.IsImmuneToRoot || !resists(target))
                    return __original(_user, _targetTile);
                props.IsImmuneToRoot = true;
                local ret = __original(_user, _targetTile);
                props.IsImmuneToRoot = false;
                return ret;
            }
        });
    }
    mod.hook("scripts/skills/actives/root_skill", function (q) {
        q.m.Vibe_FrameUsed <- -1;
        q.onUse = @(__original) function (_user, _targetTile) {
            m.Vibe_FrameUsed = ::Time.getFrame();
            return __original(_user, _targetTile);
        }
        // AI asks it too when choosing a target
        q.isViableTarget = @(__original) function (_user, _target) {
            return __original(_user, _target)
                && !(m.Vibe_FrameUsed == ::Time.getFrame() && resists(_target));
        }
    });
    mod.hook("scripts/skills/actives/rf_schrat_small_root_skill", function (q) {
        q.onUse = @(__original) function (_user, _targetTile) {
            if (!resists(_targetTile.getEntity())) return __original(_user, _targetTile);
            _user.kill(_user, this);  // the sapling is spent anyway
            return true;
        }
    });
}

if (hasSurvive) mod.hook("scripts/skills/perks/perk_nine_lives", function (q) {
    // After traits have set theirs. Zero is for the indebted, they never survive
    q.onAfterUpdate = @(__original) function (_properties) {
        __original(_properties);
        local mult = _properties.SurviveWithInjuryChanceMult;
        local ours = (SURVIVE + 0.5) / ::Const.Combat.SurviveWithInjuryChance;
        if (mult > 0 && mult < ours) _properties.SurviveWithInjuryChanceMult = ours;
    }
});

if (hasHold) {
    mod.hook("scripts/skills/actives/swallow_whole_skill", function (q) {
        q.onVerifyTarget = @(__original) @(_originTile, _targetTile)
            __original(_originTile, _targetTile) && !_targetTile.getEntity()
                .getCurrentProperties().IsImmuneToKnockBackAndGrab;
    });
    // Indomitable ends as the turn starts, its immunity is still here
    mod.hook("scripts/skills/actives/kraken_move_ensnared_skill", function (q) {
        q.onTurnStart = @(__original) function () {
            __original();
            local props = getContainer().getActor().getCurrentProperties();
            if (props.IsImmuneToKnockBackAndGrab) m.IsSpent = true;
        }
    });
    foreach (script in ["actives/indomitable" "effects/indomitable_effect"]) {
        mod.hook("scripts/skills/" + script, function (q) {
            q.getTooltip = @(__original) function () {
                local tooltip = __original();
                tooltip.push({
                    id = 6, type = "text", icon = "ui/icons/special.png"
                    text = "Immune to being swallowed whole or dragged by a Kraken"
                });
                return tooltip;
            }
        });
    }
}

// To the texts of vanilla a paragraph is added, to a list of effects one more
local function addToPerk(_id, _key, _plain, _linked) {
    local perk = ::Const.Perks.LookupMap[_id], text = strip(perk.Tooltip);
    local line = ::Hooks.hasMod("mod_reforged")
        ? ::Reforged.Mod.Tooltips.parseString(_linked) : _(_plain);
    text += (text.find("• ") == null ? "\n\n" : "\n• ") + line;
    perk.Tooltip = ::Const.Strings.PerkDescription[_key] = text;
}

::Vibe.describeSurvival <- function () {
    local good = @(_percent) ::std.Text.positive(_percent + "%");
    if (hasResist) addToPerk("perk.hold_out", "HoldOut",
        "Gives a " + good(RESIST) + " chance to resist a negative status effect altogether, "
        + "including being netted, webbed or rooted.",
        "Have a " + good(RESIST) + " chance to resist a negative "
        + "[status effect|Concept.StatusEffect] altogether, including [$ $|Skill+net_effect], "
        + "[$ $|Skill+web_effect] and [$ $|Skill+rooted_effect].");
    if (hasSurvive) addToPerk("perk.nine_lives", "NineLives",
        "When struck down, the chance to survive with a permanent injury is at least "
        + good(SURVIVE) + ", unless killed by a fatality.",
        "When struck down, the chance to survive with a "
        + "[permanent injury|Concept.InjuryPermanent] is at least " + good(SURVIVE)
        + ", unless killed by a fatality.");
    if (hasHold) addToPerk("perk.indomitable", "Indomitable",
        "Also grants immunity to being swallowed whole or dragged by a Kraken.",
        "Also grants immunity to being swallowed whole or dragged by a Kraken.");
}
