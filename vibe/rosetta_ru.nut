local rosetta = {
    mod = {id = ::Vibe.ID, version = ::Vibe.Version}
    author = "hackflow"
    lang = "ru"
    min_rosetta = "0.6.0"
}

if (!("Rosetta" in getroottable())) return;
if ("checkVersion" in ::Rosetta) { if (!::Rosetta.checkVersion(rosetta)) return }
else if (::Hooks.SQClass.ModVersion(::Rosetta.Version) < ::Hooks.SQClass.ModVersion(rosetta.min_rosetta)) return;

local pairs = [
    // FILE: scripts/!mods_preload/mod_vibe.nut
    // en = "The Rogue Vibe"
    // en = "u"
    {
        en = "Level up"
        ru = "Новый уровень"
    }
    {
        en = "On the character screen, offers cards to choose a level up from."
        ru = "На экране персонажа предлагает карты на выбор при новом уровне."
    }
    {
        en = "The Rogue Vibe sets it by a brother's traits"
        ru = "The Rogue Vibe решает по чертам бойца"
    }
    // FILE: vibe/defaults.nut
    // en = "multiplier"
    // FILE: vibe/modes.nut
    // en = "Vibe."
    // en = "on"
    // en = "off"
    {
        en = "The Rogue Vibe sets it by how the campaign is played"
        ru = "The Rogue Vibe решает по тому, как идёт кампания"
    }
    // FILE: vibe/level_up.nut
    {
        en = "Level Up"
        ru = "Новый уровень"
    }
    {
        en = "Choose Inclinations"
        ru = "Выбери склонности"
    }
    {
        en = "Favor some attributes, neglect others. This is for life!"
        ru = "Что он любит развивать, а что нет? Это на всю жизнь!"
    }
    // FILE: vibe/lucky.nut
    {
        en = "Better chances here and there"
        ru = "Шансы получше то тут, то там"
    }
    {
        // kill.log.push("Lucky! " + ::Const.UI.getColorizedEntityName(this) + " cheats death");
        mode = "pattern"
        en = "Lucky! <name:str_tag> cheats death"
        ru = "Повезло! <name> обманул смерть"
    }
    {
        // kill.log.push("Lucky! " + ::Const.UI.getColorizedEntityName(kill.lucky)
        //     + " gets extra loot");
        mode = "pattern"
        en = "Lucky! <name:str_tag> gets extra loot"
        ru = "Повезло! <name> добыл больше трофеев"
    }
    {
        // text = _("Lucky! " + finds[_itemId] + " found this")
        mode = "pattern"
        en = "Lucky! <name:str> found this"
        ru = "Повезло! Нашёл <name>"
    }
    // FILE: vibe/marksmen.nut
    {
        // text = ::std.Text.positive("+1%") + " chance to hit per tile of distance"
        mode = "pattern"
        en = "<n:val_tag> chance to hit per tile of distance"
        ru = "<n> к шансу попасть за каждую клетку расстояния"
    }
    {
        // text = ::std.Text.positive("17%") + " less likely to hit an obstacle in the way"
        mode = "pattern"
        en = "<n:val_tag> less likely to hit an obstacle in the way"
        ru = "На <n> реже попадает в преграду на пути к цели"
    }
    {
        en = "Halves the nighttime penalties to ranged attacks and Ranged Defense"
        ru = "Вдвое меньше ночные штрафы к стрельбе и защите от неё"
    }
    // FILE: vibe/perk_texts.nut
    {
        en = "Master combat with axes and disable enemy armaments."
        ru = "Персонаж становится мастером топора и знает, как вывести из строя вражеское вооружение."
    }
    {
        en = "Axe"
        ru = "Топор"
    }
    {
        // "Skills build up " + positive("25%") + " less [Fatigue|Concept.Fatigue].",
        mode = "pattern"
        en = "Skills build up <n:val_tag> less [Fatigue|Concept.Fatigue]."
        ru = "Умения накапливают на <n> меньше [усталости|Concept.Fatigue]."
    }
    {
        // "[$ $|Skill+round_swing] gains " + positive("+5%") + " chance to hit.",
        mode = "pattern"
        en = "[$ $|Skill+round_swing] gains <n:val_tag> chance to hit."
        ru = "Шанс попасть умением [Круговой удар|Skill+round_swing] увеличивается на <n>."
    }
    {
        // "[$ $|Skill+split_shield] inflicts " + positive("50%") + " more damage to shields.",
        mode = "pattern"
        en = "[$ $|Skill+split_shield] inflicts <n:val_tag> more damage to shields."
        ru = "Умение [$ $|Skill+split_shield] наносит щитам на <n> больше урона."
    }
    {
        // "The [$ $|Item+longaxe] and [$ $|Item+rf_poleaxe] no longer have a penalty for "
        // + "attacking targets directly adjacent."
        en = "The [$ $|Item+longaxe] and [$ $|Item+rf_poleaxe] no longer have a penalty for attacking targets directly adjacent."
        ru = "[Секира|Item+longaxe] и [Полэкс|Item+rf_poleaxe] больше не получают штрафа при атаке рядом стоящих целей."
    }
    {
        // "Unlocks the [$ $|Skill+rf_bearded_blade_skill] skill which allows you to disarm your "
        // + "opponents during an attack or when they miss attacks against you."
        en = "Unlocks the [$ $|Skill+rf_bearded_blade_skill] skill which allows you to disarm your opponents during an attack or when they miss attacks against you."
        ru = "Становится доступным умение [Бородовидное лезвие|Skill+rf_bearded_blade_skill], позволяющее обезоруживать противников особой атакой или же после их неудачного удара по персонажу."
    }
    {
        en = "Your battle brothers feel confident when you're there backing them up!"
        ru = "Боевые братья чувствуют себя увереннее, когда вы их поддерживаете!"
    }
    {
        en = "Polearm"
        ru = "Древковое оружие"
    }
    {
        // "While not [engaged in melee|Concept.ZoneOfControl], whenever you attack, hit or miss, "
        // + "trigger a Positive [Morale Check|Concept.Morale] for adjacent members of your company "
        // + "who are not [fleeing|Concept.Morale]."
        en = "While not [engaged in melee|Concept.ZoneOfControl], whenever you attack, hit or miss, trigger a Positive [Morale Check|Concept.Morale] for adjacent members of your company who are not [fleeing|Concept.Morale]."
        ru = "Пока персонаж не [вовлечён в ближний бой|Concept.ZoneOfControl], всякий раз при его атаке, успешной или нет, запускается положительная проверка [боевого духа|Concept.Morale] для рядом стоящих братьев вашего отряда, если они не [бегут с поля боя|Concept.Morale]."
    }
    {
        en = "Blink and you'll miss me."
        ru = "Моргнёшь - и я исчезну!"
    }
    {
        en = "Total armor weight up to 20"
        ru = "Общий вес брони до 20"
    }
    {
        // "When the number of adjacent allies is greater than or equal to the number of adjacent "
        // + "enemies, you may ignore [Zone of Control|Concept.ZoneOfControl] for your next "
        // + "movement action.",
        en = "When the number of adjacent allies is greater than or equal to the number of adjacent enemies, you may ignore [Zone of Control|Concept.ZoneOfControl] for your next movement action."
        ru = "Если рядом с персонажем союзников не меньше, чем врагов, он может игнорировать [зоны контроля|Concept.ZoneOfControl] при следующем передвижении."
    }
    {
        // "When wielding a one-handed melee weapon and ending your movement next to a "
        // + "[surrounded|Concept.Surrounding] enemy, the next attack against that enemy deals "
        // + positive("25%") + " more damage and " + positive("+20%") + " damage ignoring armor. "
        // + "This bonus expires upon taking any action other than an attack."
        mode = "pattern"
        en = "When wielding a one-handed melee weapon and ending your movement next to a [surrounded|Concept.Surrounding] enemy, the next attack against that enemy deals <dmg:val_tag> more damage and <direct:val_tag> damage ignoring armor. This bonus expires upon taking any action other than an attack."
        ru = "Если персонаж с одноручным оружием ближнего боя заканчивает передвижение рядом с [окружённым|Concept.Surrounding] врагом, следующая атака по этому врагу наносит на <dmg> больше урона и <direct> урона, игнорирующего броню. Бонус пропадает при любом действии, кроме атаки."
    }
    {
        en = "One King to rule them all!"
        ru = "Один владыка, дабы всех воедино созвать!"
    }
    {
        en = "Piercing Attack with Spear"
        ru = "Колющая атака с копьём"
    }
    {
        // "Attacks have a chance equal to your current [Melee Skill|Concept.MeleeSkill] minus "
        // + positive("50") + " to target the body part with the lower armor."
        mode = "pattern"
        en = "Attacks have a chance equal to your current [Melee Skill|Concept.MeleeSkill] minus <n:val_tag> to target the body part with the lower armor."
        ru = "Шанс удара попасть в менее защищённую бронёй часть тела равен текущему [навыку ближнего боя|Concept.MeleeSkill] персонажа минус <n>."
    }
    {
        en = "Learn the ancient art of fighting in a formation."
        ru = "Научитесь древнему искусству боя в строю."
    }
    {
        en = "Two-Handed Weapon with Piercing Attack, or Shield"
        ru = "Двуручное оружие с колющей атакой или щит"
    }
    {
        // "Ignore the defense malus from being [surrounded|Concept.Surrounding] by as many enemies "
        // + "as you have adjacent allies wielding a two-handed weapon with a piercing attack or a "
        // + "shield. This includes enemies with the [$ $|Perk+perk_backstabber] perk.",
        en = "Ignore the defense malus from being [surrounded|Concept.Surrounding] by as many enemies as you have adjacent allies wielding a two-handed weapon with a piercing attack or a shield. This includes enemies with the [$ $|Perk+perk_backstabber] perk."
        ru = "Штраф к защите от [окружения|Concept.Surrounding] не учитывает столько врагов, сколько рядом союзников с двуручным оружием с колющей атакой или щитом. В том числе врагов с навыком [$ $|Perk+perk_backstabber]."
    }
    {
        en = "Does not work with bucklers."
        ru = "Не работает с баклерами."
    }
    {
        en = "Learn to better deflect hits to the side instead of blocking them head on."
        ru = "Научись уводить удары в сторону, а не блокировать их в лоб."
    }
    {
        en = "Shield"
        ru = "Щит"
    }
    {
        // "The shield defense bonus is increased by " + positive("25%") + ". This also applies "
        // + "to the additional defense bonus of the [$ $|Skill+shieldwall] skill.",
        mode = "pattern"
        en = "The shield defense bonus is increased by <n:val_tag>. This also applies to the additional defense bonus of the [$ $|Skill+shieldwall] skill."
        ru = "Бонус защиты щитом увеличен на <n>. Это также относится к дополнительному бонусу к защите от умения [$ $|Skill+shieldwall]."
    }
    {
        // "Shield damage received is reduced by " + positive("50%") + ".",
        mode = "pattern"
        en = "Shield damage received is reduced by <n:val_tag>."
        ru = "Щит получает на <n> меньше урона."
    }
    {
        en = "Missed attacks against you no longer increase your [Fatigue|Concept.Fatigue]."
        ru = "Промахи по персонажу больше не увеличивают его [усталость|Concept.Fatigue]."
    }
    {
        // "Unlocks the [$ $|Skill+rf_cover_ally_skill] skill which allows you to target an ally "
        // + "to allow them to move 1 tile ignoring [Zone of Control|Concept.ZoneOfControl] on "
        // + "their [turn|Concept.Turn] while improving their position in the turn order in the "
        // + "next [round|Concept.Round]."
        en = "Unlocks the [$ $|Skill+rf_cover_ally_skill] skill which allows you to target an ally to allow them to move 1 tile ignoring [Zone of Control|Concept.ZoneOfControl] on their [turn|Concept.Turn] while improving their position in the turn order in the next [round|Concept.Round]."
        ru = "Становится доступным умение [Прикрыть союзника|Skill+rf_cover_ally_skill], позволяющее союзнику в свой [ход|Concept.Turn] переместиться на 1 клетку, игнорируя [зоны контроля|Concept.ZoneOfControl], и улучшающее его позицию в очерёдности действий следующего [хода боя|Concept.Round]."
    }
    {
        en = "A blow stopped by a shield counts as a hit."
        ru = "Удар, принятый на щит, считается попаданием."
    }
    {
        mode = "pattern"
        en = "Spear attacks have <n:val_tag> chance to hit."
        ru = "Удары копьём получают <n> к шансу попасть."
    }
    // FILE: vibe/reach.nut
    // en = "Lindwurm"
    // en = "Unhold"
    // en = "Thrall"
    // en = "Warrior"
    // en = "Huskarl"
    // en = "Hero"
    // en = "Shaman"
    {
        en = " with lower [Reach|Concept.Reach] than you"
        ru = ", с [досягаемостью|Concept.Reach] ниже, чем у персонажа"  // as in Reforged's Russian build
    }
    // FILE: vibe/shields.nut
    {
        // text = ::MSU.Text.colorPositive("+" + COLORS_RESOLVE)
        //     + " Resolve for the company colors"
        mode = "pattern"
        en = "<n:val_tag> Resolve for the company colors"
        ru = "<n> к решимости за цвета отряда"
    }
    {
        mode = "pattern"
        en = "<user:str_tag> has destroyed <target:str_tag>'s shield"
        ru = "<user> уничтожает [color=#333333]щит[/color] <target>"
    }
    // FILE: vibe/weapons.nut
    {
        mode = "pattern"
        en = "[$ $|Skill+puncture] costs <n:val_tag> [Action Points|Concept.ActionPoints] with a two-handed sword"
        ru = "[$ $|Skill+puncture] двуручным мечом: <n> [ОД|Concept.ActionPoints]"
    }
    {
        mode = "pattern"
        en = "<n:val_tag> chance to hit with a one-handed sword"
        ru = "<n> к шансу попасть одноручным мечом"
    }
    // FILE: vibe/survival.nut
    // en = "Indomitable"
    {
        en = "Immune to being swallowed whole or dragged by a Kraken"
        ru = "Невозможно проглотить или утащить щупальцем кракена"
    }
    {
        en = "Also grants immunity to being swallowed whole or dragged by a Kraken."
        ru = "К тому же персонажа нельзя проглотить или утащить щупальцем кракена."
    }
    // en = "acid"
    // en = "bleeding"
    // en = "chilled"
    // en = "dazed"
    // en = "disarmed"
    // en = "distracted"
    // en = "horrified"
    // en = "overwhelmed"
    // en = "shellshocked"
    // en = "sleeping"
    // en = "staggered"
    // en = "stunned"
    {
        mode = "pattern"
        en = "<actor:str_tag> resisted the effect!"
        ru = "<actor> сопротивляется эффекту!"
    }
    {
        mode = "pattern"
        en = "Gives a <n:val_tag> chance to resist a negative status effect altogether, including being netted, webbed or rooted."
        ru = "Даёт <n> шанс полностью избежать отрицательного эффекта, в том числе сети, паутины и корней."
    }
    {
        mode = "pattern"
        en = "Have a <n:val_tag> chance to resist a negative [status effect|Concept.StatusEffect] altogether, including [$ $|Skill+net_effect], [$ $|Skill+web_effect] and [$ $|Skill+rooted_effect]."
        ru = "Шанс <n> полностью избежать отрицательного [эффекта|Concept.StatusEffect], в том числе [сети|Skill+net_effect], [паутины|Skill+web_effect] и [корней|Skill+rooted_effect]."
    }
    {
        mode = "pattern"
        en = "When struck down, the chance to survive with a permanent injury is at least <n:val_tag>, unless killed by a fatality."
        ru = "Если персонаж повержен, шанс выжить с увечьем не ниже <n>, кроме случаев жестокого добивания."
    }
    {
        mode = "pattern"
        en = "When struck down, the chance to survive with a [permanent injury|Concept.InjuryPermanent] is at least <n:val_tag>, unless killed by a fatality."
        ru = "Если персонаж повержен, шанс выжить с [увечьем|Concept.InjuryPermanent] не ниже <n>, кроме случаев жестокого добивания."
    }
    // FILE: vibe/vanilla.nut
    // en = "Condition"
    // en = "create"
    // FILE: vibe/variety.nut
    // en = "seen"
    // en = "MSU#<def.ID>#<this.File>"
    // en = "MSU#mod_fixes#<this.File>"
    // en = "Contracts"
    // en = "Events"
    // en = "Experience"
    // en = "опыта"
    // en = "к опыту"
]
::Rosetta.add(rosetta, pairs);

::Rosetta.add(rosetta, {js = true}, [
    {
        en = "How to Play"
        ru = "Как играть"
    }
    {
        en = "Auto-Battle"
        ru = "Автобой"
    }
    {
        en = "Let your men fight on their own, use Autopilot for that. There are 4 more of them in the company and in battle. Veteran level +3, both perks and attributes."
        ru = "Бойцы сражаются сами, для этого нужен Autopilot. В отряде и в бою их на 4 больше. Ветеранский уровень +3, и для навыков, и для характеристик."
    }
    {
        en = "I take an oath to not micro my men"
        ru = "Клянусь не управлять каждым бойцом"
    }
    {
        en = "The higher the veteran level, the quicker your men level up."
        ru = "Чем выше ветеранский уровень, тем быстрее бойцы получают уровни."
    }
    {
        en = "Rogue Level Up"
        ru = "Новый уровень на картах"
    }
    {
        en = "A level up is a choice of cards, each a perk and attributes. Veteran level +1, both perks and attributes."
        ru = "За уровень выбираешь одну из карт, на каждой навык и характеристики. Ветеранский уровень +1, и для навыков, и для характеристик."
    }
]);
