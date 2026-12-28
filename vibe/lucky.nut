local mod = ::Vibe.mh;
local _ = "Rosetta" in getroottable() ? ::Rosetta._ : @(s) s;

// Percents
local SURVIVE = 25;
local LOOT = 25;
local FIND = 25;
local REROLL = 33;

local function isLucky(_actor) {
    return !::std.Util.isNull(_actor) && _actor.getSkills().hasSkill("trait.lucky");
}

mod.hook("scripts/skills/traits/lucky_trait", function (q) {
    q.getTooltip = @(__original) function () {
        local ret = __original();
        ret.push({
            id = 10
            type = "text"
            icon = "ui/icons/special.png"
            text = "Better chances here and there"
        });
        return ret;
    }
});

local roll = @(_chance) ::Math.rand(1, 100) <= _chance;

// The one going on. Reforged hides the killer from the loot functions
local kill = null;
mod.hook("scripts/entity/tactical/actor", function (q) {
    q.kill = @(__original) function (_killer = null, _skill = null,
            _fatalityType = ::Const.FatalityType.None, _silent = false) {
        local outer = kill, current = kill = {
            frame = ::Time.getFrame()
            lucky = isLucky(_killer) ? _killer : null
            extraLoot = null
            log = []
        };
        __original(_killer, _skill, _fatalityType, _silent);
        kill = outer;
        // After the line about the kill itself
        foreach (line in current.log) ::Tactical.EventLog.log(line);
    }
});

mod.hook("scripts/entity/tactical/player", function (q) {
    // A roll of its own: stacks with anything and never makes a bro immortal
    q.isReallyKilled = @(__original) function (_fatalityType) {
        local props = m.CurrentProperties, mult = props.SurviveWithInjuryChanceMult;
        local usual = ::Const.Combat.SurviveWithInjuryChance, chance = usual * mult;
        if (chance <= 0 || chance >= 100 || !isLucky(this) || !roll(SURVIVE))
            return __original(_fatalityType);

        props.SurviveWithInjuryChanceMult = 101.0 / usual;
        local ret = __original(_fatalityType);
        props.SurviveWithInjuryChanceMult = mult;
        if (!ret && kill != null)
            kill.log.push("Lucky! " + ::Const.UI.getColorizedEntityName(this) + " cheats death");
        return ret;
    }
});

mod.hook("scripts/states/world/asset_manager", function (q) {
    q.getExtraLootChance = @(__original) function () {
        if (kill == null || kill.frame != ::Time.getFrame() || kill.lucky == null)
            return __original();
        // One luck for all parts of the loot, Reforged rolls its own additions separately
        if (kill.extraLoot == null) {
            kill.extraLoot = roll(LOOT);
            if (kill.extraLoot)
                kill.log.push("Lucky! " + ::Const.UI.getColorizedEntityName(kill.lucky)
                    + " gets extra loot");
        }
        if (!kill.extraLoot) return __original();
        return 100;
    }
});

local junk = [
    "supplies/money_item" "supplies/money_item" "supplies/money_item"
    "supplies/bread_item" "supplies/strange_meat_item" "supplies/roots_and_berries_item"
    "supplies/beer_item" "accessory/bandage_item" "misc/paint_remover_item"
    "weapons/knife" "weapons/wooden_stick" "weapons/wooden_flail" "weapons/lute"
    "helmets/mouth_piece" "helmets/headscarf" "helmets/straw_hat" "helmets/jesters_hat"
    "armor/leather_wraps" "shields/wooden_shield_old"
];
local decent = [
    "loot/signet_ring_item" "loot/bead_necklace_item" "loot/silverware_item"
    "trade/amber_shards_item" "accessory/iron_will_potion_item" "supplies/medicine_item"
];
local treasure = [
    "loot/white_pearls_item" "loot/ancient_gold_coins_item" "loot/golden_chalice_item"
    "loot/gemstones_item" "loot/jeweled_crown_item"
];

local function rollFind() {
    local luck = ::Math.rand(1, 100);
    local pool = luck <= 75 ? junk : luck <= 95 ? decent : treasure;
    local item = ::new("scripts/items/" + pool[::Math.rand(0, pool.len() - 1)]);
    if (item.getID() == "supplies.money") item.setAmount(::Math.rand(3, 40));
    return item;
}

local finds = {}; // Item's instance ID -> who found it, for the loot screen
mod.hook("scripts/states/tactical_state", function (q) {
    q.gatherLoot = @(__original) function () {
        finds.clear();
        local result = ::Tactical.Entities.getCombatResult();
        local results = ::Const.Tactical.CombatResult;
        local isWin = result == results.EnemyDestroyed || result == results.EnemyRetreated;
        local props = m.StrategicProperties;
        if (isWin && !isScenarioMode()
                && (props == null || !props.IsArenaMode && !props.IsLootingProhibited)) {
            foreach (bro in m.CombatResultRoster) {
                // The fallen and the retreated are off the map
                if (!bro.isPlacedOnMap() || !isLucky(bro) || !roll(FIND)) continue;
                local item = rollFind();
                m.CombatResultLoot.add(item);
                finds[item.getInstanceID()] <- bro.getNameOnly();
            }
        }
        __original();
    }
});
mod.hook("scripts/ui/global/data_helper", function (q) {
    q.convertItemToUIData = @(__original) function (_item, _forceSmallIcon, _owner = null) {
        local ret = __original(_item, _forceSmallIcon, _owner);
        if (ret != null && ret.id in finds) ret.vibeLucky <- true;
        return ret;
    }
});
mod.hook("scripts/ui/screens/tooltip/tooltip_events", function (q) {
    q.tactical_queryUIItemTooltipData = @(__original) function (_entityId, _itemId, _itemOwner) {
        local ret = __original(_entityId, _itemId, _itemOwner);
        // The finds are kept into the next battle
        if (ret != null && _itemId in finds && _itemOwner.find("combat-result") != null)
            ret.push({
                id = 100
                type = "text"
                icon = "ui/traits/trait_icon_54.png"
                text = _("Lucky! " + finds[_itemId] + " found this")
            });
        return ret;
    }
});

if (::Hooks.hasMod("backgroundBonuses")) {
    local copy = @(_attributes) _attributes.map(@(values) clone values);
    local function total(_attributes) {
        local sum = 0;
        foreach (values in _attributes) foreach (value in values) sum += value;
        return sum;
    }

    // Gamblers roll a die for their attributes on level up
    mod.hook("scripts/skills/backgrounds/gambler_background", function (q) {
        q.onUpdateLevel = @(__original) function () {
            local actor = getContainer().getActor();
            if (!isLucky(actor) || !roll(REROLL)) return __original();

            local before = copy(actor.m.Attributes);
            __original();
            local first = actor.m.Attributes;
            actor.m.Attributes = before;
            __original();
            if (total(first) > total(actor.m.Attributes)) actor.m.Attributes = first;
        }
    });
}
