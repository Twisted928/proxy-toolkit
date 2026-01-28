function FindProxyForURL(url, host) {
  // Claude / Anthropic
  if (dnsDomainIs(host, ".anthropic.com") || host === "anthropic.com" ||
      dnsDomainIs(host, ".claude.ai") || host === "claude.ai") {
    return "PROXY 127.0.0.1:8889";
  }
  // ChatGPT / OpenAI
  if (dnsDomainIs(host, ".chatgpt.com") || host === "chatgpt.com" ||
      dnsDomainIs(host, ".openai.com") || host === "openai.com" ||
      dnsDomainIs(host, ".oaistatic.com") || host === "oaistatic.com" ||
      dnsDomainIs(host, ".oaiusercontent.com") || host === "oaiusercontent.com") {
    return "PROXY 127.0.0.1:8889";
  }
  // Stripe
  if (dnsDomainIs(host, ".stripe.com") || host === "stripe.com" ||
      dnsDomainIs(host, ".stripecdn.com") || host === "stripecdn.com") {
    return "PROXY 127.0.0.1:8889";
  }
  return "DIRECT";
}
