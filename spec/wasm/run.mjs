// Runs a Ruby script against the gem inside the real ruby.wasm runtime.
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { WASI } from "node:wasi";

// RUBY_WASM selects one of the builds that package.json installs under aliases: "latest" or "3.3", the oldest supported
const build = process.env.RUBY_WASM;
const { RubyVM } = await import(build ? "wasm-wasi-latest" : "wasm-wasi");
const wasm = await readFile(fileURLToPath(import.meta.resolve(`ruby-wasm${build ? `-${build}` : ""}/dist/${process.env.RUBY_WASM_FILE ?? "ruby+stdlib.wasm"}`)));
const root = process.env.WEBXR_ROOT ?? fileURLToPath(new URL("../..", import.meta.url));
const wasip1 = new WASI({ version: "preview1", returnOnExit: true, preopens: { "/webxr": root } });
const { vm } = await RubyVM.instantiateModule({ module: await WebAssembly.compile(wasm), wasip1 });

// iwer.rb runs against Meta's emulator, the other scripts against our own strict fake
const script = process.argv[2];
const { install } = await import(script === "iwer.rb" ? "./iwer.mjs" : "./fake_webxr.mjs");
install();

const evalFile = async (name) => vm.evalAsync(await readFile(new URL(name, import.meta.url), "utf8"));
await vm.evalAsync(`
  $stdout.sync = true
  $LOAD_PATH.unshift "/webxr/lib"
  require "webxr"
`);
await evalFile("support.rb");
await evalFile(script);
