/**
 * Screenshot a page through CDP, with a real emulated viewport.
 * Usage:
 *   CDP_PORT=9223 node scripts/shoot.mjs <url> <output> <width> <height> [full]
 */
import fs from "node:fs";
import path from "node:path";

const [url, output, widthArg, heightArg, fullArg] = process.argv.slice(2);
const width = Number(widthArg || 1440);
const height = Number(heightArg || 1000);
const fullPage = fullArg === "full";
const port = process.env.CDP_PORT || "9222";

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function connect() {
  const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
  const page =
    pages.find((item) => item.type === "page" && item.url.includes("8099")) ||
    pages.find((item) => item.type === "page");
  if (!page) throw new Error("no page target");

  const ws = new WebSocket(page.webSocketDebuggerUrl);
  const pending = new Map();
  let nextId = 1;

  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = nextId++;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params }));
    });

  ws.addEventListener("message", (event) => {
    const msg = JSON.parse(event.data);
    if (!msg.id || !pending.has(msg.id)) return;
    const { resolve, reject } = pending.get(msg.id);
    pending.delete(msg.id);
    if (msg.error) reject(new Error(JSON.stringify(msg.error)));
    else resolve(msg.result);
  });

  await new Promise((resolve, reject) => {
    ws.addEventListener("open", resolve, { once: true });
    ws.addEventListener("error", reject, { once: true });
  });

  return { send, ws };
}

async function main() {
  const { send, ws } = await connect();
  await send("Page.enable");
  await send("Runtime.enable");
  await send("Emulation.setDeviceMetricsOverride", {
    width,
    height,
    deviceScaleFactor: 1,
    mobile: width < 700,
    screenWidth: width,
    screenHeight: height,
  });

  await send("Page.navigate", { url });
  for (let i = 0; i < 60; i++) {
    const state = await send("Runtime.evaluate", {
      expression: "document.readyState",
      returnByValue: true,
    });
    if (state.result.value === "complete") break;
    await sleep(150);
  }
  await sleep(700);

  if (process.env.THEME === "dark" || process.env.THEME === "light") {
    await send("Runtime.evaluate", {
      expression: `(() => {
        const theme = ${JSON.stringify(process.env.THEME)};
        document.documentElement.dataset.theme = theme;
        try { localStorage.setItem('theme', theme); } catch (e) {}
        return true;
      })()`,
      returnByValue: true,
    });
  }

  if (process.env.OPEN_NAV === "1") {
    await send("Runtime.evaluate", {
      expression: `(() => {
        const button = document.querySelector('.menu-toggle');
        if (button) button.click();
        return true;
      })()`,
      returnByValue: true,
    });
    await sleep(350);
  }

  if (process.env.HIDE_HEADER === "1") {
    await send("Runtime.evaluate", {
      expression: `(() => {
        const header = document.querySelector('.site-header');
        if (header) header.style.display = 'none';
        const ticker = document.querySelector('.ticker');
        if (ticker) ticker.style.display = 'none';
        const hero = document.querySelector('.hero');
        if (hero) {
          hero.style.paddingTop = '46px';
          hero.style.minHeight = '900px';
        }
        return true;
      })()`,
      returnByValue: true,
    });
  }

  await send("Runtime.evaluate", {
    expression: `(() => {
      document.documentElement.style.scrollBehavior = 'auto';
      document.querySelectorAll('[data-reveal]').forEach((el) => el.classList.add('is-visible'));
      document.querySelectorAll('img[loading="lazy"]').forEach((img) => { img.loading = 'eager'; });
      window.scrollTo(0, document.documentElement.scrollHeight);
      return true;
    })()`,
    returnByValue: true,
  });
  await sleep(900);
  await send("Runtime.evaluate", {
    expression: "window.scrollTo(0, 0); document.documentElement.scrollTop = 0; document.body.scrollTop = 0;",
    returnByValue: true,
  });
  await sleep(800);

  const metrics = await send("Page.getLayoutMetrics");
  const content = metrics.cssContentSize || metrics.contentSize;
  const screenshot = await send("Page.captureScreenshot", {
    format: "png",
    captureBeyondViewport: fullPage,
    ...(fullPage
      ? {
          clip: {
            x: 0,
            y: 0,
            width: Math.ceil(content.width),
            height: Math.ceil(content.height),
            scale: 1,
          },
        }
      : {}),
  });

  fs.mkdirSync(path.dirname(output), { recursive: true });
  fs.writeFileSync(output, Buffer.from(screenshot.data, "base64"));
  console.log(
    JSON.stringify({
      output,
      viewport: [width, height],
      fullPage,
      content: [Math.ceil(content.width), Math.ceil(content.height)],
      bytes: fs.statSync(output).size,
    })
  );
  ws.close();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
