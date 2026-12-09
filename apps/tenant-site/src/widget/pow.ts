/**
 * Proof-of-work challenge solver (contract §3 pow.challenge; PRD §11):
 * SHA-256 hashcash over WebCrypto. Widget never sees this on the happy path.
 */

function leadingZeroBits(bytes: Uint8Array): number {
  let bits = 0;
  for (const b of bytes) {
    if (b === 0) {
      bits += 8;
      continue;
    }
    for (let bit = 7; bit >= 0; bit--) {
      if ((b >> bit) & 1) return bits;
      bits++;
    }
  }
  return bits;
}

/** Find nonce where SHA-256(`${challengeId}:${nonce}`) has >= `bits` leading zeros. */
export async function solveChallenge(challengeId: string, bits: number): Promise<string> {
  const encoder = new TextEncoder();
  for (let nonce = 0; nonce < Number.MAX_SAFE_INTEGER; nonce++) {
    const digest = await crypto.subtle.digest(
      'SHA-256',
      encoder.encode(`${challengeId}:${nonce}`),
    );
    if (leadingZeroBits(new Uint8Array(digest)) >= bits) return String(nonce);
  }
  throw new Error('pow: no nonce found');
}
