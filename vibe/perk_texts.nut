local positive = @(_text) ::MSU.Text.colorPositive(_text);
local Type = ::UPD.EffectType;

local texts = {};
texts["perk.mastery.axe"] <- {
    Fluff = "Master combat with axes and disable enemy armaments."
    Requirement = "Axe"
    Effects = [
        {Type = Type.Passive, Description = [
            "Skills build up " + positive("25%") + " less [Fatigue|Concept.Fatigue].",
            "[$ $|Skill+round_swing] gains " + positive("+5%") + " chance to hit.",
            "[$ $|Skill+split_shield] inflicts " + positive("50%") + " more damage to shields.",
            "The [$ $|Item+longaxe] and [$ $|Item+rf_poleaxe] no longer have a penalty for "
            + "attacking targets directly adjacent."
        ]},
        {Type = Type.Active, Description = [
            "Unlocks the [$ $|Skill+rf_bearded_blade_skill] skill which allows you to disarm your "
            + "opponents during an attack or when they miss attacks against you."
        ]}
    ]
};
texts["perk.rf_bolster"] <- {
    Fluff = "Your battle brothers feel confident when you\'re there backing them up!"
    Requirement = "Polearm"
    Effects = [{Type = Type.Passive, Description = [
        "While not [engaged in melee|Concept.ZoneOfControl], whenever you attack, hit or miss, "
        + "trigger a Positive [Morale Check|Concept.Morale] for adjacent members of your company "
        + "who are not [fleeing|Concept.Morale]."
    ]}]
};
texts["perk.rf_ghostlike"] <- {
    Fluff = "Blink and you\'ll miss me."
    Requirement = "Total armor weight up to 20"
    Effects = [{Type = Type.Passive, Description = [
        "When the number of adjacent allies is greater than or equal to the number of adjacent "
        + "enemies, you may ignore [Zone of Control|Concept.ZoneOfControl] for your next "
        + "movement action.",
        "When wielding a one-handed melee weapon and ending your movement next to a "
        + "[surrounded|Concept.Surrounding] enemy, the next attack against that enemy deals "
        + positive("25%") + " more damage and " + positive("+20%") + " damage ignoring armor. "
        + "This bonus expires upon taking any action other than an attack."
    ]}]
};
texts["perk.rf_king_of_all_weapons"] <- {
    Fluff = "One King to rule them all!"
    Requirement = "Piercing Attack with Spear"
    Effects = [{Type = Type.Passive, Description = [
        "Attacks have a chance equal to your current [Melee Skill|Concept.MeleeSkill] minus "
        + positive("50") + " to target the body part with the lower armor."
    ]}]
};
texts["perk.rf_phalanx"] <- {
    Fluff = "Learn the ancient art of fighting in a formation."
    Requirement = "Two-Handed Weapon with Piercing Attack, or Shield"
    Effects = [{Type = Type.Passive, Description = [
        "Ignore the defense malus from being [surrounded|Concept.Surrounding] by as many enemies "
        + "as you have adjacent allies wielding a two-handed weapon with a piercing attack or a "
        + "shield. This includes enemies with the [$ $|Perk+perk_backstabber] perk.",
        "Does not work with bucklers."
    ]}]
};
texts["perk.shield_expert"] <- {
    Fluff = "Learn to better deflect hits to the side instead of blocking them head on."
    Requirement = "Shield"
    Effects = [
        {Type = Type.Passive, Description = [
            "The shield defense bonus is increased by " + positive("25%") + ". This also applies "
            + "to the additional defense bonus of the [$ $|Skill+shieldwall] skill.",
            "Shield damage received is reduced by " + positive("50%") + ".",
            "Missed attacks against you no longer increase your [Fatigue|Concept.Fatigue]."
        ]},
        {Type = Type.Active, Description = [
            "Unlocks the [$ $|Skill+rf_cover_ally_skill] skill which allows you to target an ally "
            + "to allow them to move 1 tile ignoring [Zone of Control|Concept.ZoneOfControl] on "
            + "their [turn|Concept.Turn] while improving their position in the turn order in the "
            + "next [round|Concept.Round]."
        ]}
    ]
};

// Hardened's perks work its own way, its texts only lose the lines on reach
local hasHardened = ::Hooks.hasMod("mod_hardened");
if (hasHardened) texts = {};

// MSU encodes the links of parsed texts, each char is its three-digit code
local function encode(_link) {
    local res = "";
    foreach (char in _link) res += format("%03d", char);
    return res;
}
local gone = [encode("Concept.Reach"), encode("rf_hook_shield")];
// The free attack of Spear Mastery
local goneSpear = [encode("Concept.ActionPoints")];

local bullet = "•";
local isBullet = @(_line) _line.find(bullet) == 0;

local function getLines(_text) {
    local lines = [], start = 0, end;
    while ((end = _text.find("\n", start)) != null) {
        lines.push(_text.slice(start, end));
        start = end + 1;
    }
    lines.push(_text.slice(start));
    return lines;
}

// Drops the effects with these links, and a header left without effects
local function clean(_text, _links) {
    local isGone = @(_line) isBullet(_line)
        && _links.filter(@(_, link) _line.find(link) != null).len() > 0;
    local lines = getLines(_text), kept = [];
    foreach (i, line in lines) {
        if (!isGone(line)) {
            kept.push(line);
            continue;
        }
        local isLast = i + 1 == lines.len() || !isBullet(lines[i + 1]);
        if (isLast && !isBullet(kept.top())) {
            kept.pop();
            if (kept.len() > 0 && kept.top() == "") kept.pop();
        }
    }
    return ::std.Str.join("\n", kept);
}

local replaced = {};
foreach (id, perk in ::Const.Perks.LookupMap) {
    local text = id in texts
        ? ::Reforged.Mod.Tooltips.parseString(::UPD.getDescription(texts[id]))
        : clean(perk.Tooltip, gone);
    if (id == "perk.mastery.spear" && !hasHardened) text = clean(text, goneSpear);
    if (text == perk.Tooltip) continue;
    replaced[perk.Tooltip] <- text;
    perk.Tooltip = text;
}
// Perk skills take their descriptions from here
foreach (key, text in ::Const.Strings.PerkDescription)
    if (text in replaced) ::Const.Strings.PerkDescription[key] = replaced[text];

local function addEffect(_id, _key, _text) {
    local perk = ::Const.Perks.LookupMap[_id];
    perk.Tooltip = ::Const.Strings.PerkDescription[_key] = ::std.Str.join("\n",
        [strip(perk.Tooltip), bullet + " " + ::Reforged.Mod.Tooltips.parseString(_text)]);
}
addEffect("perk.reach_advantage", "ReachAdvantage", "A blow stopped by a shield counts as a hit.");
if (hasHardened) addEffect("perk.mastery.spear", "SpecSpear",
    "Spear attacks have " + positive("+10%") + " chance to hit.");
