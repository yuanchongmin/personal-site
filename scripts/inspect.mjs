const port = process.env.CDP_PORT || "9222";

async function main() {
  const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
  console.error(
    "targets:",
    pages.map((item) => `${item.type} ${item.url}`).join(" | ")
  );
  const page =
    pages.find((item) => item.type === "page" && item.url.includes("8099")) ||
    pages.find((item) => item.type === "page");
  if (!page) throw new Error("no page target");
  console.error("target:", page.url);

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

  const expression = `(() => {
    const pick = (sel) => {
      const el = document.querySelector(sel);
      if (!el) return null;
      const cs = getComputedStyle(el);
      const r = el.getBoundingClientRect();
      return { display: cs.display, visibility: cs.visibility, opacity: cs.opacity, color: cs.color, background: cs.backgroundColor, x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.width), h: Math.round(r.height) };
    };
    return JSON.stringify({
      innerWidth: window.innerWidth,
      scrollWidth: document.documentElement.scrollWidth,
      bodyScrollWidth: document.body.scrollWidth,
      css: [...document.styleSheets].map(s => s.href),
      menu: pick('.menu-toggle'),
      theme: pick('.theme-toggle'),
      actions: pick('.header-actions'),
      header: pick('.header-inner'),
      brand: pick('.brand'),
      nav: pick('.nav'),
      h1: pick('.hero h1'),
      poster: pick('.poster'),
      media900: matchMedia('(max-width: 900px)').matches,
      media640: matchMedia('(max-width: 640px)').matches
    }, null, 2);
  })()`;

  const result = await send("Runtime.evaluate", { expression, returnByValue: true });
  console.log(result.result.value);
  ws.close();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
