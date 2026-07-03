all: build

build:
	swift build

test:
	swift test

wasm: Web/TokmakWebDemo.wasm

Web/TokmakWebDemo.wasm:
	swift build --triple wasm32-unknown-none-wasm --scratch-path .build-web \
	  -Xswiftc -enable-experimental-feature -Xswiftc Embedded -Xswiftc -wmo \
	  -Xlinker --no-entry -Xlinker --allow-undefined \
	  -Xlinker --export=tokmak_html \
	  -Xlinker --export=tokmak_html_length \
	  -Xlinker --export=tokmak_event \
	  -Xlinker --export=tokmak_start
	cp .build-web/wasm32-unknown-none-wasm/debug/TokmakWebDemo.wasm Web/TokmakWebDemo.wasm

clean:
	rm -rf .build .build-web Web/TokmakWebDemo.wasm
