// Runs a Ruby script against the gem inside the real ruby.wasm runtime.
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { WASI } from "node:wasi";

// RUBY_WASM=latest selects the newest release, which package.json installs under an alias
const suffix = process.env.RUBY_WASM === "latest" ? "-latest" : "";
const { RubyVM } = await import(`wasm-wasi${suffix}`);
const wasm = await readFile(fileURLToPath(import.meta.resolve(`ruby-wasm${suffix}/dist/ruby+stdlib.wasm`)));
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
