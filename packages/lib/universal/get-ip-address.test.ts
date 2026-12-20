import { afterEach, describe, expect, it } from 'vitest';

import { getIpAddress } from './get-ip-address';

const makeRequest = (headers: Record<string, string>) => new Request('https://example.com', { headers });

describe('getIpAddress', () => {
  afterEach(() => {
    delete process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS;
  });

  describe('without trusted proxy configuration', () => {
    it('should keep the legacy behaviour (left-most X-Forwarded-For entry)', () => {
      expect(getIpAddress(makeRequest({ 'x-forwarded-for': '1.1.1.1, 2.2.2.2' }))).toBe('1.1.1.1');
    });

    it('should fall back to X-Real-IP', () => {
      expect(getIpAddress(makeRequest({ 'x-real-ip': '3.3.3.3' }))).toBe('3.3.3.3');
    });

    it('should ignore an invalid hop count', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = 'abc';

      expect(getIpAddress(makeRequest({ 'x-forwarded-for': '1.1.1.1, 2.2.2.2' }))).toBe('1.1.1.1');
    });
  });

  describe('with trusted proxy hops', () => {
    it('should ignore a spoofed left-most entry behind a load balancer (2 hops)', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = '2';

      const req = makeRequest({ 'x-forwarded-for': '6.6.6.6, 9.9.9.9, 203.0.113.10, 34.54.99.89' });

      expect(getIpAddress(req)).toBe('203.0.113.10');
    });

    it('should return the client address when no header was spoofed', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = '2';

      expect(getIpAddress(makeRequest({ 'x-forwarded-for': '203.0.113.10, 34.54.99.89' }))).toBe('203.0.113.10');
    });

    it('should use the right-most entry with a single hop', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = '1';

      expect(getIpAddress(makeRequest({ 'x-forwarded-for': '6.6.6.6, 203.0.113.10' }))).toBe('203.0.113.10');
    });

    it('should use the left-most entry when there are fewer entries than hops', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = '2';

      expect(getIpAddress(makeRequest({ 'x-forwarded-for': '203.0.113.10' }))).toBe('203.0.113.10');
    });

    it('should ignore client-controlled headers', () => {
      process.env.NEXT_PRIVATE_TRUSTED_PROXY_HOPS = '2';

      expect(() =>
        getIpAddress(makeRequest({ 'x-real-ip': '6.6.6.6', 'cf-connecting-ip': '6.6.6.6', 'true-client-ip': '6.6.6.6' })),
      ).toThrow('No IP address found');
    });
  });
});
