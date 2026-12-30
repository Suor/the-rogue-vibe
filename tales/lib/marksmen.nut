local percents = @(_values) _values.map(@(v) ::Math.round(v * 100).tointeger());

local plain = function () {
    local bro = ::Tales.hire();
    foreach (skill in clone bro.getSkills().m.Skills)
        if (skill.isType(::Const.SkillType.Trait)) skill.removeSelf();
    bro.getSkills().collectGarbage();
    return bro;
}
local lineOf = @(_skill, _part) _skill.getTooltip()
    .filter(@(_, line) "text" in line && line.text.find(_part) != null).len();

// _night is [Ranged Skill, Ranged Defense, chance per tile] with a night owl and without
::marksmenTests <- function (_night) {
    test("Eagle Eyes hits better from afar and past obstacles", function (t) {
        local get = function (_bro) {
            local props = _bro.getCurrentProperties();
            return [props.HitChanceAdditionalWithEachTile * 100,
                    percents([props.RangedAttackBlockedChanceMult])[0]];
        }
        local bro = plain(), before = get(bro);
        local trait = ::new("scripts/skills/traits/eagle_eyes_trait");
        bro.getSkills().add(trait);
        bro.getSkills().update();
        t.eq([before, get(bro)], [[0.0, 100], [100.0, 83]]);
        t.eq([lineOf(trait, "per tile"), lineOf(trait, "obstacle")], [1, 1]);
    });

    test("Night Owl has half of the night's penalties", function (t) {
        local get = function (_isOwl) {
            local bro = plain(), skills = bro.getSkills();
            if (_isOwl) skills.add(::new("scripts/skills/traits/night_owl_trait"));
            local night = ::new("scripts/skills/special/night_effect");
            skills.add(night);
            skills.update();
            local props = bro.getCurrentProperties();
            local got = percents([props.RangedSkillMult, props.RangedDefenseMult]);
            got.extend([props.HitChanceAdditionalWithEachTile.tointeger(),
                        lineOf(night, "-15%"), lineOf(night, "-30%")]);
            return got;
        }
        t.eq([get(true), get(false)], _night);
        t.eq(lineOf(::new("scripts/skills/traits/night_owl_trait"), "Halves"), 1);
    });

    test("a throwing spear stays in the hand and is refilled, an enemy's is gone", function (t) {
        ::Tales.toughen();
        ::World.Assets.setAmmo(100);
        t.state.got <- {};
        local spear = ::Tales.equip(t.roster()[0], "scripts/items/weapons/throwing_spear");
        t.state.spear <- spear;
        local used = "weapons/ranged/javelins_01_bag_70x70.png";
        local full = "weapons/ranged/throwing_spear_01_70x70.png";
        t.eq([spear.getAmountString(), spear.getIcon(), spear.m.Value], ["1/1", full, 400]);
        t.eq(spear.getTooltip().filter(@(_, l) "icon" in l
            && l.icon == "ui/icons/special.png" && l.id == 4).len(), 0);
        yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
            local bro = t.roster()[0], thug = ::Tales.hostiles()[0], got = t.state.got;
            thug.getBaseProperties().Hitpoints += 500;
            thug.getSkills().update();
            thug.setHitpoints(thug.getHitpointsMax());
            local throwIt = function (_user, _target) {
                local skill = _user.getSkills().getSkillByID("actives.throw_spear");
                skill.onUse(_user, _target.getTile());
                return _user.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
            }
            got.same <- throwIt(bro, thug) == t.state.spear;
            got.ammo <- t.state.spear.getAmmo();
            got.usable <- bro.getSkills().getSkillByID("actives.throw_spear").isUsable();
            ::Tales.equip(thug, "scripts/items/weapons/throwing_spear");
            got.enemy <- throwIt(thug, bro);
        }, @() !::Time.hasEventScheduled(::TimeUnit.Virtual)], @() null)});
        t.eq(t.state.got, {same = true, ammo = 0, usable = false, enemy = null});
        ::World.Assets.refillAmmo();
        t.eq([spear.getAmountString(), spear.getIcon()], ["1/1", full]);
        spear.setAmmo(0);
        t.eq([spear.getAmountString(), spear.getIcon()], ["0/1", used]);
    });

    test("a bowyer tries till he makes a masterwork, then another one does", function (t) {
        local event = ::World.Events.getEvent("event.bowyer_crafts_masterwork");
        ::World.Assets.setMoney(10000);
        local first = ::Tales.hire("bowyer_background");
        first.m.Level = 6;
        local score = function () {
            ::World.Assets.getStash().add(::new("scripts/items/trade/quality_wood_item"));
            event.clear();
            event.onUpdateScore();
            return [event.m.Score, event.m.Bowyer == null ? null : event.m.Bowyer.getID()];
        }
        local craft = function (_screen) {
            score();
            event.onPrepare();
            foreach (screen in event.m.Screens) if (screen.ID == _screen)
                (clone screen).start(event);
        }
        t.eq(event.m.Cooldown / ::World.getTime().SecondsPerDay, 45.0);
        craft("C");
        t.eq(score(), [4, first.getID()]);
        craft("B");
        t.eq(score(), [0, null]);
        local second = ::Tales.hire("bowyer_background");
        second.m.Level = 6;
        t.eq(score(), [4, second.getID()]);
    });
}
