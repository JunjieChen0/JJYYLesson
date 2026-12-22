export const MINUTE_MS = 60_000;
export const DAY_MS = 24 * 60 * MINUTE_MS;

/**
 * Returns a function that counts a hit and tells whether it is allowed. Its
 * `isFull` tells whether the next hit would be refused, without counting.
 */
export function createLimiter({ max, windowMs }) {
  let windowEnd = 0;
  let counts = new Map();
  function countOf(id) {
    const now = Date.now();
    if (now >= windowEnd) {
      windowEnd = now + windowMs;
      counts = new Map();
    }
    return counts.get(id) ?? 0;
  }
  const hit = (id) => {
    const count = countOf(id) + 1;
    counts.set(id, count);
    return count <= max;
  };
  return Object.assign(hit, { isFull: (id) => countOf(id) >= max });
}
