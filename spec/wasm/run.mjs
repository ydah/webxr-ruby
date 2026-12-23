// Runs a Ruby script against the gem inside the real ruby.wasm runtime.
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { WASI } from "node:wasi";
import { RubyVM } from "@ruby/wasm-wasi";
import { installFakeWebXR } from "./fake_webxr.mjs";

installFakeWebXR();

const wasm = await readFile(fileURLToPath(import.meta.resolve("@ruby/3.4-wasm-wasi/dist/ruby+stdlib.wasm")));
const root = process.env.WEBXR_ROOT ?? fileURLToPath(new URL("../..", import.meta.url));
const wasip1 = new WASI({ version: "preview1", returnOnExit: true, preopens: { "/webxr": root } });
const { vm } = await RubyVM.instantiateModule({ module: await WebAssembly.compile(wasm), wasip1 });

const script = process.argv[2];
await vm.evalAsync(`
  $stdout.sync = true
  $LOAD_PATH.unshift "/webxr/lib"
  require "webxr"
`);
await vm.evalAsync(await readFile(new URL(script, import.meta.url), "utf8"));
