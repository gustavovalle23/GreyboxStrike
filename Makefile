GODOT ?= $(shell [ -x .tools/Godot.app/Contents/MacOS/Godot ] && echo .tools/Godot.app/Contents/MacOS/Godot || command -v godot 2>/dev/null || echo godot)
FAST = --fixed-fps 60 --disable-vsync

.PHONY: run test sim smoke check editor

run:
	$(GODOT) --path .

test:
	@tools/checked.sh $(GODOT) --headless --path . -s tests/run.gd

sim:
	@tools/checked.sh $(GODOT) --headless --path . $(FAST) -- --simulate $(if $(TRACE),--trace,)

smoke:
	@tools/checked.sh $(GODOT) --path . --resolution 1280x720 -- --smoke --speed=$(or $(SPEED),20)

check: test sim

editor:
	$(GODOT) --path . -e
