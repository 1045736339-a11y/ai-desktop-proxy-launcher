/**
 * FlClash / Clash Verge Rev / Mihomo Override Script Template
 *
 * Purpose:
 * 1. Keep localhost / loopback strictly DIRECT (prevents breaking OAuth callbacks & local MCP servers).
 * 2. Route ALL Claude Desktop & Anthropic traffic (including third-party verification/telemetry)
 *    through a single consistent proxy group to prevent split-IP region checks.
 * 3. Route ALL OpenAI / ChatGPT / Codex CLI traffic through a single proxy group and prevent
 *    CDN domains (e.g. cdn.openai.com) from being hijacked by generic Download rules.
 *
 * Usage:
 * - Adjust CLAUDE_GROUP / OPENAI_GROUP / FALLBACK_GROUP below to match your subscription's proxy-group names.
 * - Paste into FlClash (Extensions -> Script) or Clash Verge Rev (Profiles -> Script), then reload.
 */

const CLAUDE_GROUP = "Claude";
const OPENAI_GROUP = "OpenAI";
const FALLBACK_GROUP = "Default Proxy"; // Fallback if CLAUDE_GROUP / OPENAI_GROUP does not exist

const main = (config) => {
  // Always keep loopback traffic direct (OAuth callbacks, local MCP servers, Antigravity local UI)
  const loopbackDirectRules = [
    "DOMAIN,localhost,DIRECT",
    "IP-CIDR,127.0.0.0/8,DIRECT,no-resolve",
    "IP-CIDR6,::1/128,DIRECT,no-resolve"
  ];

  // Detect available proxy groups safely so switching subscriptions won't break config compilation
  const groupNames = new Set(
    Array.isArray(config["proxy-groups"])
      ? config["proxy-groups"].map((g) => g && g.name).filter(Boolean)
      : []
  );

  const resolveGroup = (preferred) => {
    if (groupNames.has(preferred)) return preferred;
    if (groupNames.has(FALLBACK_GROUP)) return FALLBACK_GROUP;
    return "PROXY";
  };

  const claudeTarget = resolveGroup(CLAUDE_GROUP);
  const openaiTarget = resolveGroup(OPENAI_GROUP);

  // Claude Desktop & Anthropic rules (process-level catch-all prevents region-check IP mismatch)
  const claudeRules = [
    `PROCESS-NAME,claude.exe,${claudeTarget}`,
    `PROCESS-NAME,claude-desktop.exe,${claudeTarget}`,
    `DOMAIN-SUFFIX,claude.ai,${claudeTarget}`,
    `DOMAIN-SUFFIX,anthropic.com,${claudeTarget}`,
    `DOMAIN-SUFFIX,claude.com,${claudeTarget}`,
    `DOMAIN-SUFFIX,clau.de,${claudeTarget}`,
    `DOMAIN-SUFFIX,claude.dev,${claudeTarget}`,
    `DOMAIN-SUFFIX,claudeusercontent.com,${claudeTarget}`,
    `DOMAIN-SUFFIX,claudemcpclient.com,${claudeTarget}`,
    `DOMAIN-SUFFIX,claudemcpcontent.com,${claudeTarget}`,
    `DOMAIN-SUFFIX,ant.dev,${claudeTarget}`,
    `DOMAIN-SUFFIX,antspace.dev,${claudeTarget}`,
    `DOMAIN-SUFFIX,servd-anthropic-website.b-cdn.net,${claudeTarget}`,
    `DOMAIN-KEYWORD,claude,${claudeTarget}`,
    `DOMAIN-KEYWORD,anthropic,${claudeTarget}`
  ];

  // OpenAI / ChatGPT / Codex CLI rules (prepended so cdn.openai.com isn't split into Download groups)
  const openaiCodexRules = [
    `PROCESS-NAME,codex.exe,${openaiTarget}`,
    `DOMAIN-SUFFIX,openai.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,chatgpt.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,chat.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,chatgpt.site,${openaiTarget}`,
    `DOMAIN-SUFFIX,oaistatic.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,oaiusercontent.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,oaistatsig.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,sora.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,crixet.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,cdn.openai.com,${openaiTarget}`,
    `DOMAIN-SUFFIX,openaipublic.blob.core.windows.net,${openaiTarget}`,
    `DOMAIN-SUFFIX,openaiapi-site.azureedge.net,${openaiTarget}`,
    `DOMAIN-SUFFIX,openai.com.cdn.cloudflare.net,${openaiTarget}`,
    `DOMAIN-SUFFIX,chatgpt.livekit.cloud,${openaiTarget}`,
    `DOMAIN-KEYWORD,openai,${openaiTarget}`
  ];

  if (!Array.isArray(config.rules)) {
    config.rules = [];
  }

  // Priority order: Loopback Direct > Claude > OpenAI/Codex > Existing subscription rules
  config.rules.unshift(
    ...loopbackDirectRules,
    ...claudeRules,
    ...openaiCodexRules
  );

  return config;
};
