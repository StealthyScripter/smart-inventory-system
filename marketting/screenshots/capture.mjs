import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const [browserPath, baseUrl = "http://127.0.0.1:3000"] = process.argv.slice(2);
const { DEMO_EMAIL: email, DEMO_SEED_CREDENTIAL: password } = process.env;
if (!browserPath || !email || !password) {
  throw new Error("Provide a Chrome executable path, DEMO_EMAIL and DEMO_SEED_CREDENTIAL.");
}
const origin = new URL(baseUrl);
if (!["localhost", "127.0.0.1"].includes(origin.hostname)) {
  throw new Error("Use a local demo instance.");
}

const profile = await mkdtemp(join(tmpdir(), "inventory-capture-"));
const browser = spawn(browserPath, [
  "--headless", "--remote-debugging-port=0", "--no-first-run", "--hide-scrollbars",
  `--user-data-dir=${profile}`, "about:blank",
], { stdio: "ignore", windowsHide: true });
const browserExited = new Promise((resolve, reject) => {
  browser.once("error", reject);
  browser.once("exit", resolve);
});
browserExited.catch(() => {});
let socket;

async function until(check, description) {
  for (let attempt = 0; attempt < 100; attempt++) {
    const result = await check();
    if (result) return result;
    await delay(150);
  }
  throw new Error(`Timed out waiting for ${description}.`);
}

try {
  const port = await Promise.race([
    browserExited.then(() => { throw new Error("Chrome exited before opening its debug port."); }),
    until(async () => {
      const descriptor = await readFile(join(profile, "DevToolsActivePort"), "utf8").catch(() => "");
      return descriptor.split("\n")[0];
    }, "Chrome"),
  ]);
  const targets = await fetch(`http://127.0.0.1:${port}/json/list`).then(response => response.json());
  socket = new WebSocket(targets.find(target => target.type === "page").webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    socket.addEventListener("open", resolve, { once: true });
    socket.addEventListener("error", reject, { once: true });
  });

  let nextId = 0;
  const pending = new Map();
  socket.addEventListener("message", event => {
    const message = JSON.parse(event.data);
    const request = pending.get(message.id);
    if (!request) return;
    pending.delete(message.id);
    clearTimeout(request.timer);
    if (message.error) request.reject(new Error(message.error.message));
    else request.resolve(message.result);
  });
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    const id = ++nextId;
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(new Error(`Chrome did not respond to ${method}.`));
    }, 15000);
    pending.set(id, { resolve, reject, timer });
    socket.send(JSON.stringify({ id, method, params }));
  });
  const evaluate = async (expression) => {
    const result = await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true });
    if (result.exceptionDetails) throw new Error(result.exceptionDetails.text);
    return result.result.value;
  };
  const navigate = async (route, condition) => {
    const result = await send("Page.navigate", { url: new URL(route, origin).href });
    if (result.errorText) throw new Error(result.errorText);
    await until(() => evaluate(`location.pathname === ${JSON.stringify(route)} &&
      document.readyState === "complete" && (${condition})`), route);
  };

  const capture = async (name, route, condition, width, height) => {
    await send("Emulation.setDeviceMetricsOverride", {
      width, height, deviceScaleFactor: 1, mobile: width < 500,
    });
    await navigate(route, condition);
    await evaluate("document.fonts.ready.then(() => true)");
    const { data } = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: false });
    await writeFile(fileURLToPath(new URL(`${name}.png`, import.meta.url)), Buffer.from(data, "base64"));
    console.log(`${name}.png · ${width} × ${height}`);
  };

  await capture("marketplace-mobile", "/", 'Boolean(document.querySelector(".marketplace-home-shell"))', 390, 844);
  await navigate("/login", "Boolean(document.querySelector('input[name=password]'))");
  await evaluate(`(() => {
    const email = document.querySelector("input[name=email]");
    const password = document.querySelector("input[name=password]");
    email.value = ${JSON.stringify(email)};
    password.value = ${JSON.stringify(password)};
    password.form.submit();
  })()`);
  await until(() => evaluate('location.pathname !== "/login" && document.readyState === "complete"'), "demo sign-in");

  const shots = [
    ["dashboard-desktop", "/dashboard", "Dashboard"],
    ["inventory-desktop", "/inventory", "Inventory Management"],
    ["products-desktop", "/products", "Products"],
  ];
  for (const [name, route, title] of shots) {
    await capture(name, route,
      `document.querySelector(".topbar-title")?.textContent.trim() === ${JSON.stringify(title)}`,
      1800, 1000);
  }
} finally {
  socket?.close();
  browser.kill();
  await browserExited.catch(() => {});
  await rm(profile, { recursive: true, force: true, maxRetries: 4, retryDelay: 250 }).catch(() => {});
}
