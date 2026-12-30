import { H3, proxyRequest, serve, onResponse } from "h3";
import { homedir } from "node:os";
import { join } from "node:path";

const WEBAPP_ROOT = join(homedir(), "develop/repos/mis/sw/ims/ims4/Web/src/main/webapp");

const origin = "https://172.18.2.24";

const app = new H3().all("/**", async (event) => {
  const reqUrl = new URL(event.req.url);
  const localPath = await getLocalPath(reqUrl.pathname);

  if (localPath) {
    // event.res.headers.set("Content-Type", Bun.file(localPath).type);
    event.res.headers.set("x-from-local", "true");

    return Bun.file(localPath);
  }

  const url = new URL(origin + reqUrl.pathname + reqUrl.search);

  return proxyRequest(event, url.href);
});

// Strip <base> tags from proxied HTML files
app.use(
  onResponse(async (response, event) => {
    const contentType = response.headers.get("content-type");
    const isHtmlFile = event.req.url.endsWith(".html") || event.req.url.endsWith(".htm");

    if (contentType?.includes("text/html") && isHtmlFile) {
      const text = await response.text();

      return new Response(text.replace(/<base\b[^>]*>/gi, ""), {
        status: response.status,
        statusText: response.statusText,
        headers: response.headers,
      });
    }
  }),
);

serve(app, { port: 3000 });

function toLocalFilePath(pathname: string): string | undefined {
  const alwaysForward = [
    "/ims/html",
    "/ims/csrf/csrf.js",
    "/ims/css/generated",
    "/ims/web/styles/scss",
    "/ims/css2",
    "/ims/generated",
    "/ims/j_security_check",
    "/ims/js/dictio.js",
    "/ims/rpc/",
    "/ims/js2/build",
    "/geoserver",
    "/osm_tiles",
    "/ims/js/UserTimeZoneInfo.js",
    "/ims/js/ims/GUIGroup.js",
    "/.well-known",
  ];

  if (alwaysForward.some((prefix) => pathname.startsWith(prefix))) {
    return undefined;
  } else {
    return WEBAPP_ROOT + pathname.replace(/^\/ims/, "");
  }
}

const PRESENT_LOCAL_FILES = new Set<string>();

async function getLocalPath(pathname: string): Promise<string | undefined> {
  const localPath = toLocalFilePath(pathname);

  if (!localPath) {
    return undefined;
  }

  if (PRESENT_LOCAL_FILES.has(localPath)) {
    return localPath;
  } else {
    const fileExists = await Bun.file(localPath).exists();

    if (fileExists) {
      PRESENT_LOCAL_FILES.add(localPath);
      return localPath;
    }
  }
}
