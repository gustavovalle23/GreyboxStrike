GODOT ?= $(shell [ -x .tools/Godot.app/Contents/MacOS/Godot ] && echo .tools/Godot.app/Contents/MacOS/Godot || command -v godot 2>/dev/null || echo godot)
FAST = --fixed-fps 60 --disable-vsync

.PHONY: run host join test sim smoke net check editor

run:
	$(GODOT) --path .

host:
	$(GODOT) --path . -- --host $(if $(NAME),--name=$(NAME),)

join:
	$(GODOT) --path . -- --join=$(or $(IP),127.0.0.1) $(if $(NAME),--name=$(NAME),)

test:
	@tools/checked.sh $(GODOT) --headless --path . -s tests/run.gd

sim:
	@tools/checked.sh $(GODOT) --headless --path . $(FAST) -- --simulate $(if $(TRACE),--trace,)

smoke:
	@tools/checked.sh $(GODOT) --path . --resolution 1280x720 -- --smoke --speed=$(or $(SPEED),20)

net:
	@tools/net_test.sh $(GODOT)

check: test sim net

editor:
	$(GODOT) --path . -e
