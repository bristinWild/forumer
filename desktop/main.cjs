"use strict";

// Forumer in its own window on a computer. Experimental.
//
// It runs the phone app's local server (desktop/build/nodejs-project/main.js)
// as a child process and shows the server's page in a window. The server
// listens on 127.0.0.1 only and wants a random token on every request: this
// file makes the token for this launch, hands it to the server, checks the
// server proves it holds it, and adds it to requests to that address only.

const { app, BrowserWindow, dialog, session, shell } = require("electron");
const { spawn } = require("node:child_process");
const { createHmac, randomBytes, timingSafeEqual } = require("node:crypto");
const { cpSync, existsSync, mkdirSync, rmSync } = require("node:fs");
const http = require("node:http");
const path = require("node:path");

const PORT = 17331; // fixed in the server
const ORIGIN = `http://127.0.0.1:${PORT}`;
const buildDir = app.isPackaged ? path.join(process.resourcesPath, "forumer") : path.join(__dirname, "build");
const token = randomBytes(32).toString("hex");

let child = null;
let quitting = false;
let window = null;
const recent = [];

function remember(chunk) {
  for (const line of chunk.toString().split("\n")) {
    if (!line.trim()) continue;
    recent.push(line);
    if (recent.length > 20) recent.shift();
    console.log("[server]", line);
  }
}

function get(pathAndQuery) {
  return new Promise((resolve, reject) => {
    const request = http.get(ORIGIN + pathAndQuery, { timeout: 2000 }, (response) => {
      let body = "";
      response.setEncoding("utf8");
      response.on("data", (piece) => (body += piece));
      response.on("end", () => resolve({ status: response.statusCode, body }));
    });
    request.on("timeout", () => request.destroy(new Error("timeout")));
    request.on("error", reject);
  });
}

// Something else could already be using the port. Only a server that holds this
// launch's token can answer the nonce correctly.
async function serverIsOurs() {
  const nonce = randomBytes(16).toString("hex");
  try {
    const { status, body } = await get(`/hello?nonce=${nonce}`);
    if (status !== 200) return false;
    const proof = JSON.parse(body).proof;
    const expected = createHmac("sha256", token).update(nonce).digest("hex");
    return typeof proof === "string" && proof.length === expected.length && timingSafeEqual(Buffer.from(proof), Buffer.from(expected));
  } catch {
    return false;
  }
}

async function waitForServer() {
  const until = Date.now() + 30_000;
  while (Date.now() < until) {
    if (child.exitCode !== null) throw new Error("The server stopped while starting.\n\n" + recent.join("\n"));
    if (await serverIsOurs()) return;
    await new Promise((resolve) => setTimeout(resolve, 300));
  }
  throw new Error("The server did not answer in time.\n\n" + recent.join("\n"));
}

function startServer() {
  const engine = path.join(buildDir, "forumer_engine.node");
  const bundle = path.join(buildDir, "nodejs-project");
  if (!existsSync(engine) || !existsSync(path.join(bundle, "main.js"))) {
    throw new Error("The server or the engine is not built. Run: npm run build");
  }
  // As on the phone, the server runs from a copy that every launch replaces, and
  // keeps the accounts and saved posts beside it, in the app's own data folder.
  const data = app.getPath("userData");
  const project = path.join(data, "nodejs-project");
  mkdirSync(data, { recursive: true });
  rmSync(project, { recursive: true, force: true });
  cpSync(bundle, project, { recursive: true });

  child = spawn(process.execPath, [path.join(project, "main.js"), token], {
    env: { ...process.env, ELECTRON_RUN_AS_NODE: "1", FORUMER_ENGINE: engine },
    stdio: ["ignore", "pipe", "pipe"],
  });
  child.stdout.on("data", remember);
  child.stderr.on("data", remember);
  child.on("exit", () => {
    if (quitting) return;
    dialog.showErrorBox("Forumer stopped", recent.join("\n") || "The server exited.");
    app.quit();
  });
}

function openOutside(url) {
  try {
    const parsed = new URL(url);
    if (parsed.protocol === "https:") void shell.openExternal(parsed.href);
  } catch {
    // not a link
  }
}

function lockDown() {
  const ses = session.defaultSession;
  ses.webRequest.onBeforeSendHeaders({ urls: [`${ORIGIN}/*`] }, (details, callback) => {
    callback({ requestHeaders: { ...details.requestHeaders, "x-forumer-token": token } });
  });
  ses.setPermissionRequestHandler((_contents, permission, callback) => callback(permission === "clipboard-sanitized-write"));
  ses.setPermissionCheckHandler((_contents, permission) => permission === "clipboard-sanitized-write");
}

function openWindow() {
  window = new BrowserWindow({
    width: 1100,
    height: 820,
    minWidth: 360,
    minHeight: 560,
    title: "Forumer",
    webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true, webSecurity: true },
  });
  window.webContents.on("will-navigate", (event, url) => {
    if (!url.startsWith(ORIGIN + "/")) {
      event.preventDefault();
      openOutside(url);
    }
  });
  window.webContents.setWindowOpenHandler(({ url }) => {
    openOutside(url);
    return { action: "deny" };
  });
  window.on("closed", () => {
    window = null;
  });
  void window.loadURL(ORIGIN + "/");
}

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on("second-instance", () => {
    if (window) {
      if (window.isMinimized()) window.restore();
      window.focus();
    }
  });
  app.on("before-quit", () => {
    quitting = true;
    if (child && child.exitCode === null) child.kill("SIGTERM"); // the server saves its posts on SIGTERM
  });
  app.on("window-all-closed", () => app.quit());
  app.whenReady().then(async () => {
    try {
      startServer();
      await waitForServer();
      lockDown();
      openWindow();
    } catch (error) {
      quitting = true;
      if (child && child.exitCode === null) child.kill("SIGTERM");
      dialog.showErrorBox("Forumer could not start", error instanceof Error ? error.message : String(error));
      app.quit();
    }
  });
}
