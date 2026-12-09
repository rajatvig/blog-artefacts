#!/usr/bin/env node
// A check of the browser layer, as an agent's own script would drive it:
// serve a page on localhost, open it, click, take a screenshot and a PDF, and
// open one HTTPS page. Each step prints one "== <step>: <result>" line.
//
// usage: check.js [directory for the files] [an HTTPS URL the sandbox may call]
const fs = require("fs");
const http = require("http");
const path = require("path");
const { chromium } = require("playwright");

const out = process.argv[2] || process.cwd();
const httpsUrl = process.argv[3];
const types = { ".html": "text/html", ".json": "application/json" };
let failed = false;

async function step(label, run) {
  const begin = Date.now();
  try {
    console.log(`== ${label}: ${await run()}, in ${Date.now() - begin}ms`);
  } catch (error) {
    failed = true;
    console.log(`== ${label}: FAILED in ${Date.now() - begin}ms: ${error.message.split("\n")[0]}`);
  }
}

(async () => {
  const server = http.createServer((request, response) => {
    const file = path.join(__dirname, request.url === "/" ? "index.html" : path.basename(request.url));
    fs.readFile(file, (error, body) => {
      response.writeHead(error ? 404 : 200, { "content-type": types[path.extname(file)] || "text/plain" });
      response.end(error ? "not found" : body);
    });
  });
  await new Promise((resolve) => server.listen(8000, "127.0.0.1", resolve));

  // Playwright passes --no-sandbox unless chromiumSandbox is set. In an actor
  // Chromium's own sandbox starts; in plain local Docker it does not.
  let sandbox = true;
  await step("a launch with Chromium's sandbox on", async () => {
    const browser = await chromium.launch({ chromiumSandbox: true });
    const version = browser.version();
    await browser.close();
    return `Chromium ${version}`;
  });
  if (failed) { sandbox = false; failed = false; }

  const browser = await chromium.launch({ chromiumSandbox: sandbox });
  const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
  await step("the page on localhost, a wait for its fetch and two clicks", async () => {
    await page.goto("http://127.0.0.1:8000/");
    await page.waitForFunction(() => document.getElementById("out").textContent.startsWith("fetched"));
    await page.click("#count");
    await page.click("#count");
    return `${await page.title()} | ${await page.textContent("#out")} | ${await page.textContent("#count")}`;
  });
  await step("a screenshot and a PDF", async () => {
    await page.screenshot({ path: path.join(out, "page.png") });
    await page.pdf({ path: path.join(out, "page.pdf") });
    return `${fs.statSync(path.join(out, "page.png")).size} and ${fs.statSync(path.join(out, "page.pdf")).size} bytes`;
  });
  if (httpsUrl) {
    await step(`an HTTPS page through the egress gateway, ${httpsUrl}`, async () => {
      const response = await page.goto(httpsUrl);
      return `status ${response.status()}, ${(await response.body()).length} bytes`;
    });
  }
  await browser.close();
  server.close();
  process.exit(failed ? 1 : 0);
})();
