# The Rogue Vibe

The goal is to have both mayhem, as in Battle Brothers, and more diverse adventures. And keep those flow.

The core principles:

- Play, don't micro
- Show, don't tell
- Let them live
- Looks and feels nice

Concrete ideas are in [ideas.md](ideas.md).


## Play, don't micro

We cut on micromanagement and repetitive stuff. Notable parts:

**Focus on auto-battler mode (but optional).** You give big orders instead of moving each bro.

**Level up is a single choice of perk + attrs**, from 1 to 4 choices (affected by traits and stuff).
The dumbest get exactly one. To compensate for sub-optimal builds we give more non-veteran levels
faster and tweak enemy scaling to not think of us as overleveled.

**Six main attributes instead of eight.** Melee and ranged skill merge into aim, melee and ranged
defense into dodge. Initiative becomes reflex: a chance to react, i.e. block, parry or
counterattack.


## Show, don't tell

Less long texts, more pictures and showing things in the engine.

**Events and contracts get a different window:** a big picture or some animation, a bit of text,
some jokes. Large portraits of NPCs, with unique faces.

**Events are not only text but have game elements**, and not on a single screen: go somewhere, do
something, have a fight at least. Action, a show, not a text.

**Twists, new contracts, new events.** Now you simply take the same few contracts again and again,
and it's pretty monotonous. A contract you know should be able to go some other way. We'll convert
events and contracts from vanilla, More Backgrounds and Events and Content Pack to this.


## Let them live

Our bros and everyone around have their agenda, not always immediately visible.

**Bros have preferences**, weird quirks and hobbies, and do things on their own. This affects their
battle behavior, but also they might choose their gear or some stuff from loot, and find themselves
something to do in a town.

**The world is more active.** More parties, with long lasting consequences of what they do. You
interact with them, have relations and compete.

**NPCs have their own stories** and remember what you did.

**Factions have deep goals, principles and hidden intrigues.**

**More to see and do:** a wider arena, new races with their own perks and racial traits, new beasts,
more to do in towns.


## Looks and feels nice

Nice graphics, media, UI and UX matter. We put effort into making things feel right and work smooth. Even simple button presses should be satisfying. See UI principles for some details.


## How we do it

For starters we build on Reforged and Content Pack. Then we move off Content Pack: bring content
over, redraw it, do game design our own way. Then probably off Reforged too: it has a bunch of
overcomplicated perks with long texts, while perk descriptions in vanilla are excellent. We take
ideas from them, take my mods, and put it all together.

Down the road it's a separate game, on Love2D or something else. As a middle step, my fork of
Enduriel's [engine][modern-bb-engine], so that all the content and scripts work; plug Lua in, redo
AI in Lua and move over gradually.

[modern-bb-engine]: https://github.com/Suor/modern-bb-engine
