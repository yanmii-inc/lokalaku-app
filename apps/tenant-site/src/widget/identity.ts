/**
 * Anonymous visitor identity (PRD §8.5): UUID in localStorage with a cookie
 * fallback (private-mode browsers that partition localStorage). No login, no
 * phone number. The per-site session id is stable across returns so the
 * server can restore the conversation (contract §7.1).
 */

const VISITOR_KEY = 'lk.visitor';
const VISITOR_COOKIE = 'lk_visitor';
const COOKIE_MAX_AGE = 31536000; // 1 year

function readCookie(name: string): string | null {
  const found = document.cookie
    .split('; ')
    .find((c) => c.startsWith(name + '='));
  return found ? found.slice(name.length + 1) : null;
}

function writeCookie(name: string, value: string): void {
  document.cookie = `${name}=${value}; Path=/; Max-Age=${COOKIE_MAX_AGE}; SameSite=Lax`;
}

function newId(): string {
  return crypto.randomUUID();
}

export function getVisitorId(): string {
  let id: string | null = null;
  try {
    id = localStorage.getItem(VISITOR_KEY);
  } catch {
    /* storage blocked — fall through to cookie */
  }
  if (!id) id = readCookie(VISITOR_COOKIE);
  if (!id) id = newId();
  try {
    localStorage.setItem(VISITOR_KEY, id);
  } catch {
    /* storage blocked — cookie below still works */
  }
  writeCookie(VISITOR_COOKIE, id);
  return id;
}

export function getSessionId(siteKey: string): string {
  const key = `lk.session.${siteKey}`;
  let id: string | null = null;
  try {
    id = localStorage.getItem(key);
  } catch {
    /* storage blocked */
  }
  if (!id) id = newId();
  try {
    localStorage.setItem(key, id);
  } catch {
    /* ignore */
  }
  return id;
}
