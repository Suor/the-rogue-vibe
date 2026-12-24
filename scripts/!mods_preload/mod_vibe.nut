local def = ::Vibe <- {
    ID = "mod_vibe"
    Name = "The Rogue Vibe"
    Version = "0.1.0"
}
local mod = def.mh <- ::Hooks.register(def.ID, def.Version, def.Name);
mod.require("stdlib >= 2.7", "mod_reforged >= 0.9.0");
// It undoes Reforged's shields too, Shield Expert would halve the damage twice
mod.conflictWith("mod_fix_reforged");

mod.queue("<mod_reforged", function () {
    ::include("vibe/vanilla");
});
mod.queue(">mod_reforged", function () {
    ::include("vibe/shields");
});
