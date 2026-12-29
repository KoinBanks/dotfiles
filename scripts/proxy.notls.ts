import { H3, proxyRequest, fetchWithEvent, serve } from "h3";

const origin = "https://172.18.2.24";

const app = new H3().all("/ims/**", (event) => {
  const reqUrl = new URL(event.req.url);
  const url = new URL(origin + reqUrl.pathname + reqUrl.search);

  console.log("Proxying request to:", url.href);

  return fetchWithEvent(event, url.href).then(async (response) => {
    if (!response.headers.get("content-type")?.includes("text/html")) return response;

    console.log("Modifying HTML response for:", url.href);

    const html = await response.text();
    const headers = new Headers(response.headers);
    headers.delete("content-encoding");
    headers.delete("content-length");
    return new Response(html.replace(/<base\b[^>]*>/gi, ""), {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  });
});

serve(app, { port: 3000 });
