QSB = .toolchain/qt/6.10.3/gcc_64/bin/qsb

all: session/icons/Prism/index.theme shell/shaders/glass.frag.qsb shell/shaders/opal.frag.qsb shell/shaders/ripple.frag.qsb shell/shaders/prism.frag.qsb shell/shaders/lens.frag.qsb tools/fullscreen-watch

session/icons/Prism/index.theme: tools/make-icons tools/brands.txt
	tools/make-icons

%.qsb: %
	$(QSB) --glsl "100 es,120,150" --hlsl 50 --msl 12 -o $@ $<

tools/fullscreen-watch: tools/fullscreen-watch.c
	gcc -O2 -Wall -o $@ $< -lX11
