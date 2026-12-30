// Calls it with each percent roll being the given one
::rollingAll <- function (_percent, _func) {
    local rand = ::Math.rand;
    ::Math.rand = function (...) {
        if (vargv.len() == 0) return rand();
        return vargv[0] == 1 && vargv[1] == 100 ? _percent : rand(vargv[0], vargv[1]);
    }
    local ret = _func();
    ::Math.rand = rand;
    return ret;
}

// Whether the actor has the effect once it's added with this roll
::getsEffect <- function (_actor, _name, _percent) {
    local skills = _actor.getSkills();
    ::rollingAll(_percent, @() skills.add(::new("scripts/skills/effects/" + _name + "_effect")));
    skills.update();
    local ret = skills.hasSkill("effects." + _name);
    skills.removeByID("effects." + _name);
    skills.update();
    return ret;
}

// Held and able to break free, once the enemy uses the skill on the bro with this roll
::getsHeld <- function (_enemy, _bro, _script, _effect, _percent) {
    local skill = ::new("scripts/skills/actives/" + _script), skills = _bro.getSkills();
    _enemy.getSkills().add(skill);
    ::rollingAll(_percent, @() skill.onUse(_enemy, _bro.getTile()));
    skills.update();
    local ret = [skills.hasSkill(_effect), skills.hasSkill("actives.break_free")];
    foreach (id in [_effect "actives.break_free"]) skills.removeByID(id);
    skills.update();
    return ret;
}

::survivalTests <- function () {
    test("Resilient resists a third of effects, only ours do", function (t) {
        ::Tales.toughen();
        local bros = t.roster();
        foreach (bro in bros) bro.getSkills().removeByID("perk.hold_out");
        bros[0].getSkills().add(::new("scripts/skills/perks/perk_hold_out"));
        t.state.got <- {};
        yield t.battle({entities = ::Tales.thugs(1), player = ::Tales.scripted([function (t) {
            local bro = t.roster()[0], plain = t.roster()[1], thug = ::Tales.hostiles()[0];
            thug.getSkills().add(::new("scripts/skills/perks/perk_hold_out"));
            local got = t.state.got;
            foreach (name in ["stunned" "dazed" "goblin_poison" "overwhelmed" "sleeping"])
                got[name] <- [::getsEffect(bro, name, 33), ::getsEffect(bro, name, 34),
                              ::getsEffect(plain, name, 33), ::getsEffect(thug, name, 33)];
            local net = @() thug.getItems().getItemAtSlot(::Const.ItemSlot.Offhand);
            foreach (percent in [33 34]) {
                ::Tales.equip(thug, "scripts/items/tools/throwing_net");
                got["net " + percent] <- ::getsHeld(thug, bro, "throw_net", "effects.net", percent);
                got["net left " + percent] <- net() != null;
                got["web " + percent] <- ::getsHeld(thug, bro, "web_skill", "effects.web", percent);
                got["root " + percent]
                    <- ::getsHeld(thug, bro, "root_skill", "effects.rooted", percent);
            }
            got.immune <- bro.getCurrentProperties().IsImmuneToRoot;
            local charm = ::new("scripts/skills/actives/charm_skill");
            got.charm <- ::rollingAll(33, @() charm.onUse(thug, bro.getTile()));
        }], @() null)});
        local effect = [false, true, true, true], free = [false, false], held = [true, true];
        t.eq(t.state.got, {
            stunned = effect, dazed = effect, goblin_poison = effect, overwhelmed = effect
            sleeping = effect,
            ["net 33"] = free, ["net 34"] = held, ["net left 33"] = false, ["net left 34"] = false,
            ["web 33"] = free, ["web 34"] = held, ["root 33"] = free, ["root 34"] = held,
            immune = false, charm = false
        });
    });

    test("Nine Lives raises the chance to survive to 61%, never lowers it", function (t) {
        local chance = function (_skills, _base = 1.0) {
            local bro = ::Tales.hire(), skills = bro.getSkills();
            foreach (id in ["trait.survivor" "trait.arena_veteran" "perk.nine_lives"])
                skills.removeByID(id);
            bro.getBaseProperties().SurviveWithInjuryChanceMult = _base;
            foreach (script in _skills) skills.add(::new("scripts/skills/" + script));
            skills.update();
            return (::Const.Combat.SurviveWithInjuryChance
                * bro.getCurrentProperties().SurviveWithInjuryChanceMult).tointeger();
        }
        local lives = "perks/perk_nine_lives";
        t.eq([chance([]), chance([lives]), chance([lives "traits/survivor_trait"]),
              chance([lives "traits/arena_veteran_trait"]), chance([lives], 0.0)],
            [33, 61, 89, 61, 0]);
    });
}
