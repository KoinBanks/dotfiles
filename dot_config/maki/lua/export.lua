---@diagnostic disable: undefined-global

local function trim(value)
	return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function filename_from_arg(args, session_id)
	local filename = trim(args or "")
	if filename ~= "" then
		filename = filename:gsub("\\", "/")
		filename = filename:match("([^/]+)$") or ""
	end
	if filename == "" then
		filename = "maki-session-" .. session_id
	end

	if filename:lower():match("%.html$") then
		return filename
	end
	if filename:lower():match("%.json$") then
		return filename:sub(1, -6) .. ".html"
	end
	return filename .. ".html"
end

local function desktop_dir()
	if maki.fn.executable("powershell.exe") == 1 then
		local job_id = maki.fn.jobstart({
			"powershell.exe",
			"-NoProfile",
			"-Command",
			"[Environment]::GetFolderPath([Environment+SpecialFolder]::Desktop)",
		}, { tail = 20 })
		if job_id then
			local result = maki.fn.jobwait(job_id, 5000)
			if result and result.exit_code == 0 then
				local desktop = trim(result.stdout or "")
				if desktop ~= "" then
					if maki.fn.executable("wslpath") == 1 then
						local convert_id = maki.fn.jobstart({ "wslpath", "-u", desktop }, { tail = 20 })
						if convert_id then
							local converted = maki.fn.jobwait(convert_id, 5000)
							if converted and converted.exit_code == 0 then
								local linux_desktop = trim(converted.stdout or "")
								if linux_desktop ~= "" then
									return linux_desktop
								end
							end
						end
					end
					return desktop
				end
			end
		end
	end

	local home = maki.uv.os_homedir()
	if home then
		return maki.fs.joinpath(home, "Desktop")
	end
	return nil
end

local function escape_json_for_html(value)
	return (
		value
			:gsub("&", "\\u0026")
			:gsub("<", "\\u003c")
			:gsub(">", "\\u003e")
			:gsub("\226\128\168", "\\u2028")
			:gsub("\226\128\169", "\\u2029")
	)
end

