import { H3, proxyRequest, serve, onResponse } from "h3";
import { execFileSync } from "node:child_process";
import { chmodSync, existsSync, mkdirSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import yargs from "yargs";
import { hideBin } from "yargs/helpers";

const certDir = join(homedir(), ".config/ims-proxy");
const certPath = join(certDir, "cert.pem");
const keyPath = join(certDir, "key.pem");

const args = yargs(hideBin(process.argv))
  .option("origin", { type: "string", describe: "Upstream origin URL" })
  .option("generate-cert", {
    type: "boolean",
    default: false,
    describe: "Generate local TLS certificate and exit",
  })
  .check(({ origin, generateCert }) => {
    if (!generateCert && !origin) throw new Error("--origin is required");
    if (origin && !["http:", "https:"].includes(new URL(origin).protocol)) {
      throw new Error("--origin must use http:// or https://");
    }
    return true;
  })
  .strict()
  .parseSync();

if (args.generateCert) {
  if (existsSync(certPath) || existsSync(keyPath)) {
    console.error(`TLS certificate and key already exist at ${certPath} and ${keyPath}`);
    process.exit(1);
  }

  mkdirSync(certDir, { recursive: true });
  execFileSync(
    "openssl",
    [
      "req",
      "-x509",
      "-newkey",
      "rsa:3072",
      "-sha256",
      "-nodes",
      "-days",
      "825",
      "-keyout",
      keyPath,
      "-out",
      certPath,
      "-subj",
      "/CN=localhost",
      "-addext",
      "subjectAltName=DNS:localhost,IP:127.0.0.1,IP:::1",
    ],
    { stdio: "inherit" },
  );
  chmodSync(keyPath, 0o600);
  console.info(`Generated ${certPath} and ${keyPath}`);
  process.exit(0);
}

if (!existsSync(certPath) || !existsSync(keyPath)) {
  console.error("TLS certificate or key missing. Run with --generate-cert first.");
  process.exit(1);
}

const WEBAPP_ROOT = join(homedir(), "develop/repos/mis/sw/ims/ims4/Web/src/main/webapp");
const origin = args.origin!;

const app = new H3().all("/**", async (event) => {
  const reqUrl = new URL(event.req.url);
  const localPath = await getLocalPath(reqUrl.pathname);

  if (localPath) {
    // event.res.headers.set("Content-Type", Bun.file(localPath).type);
    event.res.headers.set("x-from-local", "true");

    return Bun.file(localPath);
  }

  const originURL = new URL(origin);
  const url = new URL(originURL.origin + reqUrl.pathname + reqUrl.search);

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

serve(app, {
  port: 3000,
  tls: {
    cert: join(homedir(), ".config/ims-proxy/cert.pem"),
    key: join(homedir(), ".config/ims-proxy/key.pem"),
  },
  bun: { http2: true, http3: true },
});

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
