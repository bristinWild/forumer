// Bundles the phone app's local server for a computer.
//
// The server is forumer-mobile's android/node/phone-node.ts. It holds the
// logos.dev connection, the unlocked account and the Forumer engine, and serves
// the page. Nothing is copied into this repository: it is read from a checkout
// of forumer-mobile (FORUMER_MOBILE, default ../../forumer-mobile) and the
// bundle is written to desktop/build/nodejs-project/.

import { build } from "esbuild";
import { chmodSync, cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = join(dirname(fileURLToPath(import.meta.url)), "..");
const mobile = resolve(process.env.FORUMER_MOBILE ?? join(here, "..", "..", "forumer-mobile"));
const entry = join(mobile, "android/node/phone-node.ts");
const assets = join(mobile, "android/app/src/main/assets/nodejs-project");

if (!existsSync(entry) || !existsSync(join(assets, "phone.html"))) {
  console.error(`forumer-mobile not found at ${mobile}.\nClone it next to this repository, or set FORUMER_MOBILE to its path.`);
  process.exit(1);
}

const out = join(here, "build", "nodejs-project");
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });

// The phone points DNS at 8.8.8.8 and 1.1.1.1 because Node on Android has no
// resolver of its own. A computer has one, and sending every lookup to those two
// companies instead would ignore the user's own DNS settings, so the desktop
// build drops that call. The build stops if the line is not found, so a change
// upstream cannot quietly bring it back.
const DNS_CALL = 'setServers(["8.8.8.8", "1.1.1.1"]);';
const systemResolver = {
  name: "system-resolver",
  setup(b) {
    b.onLoad({ filter: /phone-node\.ts$/ }, (args) => {
      const source = readFileSync(args.path, "utf8");
      if (!source.includes(DNS_CALL)) throw new Error("phone-node.ts no longer has the setServers call this build removes. Check it before building.");
      return { contents: source.replace(DNS_CALL, "/* desktop: use the system resolver */"), loader: "ts", resolveDir: dirname(args.path) };
    });
  },
};

await build({
  entryPoints: [entry],
  outfile: join(out, "main.js"),
  bundle: true,
  platform: "node",
  target: "node22",
  format: "cjs",
  tsconfig: join(mobile, "tsconfig.json"),
  alias: {
    "@/lib/forumer/codec": join(mobile, "src/lib/forumer/codec.ts"),
    "@/lib/forumer/network": join(mobile, "src/lib/forumer/network.ts"),
  },
  plugins: [systemResolver],
  logLevel: "info",
});

// Copies keep the source's permissions; make them writable so a later launch can replace them.
function writable(target) {
  if (statSync(target).isDirectory()) {
    chmodSync(target, 0o755);
    for (const name of readdirSync(target)) writable(join(target, name));
  } else chmodSync(target, 0o644);
}
for (const name of ["phone.html", "logo.png", "fonts"]) {
  cpSync(join(assets, name), join(out, name), { recursive: true });
  writable(join(out, name));
}
// A sidebar layout for wide windows, added to the page without touching the phone's copy.
const page = join(out, "phone.html");
const html = readFileSync(page, "utf8");
if (!html.includes("</head>")) throw new Error("phone.html has no </head> to add the desktop stylesheet before.");
const css = readFileSync(join(here, "desktop.css"), "utf8");
writeFileSync(page, html.replace("</head>", () => `<style id="forumer-desktop">\n${css}</style>\n</head>`));

console.log(`Server bundle written to ${out}`);
