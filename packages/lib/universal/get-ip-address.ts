/**
 * Number of trusted reverse proxies in front of the application that append
 * the client address to `X-Forwarded-For`.
 *
 * - unset or `0`: legacy behaviour, the first (left-most) `X-Forwarded-For`
 *   entry is used. This entry is supplied by the client and can be spoofed,
 *   which lets anyone bypass IP based rate limiting.
 * - `N > 0`: the N-th entry from the right of `X-Forwarded-For` is used and
 *   the other client-controlled headers (`X-Real-IP`, `CF-Connecting-IP`, ...)
 *   are ignored.
 *
 * Example: Google Cloud external Application Load Balancer appends
 * `<client-ip>, <load-balancer-ip>`, so the value is `2`.
 */
const getTrustedProxyHops = (): number => {
  const raw = typeof process !== 'undefined' ? process.env?.NEXT_PRIVATE_TRUSTED_PROXY_HOPS : undefined;

  if (!raw) {
    return 0;
  }

  const hops = Number.parseInt(raw, 10);

  if (!Number.isInteger(hops) || hops < 0) {
    return 0;
  }

  return hops;
};

const getIpAddressFromTrustedProxies = (req: Request, hops: number) => {
  const forwarded = req.headers.get('x-forwarded-for');

  if (!forwarded) {
    throw new Error('No IP address found');
  }

  const entries = forwarded
    .split(',')
    .map((entry) => entry.trim())
    .filter((entry) => entry.length > 0);

  if (entries.length === 0) {
    throw new Error('No IP address found');
  }

  // Fewer entries than trusted proxies: the left-most entry was still written
  // by a trusted proxy (the request did not go through every hop).
  const index = Math.max(0, entries.length - hops);

  return entries[index];
};

export const getIpAddress = (req: Request) => {
  const trustedProxyHops = getTrustedProxyHops();

  if (trustedProxyHops > 0) {
    return getIpAddressFromTrustedProxies(req, trustedProxyHops);
  }

  // Check for forwarded headers first (common in proxy setups)
  const forwarded = req.headers.get('x-forwarded-for');

  if (forwarded) {
    // x-forwarded-for can contain multiple IPs, take the first one
    return forwarded.split(',')[0].trim();
  }

  // Check for real IP header (used by some proxies)
  const realIp = req.headers.get('x-real-ip');

  if (realIp) {
    return realIp;
  }

  // Check for client IP header
  const clientIp = req.headers.get('x-client-ip');

  if (clientIp) {
    return clientIp;
  }

  // Check for CF-Connecting-IP (Cloudflare)
  const cfConnectingIp = req.headers.get('cf-connecting-ip');

  if (cfConnectingIp) {
    return cfConnectingIp;
  }

  // Check for True-Client-IP (Akamai and Cloudflare)
  const trueClientIp = req.headers.get('true-client-ip');

  if (trueClientIp) {
    return trueClientIp;
  }

  throw new Error('No IP address found');
};
