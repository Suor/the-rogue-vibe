MOD_NAME = vibe
TAG_NAME = vibe
SOURCES = scripts vibe ui gfx

include ../mods/Makefile.common

check:
	@$(call rosetta_check,vibe/rosetta_ru.nut)
