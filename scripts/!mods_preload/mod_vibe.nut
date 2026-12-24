local def = ::Vibe <- {
    ID = "mod_vibe"
    Name = "The Rogue Vibe"
    Version = "0.1.0"
}
local mod = def.mh <- ::Hooks.register(def.ID, def.Version, def.Name);
mod.require("stdlib >= 2.7");

mod.queue(function () {
});