local CSS = [=[
.sr-only{position:absolute;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0,0,0,0);white-space:nowrap;border:0}
:root{color-scheme:light dark;--bg:#f4f6f8;--panel:#fff;--panel-2:#f7f8fa;--text:#17202a;--muted:#66717e;--line:#dfe4e8;--accent:#356ae6;--user:#0c78d3;--assistant:#8154d6;--danger:#c9364f;--shadow:0 8px 30px rgba(20,32,46,.08)}
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.55 system-ui,-apple-system,"Segoe UI",sans-serif}button,input{font:inherit}button{color:inherit}.shell{width:min(940px,100%);margin:auto;padding:32px 20px 72px}.masthead{margin-bottom:22px;padding:28px;border:1px solid var(--line);border-radius:18px;background:var(--panel);box-shadow:var(--shadow)}.eyebrow{margin:0 0 5px;color:var(--accent);font-size:.75rem;font-weight:750;letter-spacing:.12em;text-transform:uppercase}.masthead h1{margin:0;font-size:clamp(1.6rem,4vw,2.4rem);line-height:1.15;overflow-wrap:anywhere}.meta{display:flex;flex-wrap:wrap;gap:8px;margin-top:18px}.chip{max-width:100%;padding:5px 9px;border:1px solid var(--line);border-radius:999px;background:var(--panel-2);color:var(--muted);font-size:.78rem;overflow-wrap:anywhere}.toolbar{position:sticky;top:10px;z-index:5;display:flex;gap:10px;align-items:center;margin:0 0 18px;padding:10px;border:1px solid var(--line);border-radius:13px;background:color-mix(in srgb,var(--panel) 92%,transparent);box-shadow:0 5px 20px rgba(20,32,46,.06);backdrop-filter:blur(12px)}.search{min-width:0;flex:1;padding:9px 11px;border:1px solid var(--line);border-radius:9px;background:var(--panel-2);color:var(--text);outline:none}.search:focus{border-color:var(--accent);box-shadow:0 0 0 3px color-mix(in srgb,var(--accent) 20%,transparent)}.match-count{white-space:nowrap;color:var(--muted);font-size:.78rem}.control,.copy-button{border:1px solid var(--line);border-radius:8px;background:var(--panel-2);cursor:pointer}.control{padding:8px 11px}.control:hover,.copy-button:hover{border-color:var(--accent)}.control:focus-visible,.copy-button:focus-visible,summary:focus-visible,a:focus-visible{outline:3px solid color-mix(in srgb,var(--accent) 35%,transparent);outline-offset:2px}.context{margin-bottom:18px;border:1px solid var(--line);border-radius:14px;background:var(--panel);overflow:hidden}.context>summary,.card>summary{cursor:pointer;list-style-position:inside;font-weight:650}.context>summary{padding:14px 17px}.context-content{display:grid;gap:12px;padding:0 17px 17px}.context-item{min-width:0}.context-label{margin-bottom:4px;color:var(--muted);font-size:.72rem;font-weight:750;letter-spacing:.08em;text-transform:uppercase}.context-value{margin:0;white-space:pre-wrap;overflow-wrap:anywhere}.transcript{display:grid;gap:15px}.message{position:relative;min-width:0;padding:19px 20px;border:1px solid var(--line);border-left:4px solid var(--assistant);border-radius:14px;background:var(--panel);box-shadow:0 3px 14px rgba(20,32,46,.035)}.message.user{border-left-color:var(--user)}.message.tool-message{border-left-color:#a56c13}.message-head{display:flex;justify-content:space-between;gap:16px;align-items:baseline;margin-bottom:12px}.role{font-size:.73rem;font-weight:800;letter-spacing:.1em;text-transform:uppercase}.message.user .role{color:var(--user)}.message.assistant .role{color:var(--assistant)}time{color:var(--muted);font-size:.74rem}.blocks{display:grid;gap:12px;min-width:0}.prose{min-width:0;overflow-wrap:anywhere}.prose>:first-child{margin-top:0}.prose>:last-child{margin-bottom:0}.prose p{margin:.55em 0}.prose h1,.prose h2,.prose h3,.prose h4,.prose h5,.prose h6{margin:1em 0 .45em;line-height:1.25}.prose a{color:var(--accent);text-underline-offset:2px}.prose code{padding:.12em .32em;border-radius:4px;background:var(--panel-2);font: .9em/1.45 ui-monospace,SFMono-Regular,Consolas,monospace}.prose ul,.prose ol{padding-left:1.5em;margin:.55em 0}.prose li+li{margin-top:.25em}pre{position:relative;max-width:100%;margin:0;padding:14px;border:1px solid var(--line);border-radius:10px;background:var(--panel-2);overflow:auto;white-space:pre;tab-size:2}.prose pre{margin:.8em 0}.prose pre code,pre code{padding:0;background:transparent;font: .84rem/1.5 ui-monospace,SFMono-Regular,Consolas,monospace}.pre-wrap{position:relative;min-width:0}.copy-button{position:absolute;top:7px;right:7px;padding:4px 7px;color:var(--muted);font-size:.7rem}.card{min-width:0;border:1px solid var(--line);border-radius:11px;background:var(--panel-2);overflow:hidden}.card>summary{padding:11px 13px;color:var(--muted);font-size:.83rem}.card-body{padding:0 13px 13px}.card.error{border-color:color-mix(in srgb,var(--danger) 55%,var(--line))}.card.error>summary{color:var(--danger)}.tool-name{color:var(--text)}.thinking{opacity:.88}.image-block{margin:0}.image-block img{display:block;max-width:100%;height:auto;border-radius:10px;border:1px solid var(--line)}.empty{color:var(--muted);font-style:italic}.footer{text-align:center;margin-top:28px;color:var(--muted);font-size:.75rem}[hidden]{display:none!important}
.prose blockquote{margin:.8em 0;padding:.35em 1em;border-left:3px solid var(--accent);background:var(--panel-2);color:var(--muted)}.prose blockquote>:first-child{margin-top:0}.prose blockquote>:last-child{margin-bottom:0}.prose hr{border:0;border-top:1px solid var(--line);margin:1.4em 0}.prose img{display:block;max-width:100%;height:auto;margin:.8em 0;border:1px solid var(--line);border-radius:10px}.prose input[type=checkbox]{margin-right:.45em;accent-color:var(--accent)}.table-wrap{max-width:100%;margin:.8em 0;overflow-x:auto;border:1px solid var(--line);border-radius:9px}.prose table{width:100%;border-collapse:collapse;font-size:.9em}.prose th,.prose td{padding:.55em .7em;border-bottom:1px solid var(--line);text-align:left;vertical-align:top}.prose th{background:var(--panel-2);font-weight:700}.prose tr:last-child td{border-bottom:0}.prose del{color:var(--muted)}.pre-wrap .copy-button{z-index:1}.hljs{color:var(--text);background:transparent}.hljs-comment,.hljs-quote{color:var(--muted);font-style:italic}.hljs-keyword,.hljs-selector-tag,.hljs-literal,.hljs-section,.hljs-link{color:var(--assistant)}.hljs-string,.hljs-title,.hljs-name,.hljs-type,.hljs-attribute,.hljs-symbol,.hljs-bullet,.hljs-addition,.hljs-variable,.hljs-template-tag,.hljs-template-variable{color:var(--user)}.hljs-number,.hljs-meta,.hljs-built_in,.hljs-builtin-name,.hljs-params{color:#ad6616}.hljs-deletion{color:var(--danger)}
@media(max-width:640px){.shell{padding:18px 10px 48px}.masthead{padding:20px}.message{padding:15px 14px}.toolbar{position:static;flex-wrap:wrap}.search{flex-basis:100%}.message-head{display:block}time{display:block;margin-top:2px}.control{flex:1}.match-count{flex:1}}
@media(prefers-color-scheme:dark){:root{--bg:#101317;--panel:#191e24;--panel-2:#20262e;--text:#e8edf2;--muted:#9ca8b5;--line:#333c46;--accent:#7da2ff;--user:#57b0ff;--assistant:#b69aff;--danger:#ff7f91;--shadow:0 8px 30px rgba(0,0,0,.2)}}
@media print{body{background:#fff;color:#111}.shell{width:100%;max-width:none;padding:0}.toolbar{display:none}.masthead,.message,.context,.card{box-shadow:none;background:#fff;border-color:#bbb;break-inside:avoid}.copy-button{display:none}details:not([open])>*:not(summary){display:block!important}.footer{display:none}}
]=]

local SCRIPT = [=[
'use strict';
const source = document.getElementById('session-data');
let documentData = {};
try { documentData = JSON.parse(source.textContent); } catch (error) { showFatal(error); }

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = String(text);
  return node;
}
function stringify(value) {
  try { return JSON.stringify(value, null, 2) ?? String(value); } catch (_) { return '[Unrenderable value]'; }
}
function plain(value) {
  if (value === null || value === undefined) return '';
  return typeof value === 'string' ? value : stringify(value);
}
function copyButton(text) {
  const button = el('button', 'copy-button', 'Copy');
  button.type = 'button';
  button.setAttribute('aria-label', 'Copy text');
  button.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(text());
      button.textContent = 'Copied';
    } catch (_) {
      const area = el('textarea');
      area.value = text();
      area.style.position = 'fixed';
      area.style.opacity = '0';
      document.body.append(area);
      area.select();
      document.execCommand('copy');
      area.remove();
      button.textContent = 'Copied';
    }
    setTimeout(() => { button.textContent = 'Copy'; }, 1400);
  });
  return button;
}
function preformatted(value) {
  const wrap = el('div', 'pre-wrap');
  const pre = el('pre');
  const code = el('code', '', typeof value === 'string' ? value : stringify(value));
  pre.append(code, copyButton(() => code.textContent));
  wrap.append(pre);
  return wrap;
}
function safeHref(value) {
  const candidate = String(value).trim();
  return /^(?:https?:|mailto:)[^\u0000-\u001f\u007f]*$/i.test(candidate) ? candidate : null;
}
function appendInline(parent, text) {
  const pattern = /(`[^`\n]+`|\[([^\]]+)\]\(([^)]+)\)|\*\*([^*]+)\*\*|__([^_]+)__|\*([^*\n]+)\*|_([^_\n]+)_)/g;
  let end = 0;
  for (const match of text.matchAll(pattern)) {
    if (match.index > end) parent.append(document.createTextNode(text.slice(end, match.index)));
    const token = match[0];
    if (token[0] === '`') parent.append(el('code', '', token.slice(1, -1)));
    else if (token[0] === '[') {
      const href = safeHref(match[3]);
      if (href) {
        const link = el('a', '', match[2]);
        link.href = href;
        link.rel = 'noopener noreferrer';
        parent.append(link);
      } else parent.append(document.createTextNode(match[2]));
    } else if (token.startsWith('**') || token.startsWith('__')) parent.append(el('strong', '', token.slice(2, -2)));
    else parent.append(el('em', '', token.slice(1, -1)));
    end = match.index + token.length;
  }
  if (end < text.length) parent.append(document.createTextNode(text.slice(end)));
}
function decorateCode(container) {
  for (const code of container.querySelectorAll('pre > code')) {
    const pre = code.parentElement;
    if (pre.parentElement && pre.parentElement.classList.contains('pre-wrap')) continue;
    const wrap = el('div', 'pre-wrap');
    pre.replaceWith(wrap);
    pre.append(copyButton(() => code.textContent));
    wrap.append(pre);
    if (window.hljs) {
      try { window.hljs.highlightElement(code); } catch (_) {}
    }
  }
}
function normalizeMarkdown(container, compact) {
  if (compact) {
    for (const heading of container.querySelectorAll('h1,h2,h3,h4,h5')) {
      const replacement = el('h' + (Number(heading.tagName.slice(1)) + 1));
      replacement.innerHTML = heading.innerHTML;
      heading.replaceWith(replacement);
    }
  }
  for (const link of container.querySelectorAll('a[href]')) {
    const href = safeHref(link.getAttribute('href'));
    if (!href) { link.replaceWith(document.createTextNode(link.textContent)); continue; }
    link.href = href;
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
  }
  for (const image of container.querySelectorAll('img')) {
    image.loading = 'lazy';
    image.referrerPolicy = 'no-referrer';
    image.alt ||= 'Image';
  }
  for (const table of container.querySelectorAll('table')) {
    const wrap = el('div', 'table-wrap');
    table.replaceWith(wrap);
    wrap.append(table);
  }
  decorateCode(container);
}
function renderProse(value, compact = false) {
  const container = el('div', 'prose');
  const markdown = String(value ?? '').replace(/\r\n?/g, '\n');
  if (window.marked && window.DOMPurify) {
    try {
      const html = window.marked.parse(markdown, { gfm: true, breaks: false });
      container.innerHTML = window.DOMPurify.sanitize(html, {
        USE_PROFILES: { html: true },
        FORBID_TAGS: ['style', 'script', 'iframe', 'object', 'embed', 'form'],
      });
      normalizeMarkdown(container, compact);
      return container;
    } catch (_) {}
  }
  const lines = markdown.split('\n');
  let index = 0;
  let paragraph = [];
  const flush = () => {
    if (!paragraph.length) return;
    const node = el('p');
    appendInline(node, paragraph.join(' '));
    container.append(node);
    paragraph = [];
  };
  while (index < lines.length) {
    const line = lines[index];
    if (/^\s*$/.test(line)) { flush(); index++; continue; }
    const fence = line.match(/^\s*```([^`]*)$/);
    if (fence) {
      flush();
      const code = [];
      index++;
      while (index < lines.length && !/^\s*```\s*$/.test(lines[index])) code.push(lines[index++]);
      if (index < lines.length) index++;
      const wrap = preformatted(code.join('\n'));
      if (fence[1].trim()) wrap.dataset.language = fence[1].trim();
      container.append(wrap);
      continue;
    }
    const heading = line.match(/^(#{1,6})\s+(.+)$/);
    if (heading) {
      flush();
      const node = el('h' + Math.min(6, heading[1].length + (compact ? 1 : 0)));
      appendInline(node, heading[2]);
      container.append(node);
      index++;
      continue;
    }
    const list = line.match(/^\s*(?:([-+*])|(\d+)[.)])\s+(.+)$/);
    if (list) {
      flush();
      const ordered = Boolean(list[2]);
      const node = el(ordered ? 'ol' : 'ul');
      let current = list;
      do {
        const item = el('li');
        appendInline(item, current[3]);
        node.append(item);
        index++;
        const next = lines[index];
        if (next === undefined || /^\s*$/.test(next)) break;
        current = next.match(/^\s*(?:([-+*])|(\d+)[.)])\s+(.+)$/);
        if (!current || Boolean(current[2]) !== ordered) break;
      } while (true);
      container.append(node);
      continue;
    }
    paragraph.push(line);
    index++;
  }
  flush();
  return container;
}
function detailsCard(label, className) {
  const card = el('details', 'card ' + (className || ''));
  const summary = el('summary');
  summary.append(el('span', 'tool-name', label));
  const body = el('div', 'card-body');
  card.append(summary, body);
  return { card, summary, body };
}
function renderImage(block) {
  const source = block.source || {};
  const media = String(source.media_type || source.mediaType || 'image/png');
  const data = String(source.data || block.data || '');
  const figure = el('figure', 'image-block');
  if (/^image\/[a-z0-9.+-]+$/i.test(media) && /^[a-z0-9+/=\s]+$/i.test(data)) {
    const image = el('img');
    image.src = 'data:' + media + ';base64,' + data.replace(/\s/g, '');
    image.alt = plain(block.alt || 'Session image');
    figure.append(image);
  } else figure.append(el('div', 'empty', 'Image data is not in a supported encoded format.'));
  return figure;
}
function renderBlock(block) {
  const type = block && typeof block === 'object' ? String(block.type || 'unknown') : 'unknown';
  if (type === 'text') return renderProse(block.text, true);
  if (type === 'thinking' || type === 'redacted_thinking') {
    const view = detailsCard(type === 'thinking' ? 'Thinking' : 'Redacted thinking', 'thinking');
    view.card.classList.add('toggleable');
    view.body.append(type === 'thinking' ? renderProse(block.thinking) : preformatted({ data: block.data }));
    return view.card;
  }
  if (type === 'tool_use') {
    const view = detailsCard('Tool: ' + plain(block.name || 'unknown'), 'toggleable');
    view.body.append(preformatted(block.input));
    return view.card;
  }
  if (type === 'tool_result') {
    const view = detailsCard((block.is_error ? 'Tool result — error' : 'Tool result'), block.is_error ? 'error toggleable' : 'toggleable');
    const content = block.content;
    if (typeof content === 'string') view.body.append(renderProse(content));
    else view.body.append(preformatted(content));
    return view.card;
  }
  if (type === 'image') return renderImage(block);
  const view = detailsCard('Unknown block: ' + type, 'toggleable');
  view.body.append(preformatted(block));
  return view.card;
}
function timestamp(value) {
  if (value === undefined || value === null || value === '') return null;
  const number = Number(value);
  const date = new Date(number < 100000000000 ? number * 1000 : number);
  return Number.isNaN(date.getTime()) ? String(value) : date;
}
function metadataChip(container, label, value) {
  if (value === undefined || value === null || value === '') return;
  container.append(el('span', 'chip', label + ': ' + plain(value)));
}
function renderContext(facts) {
  if (!facts || typeof facts !== 'object') return null;
  const details = el('details', 'context toggleable');
  details.append(el('summary', '', 'Session context'));
  const body = el('div', 'context-content');
  const labels = { date: 'Date', model: 'Model', cwd: 'Working directory', instructions: 'Instructions', hints: 'Hints' };
  for (const key of ['date', 'model', 'cwd', 'instructions', 'hints']) {
    if (!(key in facts)) continue;
    const item = el('div', 'context-item');
    item.append(el('div', 'context-label', labels[key]));
    const value = facts[key];
    if (typeof value === 'string') item.append(el('p', 'context-value', value));
    else item.append(preformatted(value));
    body.append(item);
  }
  for (const key of Object.keys(facts)) {
    if (labels[key]) continue;
    const item = el('div', 'context-item');
    item.append(el('div', 'context-label', key));
    item.append(preformatted(facts[key]));
    body.append(item);
  }
  details.append(body);
  return details;
}
function renderMessage(message, index) {
  const hasDisplayOverride = typeof message.display_text === 'string';
  if (hasDisplayOverride && message.display_text === '') return null;
  const role = String(message.role || 'message');
  const blocks = Array.isArray(message.content) ? message.content : [];
  const override = hasDisplayOverride;
  const isToolResult = blocks.some(block => block && block.type === 'tool_result');
  const article = el('article', 'message ' + (role === 'user' ? 'user' : role === 'assistant' ? 'assistant' : '') + (isToolResult ? ' tool-message' : ''));
  article.dataset.messageIndex = String(index);
  const head = el('header', 'message-head');
  head.append(el('span', 'role', isToolResult ? 'Tool result' : role));
  const made = timestamp(message.created_at);
  if (made !== null) {
    const time = el('time', '', made instanceof Date ? made.toLocaleString() : made);
    if (made instanceof Date) time.dateTime = made.toISOString();
    head.append(time);
  }
  article.append(head);
  const content = el('div', 'blocks');
  if (override) content.append(renderProse(message.display_text, true));
  else if (blocks.length) for (const block of blocks) content.append(renderBlock(block));
  else content.append(el('div', 'empty', 'No displayable content.'));
  article.append(content);
  return article;
}
function showFatal(error) {
  const main = document.getElementById('transcript');
  if (main) main.append(el('div', 'message', 'Unable to render this session: ' + plain(error && (error.message || error))));
}
function initialize() {
  const title = plain(documentData.title).trim() || 'Maki session';
  document.title = title;
  document.getElementById('session-title').textContent = title;
  const meta = document.getElementById('metadata');
  metadataChip(meta, 'Model', documentData.model);
  metadataChip(meta, 'Mode', documentData.mode);
  metadataChip(meta, 'Thinking', documentData.thinking);
  if (documentData.facts) metadataChip(meta, 'Working directory', documentData.facts.cwd);
  const messages = Array.isArray(documentData.messages) ? documentData.messages : [];
  metadataChip(meta, 'Messages', messages.length);
  const context = renderContext(documentData.facts);
  if (context) document.getElementById('context-slot').append(context);
  const transcript = document.getElementById('transcript');
  for (let index = 0; index < messages.length; index++) {
    const node = renderMessage(messages[index] || {}, index);
    if (node) transcript.append(node);
  }
  const search = document.getElementById('search');
  const count = document.getElementById('match-count');
  const filter = () => {
    const query = search.value.trim().toLocaleLowerCase();
    let messageMatches = 0;
    let cardMatches = 0;
    for (const message of transcript.querySelectorAll('.message')) {
      const ownMatch = !query || message.textContent.toLocaleLowerCase().includes(query);
      message.hidden = !ownMatch;
      if (ownMatch) messageMatches++;
      for (const block of message.querySelectorAll('.blocks > *')) {
        const match = !query || block.textContent.toLocaleLowerCase().includes(query);
        block.hidden = !match;
        if (match && query) cardMatches++;
      }
    }
    count.textContent = !query ? messages.length + ' messages' : messageMatches + ' messages, ' + cardMatches + ' blocks';
  };
  search.addEventListener('input', filter);
  filter();
  document.getElementById('toggle-details').addEventListener('click', event => {
    const details = [...document.querySelectorAll('details.toggleable')];
    const shouldOpen = !details.some(item => item.open);
    for (const item of details) item.open = shouldOpen;
    event.currentTarget.textContent = shouldOpen ? 'Collapse details' : 'Expand details';
  });
}
try { initialize(); } catch (error) { showFatal(error); }
]=]

local function render_html(document, json)
	return table.concat({
		[[<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="color-scheme" content="light dark">
<title>Maki session</title>
<style>]],
		CSS,
		[[</style>
</head>
<body>
<main class="shell">
<header class="masthead">
<p class="eyebrow">Maki session export</p>
<h1 id="session-title">Maki session</h1>
<div class="meta" id="metadata"></div>
</header>
<div class="toolbar">
<label for="search" class="sr-only">Search transcript</label>
<input id="search" class="search" type="search" placeholder="Search messages and blocks…" autocomplete="off">
<span id="match-count" class="match-count" aria-live="polite">0 messages</span>
<button id="toggle-details" class="control" type="button">Expand details</button>
</div>
<section id="context-slot" aria-label="Session context"></section>
<section id="transcript" class="transcript" aria-label="Session transcript"></section>
<p class="footer">Exported by Maki · enhanced rendering uses optional CDN resources</p>
</main>
<script id="session-data" type="application/json">]],
		escape_json_for_html(json),
		[[</script>
<script src="https://cdn.jsdelivr.net/npm/marked@18.4.2/lib/marked.umd.js" crossorigin="anonymous"></script>
<script src="https://cdn.jsdelivr.net/npm/dompurify@3.5.1/dist/purify.min.js" crossorigin="anonymous"></script>
<script src="https://cdn.jsdelivr.net/gh/highlightjs/cdn-release@11.13.0/build/highlight.min.js" crossorigin="anonymous"></script>
<script>]],
		SCRIPT,
		[[</script>
</body>
</html>
]],
	}, "")
end

local function export_session(destination_dir, args)
	if not destination_dir then
		maki.ui.flash("Could not determine export directory")
		return
	end

	local session_id, session_err = maki.session.current()
	if not session_id then
		maki.ui.flash("No focused session" .. (session_err and (": " .. session_err) or ""))
		return
	end

	local document, export_err = maki.session.export({ session = session_id })
	if not document then
		maki.ui.flash("Export failed: " .. tostring(export_err))
		return
	end

	local encode_ok, json, encode_err = pcall(maki.json.encode, document)
	if not encode_ok then
		maki.ui.flash("JSON encoding failed: " .. tostring(json))
		return
	end
	if not json then
		maki.ui.flash("JSON encoding failed: " .. tostring(encode_err))
		return
	end

	local render_ok, html = pcall(render_html, document, json)
	if not render_ok or not html then
		maki.ui.flash("HTML generation failed: " .. tostring(html or "unknown error"))
		return
	end

	local path = maki.fs.joinpath(destination_dir, filename_from_arg(args, session_id))
	local ok, write_err = maki.fs.write(path, html)
	if not ok then
		maki.ui.flash("Export failed: " .. tostring(write_err))
		return
	end

	maki.ui.flash("Exported to " .. path)
end

maki.api.register_command({
	name = "/export",
	description = "Export the focused session as HTML to the Windows Desktop",
	nargs = "?",
	handler = function(opts)
		export_session(desktop_dir(), opts.args)
	end,
})
