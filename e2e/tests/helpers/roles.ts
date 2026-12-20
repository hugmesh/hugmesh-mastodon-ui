import { existsSync, readFileSync } from 'fs';
import { dirname, join } from 'path';
import { Browser, BrowserContext, Page } from '@playwright/test';

/**
 * Catalogue of Casdoor seed users for the mastodon-ui e2e matrix. Adapted from
 * the proven hugmesh.games/e2e helper, but keyed to THIS app's session model:
 * the mastodon-ui (and its host) persist a {@link HugSession} under the
 * `hug.session` localStorage key (see src/app/session.service.ts), whose
 * `roles: string[]` drives every role-tier signal — isUser / isMod / isAdmin —
 * and the social DOMAIN-LOCK marker (`mastodon_domainlocked`).
 *
 * The mastodon-ui is the federated SOCIAL surface (Mastodon/Akkoma), so the
 * catalogue exercises the THREE coverage classes the wave demands:
 *   - USER-SITUATIONAL  — each role-tiered action surface, ALLOW + DENY +
 *                         disabled+helptext (the domain-lock composer gate).
 *   - MULTIUSER         — a mod acting server-wide over the moderation queue.
 *   - CROSS-USER        — a plain user DENIED the MOD tier, a mod DENIED the
 *                         ADMIN tier, and a cross-tenant API DENY (403/404).
 *
 * The role tiers are ADDITIVE and the invariant is load-bearing: a MOD never
 * sees the ADMIN tier (isAdmin false for a plain mod) and a USER never sees the
 * MOD/ADMIN tier. ROLE_MASTODON is the platform access role gating the social
 * surface itself; a role-absent user is bounced by the host's social guard.
 *
 * The `kind` tag selects which role-specific assertions a feature drives. The
 * `domain` tag drives the cross-tenant isolation scenarios. Passwords are
 * resolved per-user via {@link passwordFor} — there is no literal fallback;
 * an unresolvable password throws (see that function for the precedence
 * chain and the run-state credentials file it falls back to).
 */
export type RoleKind =
  | 'superadmin'
  | 'admin'
  | 'mod'
  | 'user'
  | 'domainlocked'
  | 'no-mastodon'
  | 'signed-out';

export interface SeedUser {
  /** CLI-friendly username referenced from .feature lines. */
  username: string;
  /** env var the compose overlay routes the cred through. */
  passwordEnv: string;
  /** Identity provider — mastodon-ui sessions are google- or discord-backed. */
  provider: 'google' | 'discord';
  /** The lowercased Casdoor roles this user carries in `hug.session.roles`.
   *  `mastodon` = the ROLE_MASTODON platform access role (host social guard);
   *  `mastodon_domainlocked` = the force-local restriction marker. */
  roles: string[];
  /** Drives role-specific assertions. */
  kind: RoleKind;
  /** Brand/domain this user belongs to — used by the cross-tenant DENY specs. */
  domain?: string;
  /** Whether registration completed — the host unlocks the social remote only
   *  after `registrationComplete` (SessionService.fullyRegistered). */
  registered?: boolean;
}

export const SEED_USERS: SeedUser[] = [
  // ── Superadmin — the cross-domain infra control plane. Casdoor grants the
  //    'superadmin' role ALONGSIDE 'admin' (same convention as the merged
  //    admin-ui e2e catalogue), so the UI role-tier signals (isMod/isAdmin —
  //    which key off 'admin'/'mod' only) light up while the mod-bff-api's
  //    hasAnyRole('MOD','ADMIN','SUPERADMIN') chain + the DomainScope
  //    null-predicate admit them ACROSS brands. No `domain` tag on purpose.
  { username: 'e2e-mastodon-superadmin', passwordEnv: 'E2E_MASTODON_SUPERADMIN_PASSWORD', provider: 'google', roles: ['mastodon', 'superadmin', 'admin'], kind: 'superadmin', registered: true },

  // ── Admin — carries the ADMIN tier (isAdmin). The ADMIN moderation-decision
  //    controls (approve/deny) are wired to admin-bff-api's real
  //    POST /bff/admin/moderation/{id}/decide endpoint (mastodon-ui#36); the
  //    admin still gets the MOD tier too (isMod = mod OR admin).
  { username: 'e2e-mastodon-admin', passwordEnv: 'E2E_MASTODON_ADMIN_PASSWORD', provider: 'google', roles: ['mastodon', 'admin'], kind: 'admin', domain: 'domain-a', registered: true },

  // ── Mod — the MOD tier (server-wide block + moderation queue + refer-up).
  //    isAdmin is FALSE, so the mod must NOT see the ADMIN tier — the cross-user
  //    invariant.
  { username: 'e2e-mastodon-mod', passwordEnv: 'E2E_MASTODON_MOD_PASSWORD', provider: 'discord', roles: ['mastodon', 'mod'], kind: 'mod', domain: 'domain-a', registered: true },

  // ── Plain social user — ROLE_MASTODON only. Gets the USER tier (self-block +
  //    recommend-instance-block) but NEVER the MOD/ADMIN tiers. The DENY floor
  //    for the role-tiered action menu.
  { username: 'e2e-mastodon', passwordEnv: 'E2E_MASTODON_PASSWORD', provider: 'google', roles: ['mastodon'], kind: 'user', domain: 'domain-a', registered: true },

  // ── Domain-B user — a DIFFERENT brand, ROLE_MASTODON. The cross-tenant
  //    isolation scenarios assert their token cannot read domain-A's data, and
  //    the post-visibility matrix uses them as the CROSS-DOMAIN observer (their
  //    session rides domain-B's homeserver via the BFF hsproxy, so what they see
  //    is exactly what FEDERATED to domain-B).
  { username: 'e2e-tenant2-mastodon', passwordEnv: 'E2E_TENANT2_MASTODON_PASSWORD', provider: 'discord', roles: ['mastodon'], kind: 'user', domain: 'domain-b', registered: true },

  // ── Second domain-A user — the SAME-DOMAIN observer for the post-visibility
  //    matrix (permalink positive controls need an observer on the SAME
  //    homeserver: status ids are instance-local, so a domain-B observer can
  //    never dereference a domain-A permalink) and the non-follower DENY leg of
  //    the private-visibility scenario.
  { username: 'e2e-mastodon-2', passwordEnv: 'E2E_MASTODON_2_PASSWORD', provider: 'discord', roles: ['mastodon'], kind: 'user', domain: 'domain-a', registered: true },

  // ── Dedicated moderation-consequence target — the account the mod-consequence
  //    scenarios server-wide-block / mastodon-ban. A SEPARATE persona so the
  //    destructive actions never poison e2e-mastodon/e2e-tenant2-mastodon for the rest of the run.
  { username: 'e2e-mastodon-3', passwordEnv: 'E2E_MASTODON_3_PASSWORD', provider: 'google', roles: ['mastodon'], kind: 'user', domain: 'domain-a', registered: true },

  // ── Domain-locked user — carries `mastodon_domainlocked` (force-local MRF
  //    marker). The composer's local-only toggle is aria-disabled+ENFORCED and
  //    the public/unlisted visibility options are disabled+helptext'd (the real
  //    ALLOW-but-restricted disabled+helptext surface).
  { username: 'e2e-mastodon-domainlocked', passwordEnv: 'E2E_MASTODON_DOMAINLOCKED_PASSWORD', provider: 'google', roles: ['mastodon', 'mastodon_domainlocked'], kind: 'domainlocked', domain: 'domain-a', registered: true },

  // ── No-Mastodon user — authenticated but WITHOUT ROLE_MASTODON. The host's
  //    social guard must DENY access to the social surface entirely. The
  //    platform-role-absent floor.
  { username: 'e2e-user', passwordEnv: 'E2E_USER_PASSWORD', provider: 'google', roles: [], kind: 'no-mastodon', domain: 'domain-a', registered: true },

  // ── Signed-out visitor — NO session at all (the RBAC floor below every role).
  //    Registered in the catalogue so the {string}-keyed steps resolve the
  //    persona, but the `has a signed-out context` step NEVER seeds a session
  //    for it — the page carries no `hug.session` key. passwordEnv is a dummy;
  //    this persona must never log in.
  { username: 'signed-out', passwordEnv: 'E2E_PASSWORD', provider: 'google', roles: [], kind: 'signed-out', registered: false },
];

/**
 * The Mastodon `acct` handle other personas use to address/resolve `user` over
 * the homeserver API (follow seeding, direct-post mentions). Defaults to the
 * plain local username; a live multi-domain stack overrides it per user with
 * `E2E_<USERNAME>_ACCT` (dashes → underscores), e.g.
 * `E2E_USER_A_ACCT=user-a@social.domain-a.test` so a domain-B session can
 * webfinger-resolve the remote handle.
 */
export function acctFor(user: SeedUser): string {
  const env = `E2E_${user.username.toUpperCase().replace(/-/g, '_')}_ACCT`;
  return process.env[env] ?? user.username;
}

/**
 * Locate the run-state credentials file written by `make stack-seed`
 * (`tests/stack/e2e-password.sh` in hugmesh-generator — this repo is a
 * CONSUMER of that file, not the generator). Honors `E2E_CREDENTIALS_FILE`
 * when set; otherwise walks up from `process.cwd()` looking for
 * `.e2e-credentials`, since Playwright here runs from `e2e/` while the
 * seeder writes to the stack's repo root. Returns `undefined` — never
 * throws — when nothing is found; a missing file is not itself an error.
 */
function findCredentialsFile(): string | undefined {
  if (process.env.E2E_CREDENTIALS_FILE) {
    return process.env.E2E_CREDENTIALS_FILE;
  }
  let dir = process.cwd();
  for (;;) {
    const candidate = join(dir, '.e2e-credentials');
    if (existsSync(candidate)) return candidate;
    const parent = dirname(dir);
    if (parent === dir) return undefined;
    dir = parent;
  }
}

/**
 * Parse the run-state credentials file: plain `KEY=value` lines, no quotes,
 * no `export` keyword (so it also works with `set -a; . file; set +a` and
 * `docker compose --env-file`). Never throws — a missing/unreadable file
 * just yields no entries, and the caller decides whether that's fatal.
 */
function readCredentialsFile(path: string): Record<string, string> {
  const out: Record<string, string> = {};
  let raw: string;
  try {
    raw = readFileSync(path, 'utf8');
  } catch {
    return out;
  }
  for (const line of raw.split('\n')) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const eq = trimmed.indexOf('=');
    if (eq === -1) continue;
    out[trimmed.slice(0, eq)] = trimmed.slice(eq + 1);
  }
  return out;
}

/**
 * Resolve a seed user's password. Precedence:
 *   1. the per-user override `process.env[user.passwordEnv]`
 *   2. the shared `process.env.E2E_PASSWORD`
 *   3. the run-state credentials file (`$E2E_CREDENTIALS_FILE` or a
 *      `.e2e-credentials` walked up from cwd), same two keys
 * There is NO literal fallback — a password that resolves nowhere throws,
 * naming `make stack-seed` (the hugmesh-generator target that generates and
 * persists it), rather than silently authenticating with a guessable value.
 */
export function passwordFor(user: SeedUser): string {
  const fromEnv = process.env[user.passwordEnv] ?? process.env['E2E_PASSWORD'];
  if (fromEnv) return fromEnv;

  const credentialsPath = findCredentialsFile();
  if (credentialsPath) {
    const creds = readCredentialsFile(credentialsPath);
    const fromFile = creds[user.passwordEnv] ?? creds['E2E_PASSWORD'];
    if (fromFile) return fromFile;
  }

  const triedPath = credentialsPath ?? process.env.E2E_CREDENTIALS_FILE ?? join(process.cwd(), '.e2e-credentials');
  throw new Error(
    `No password for seed user "${user.username}": $${user.passwordEnv} and $E2E_PASSWORD are unset, and ` +
      `${triedPath} has no ${user.passwordEnv}/E2E_PASSWORD entry. Run \`make stack-seed\` first — it generates ` +
      `and persists the e2e passwords (writes ${triedPath}).`,
  );
}

/**
 * Create a fresh browser context that trusts the e2e self-signed cert AND uses
 * the same baseURL as the playwright config. The default `browser.newContext()`
 * does NOT inherit project-level `use` options (Playwright design choice), so a
 * spec that opens a manual context misses `ignoreHTTPSErrors: true` and every
 * HTTPS request fails the cert check — the native-federation manifest fetch is
 * the first casualty. Specs that need multiple users in parallel (the cross-user
 * isolation matrix) MUST call this instead of `browser.newContext()`.
 */
export async function newE2eContext(browser: Browser): Promise<BrowserContext> {
  return await browser.newContext({
    ignoreHTTPSErrors: true,
    baseURL: process.env.E2E_BASE_URL ?? 'https://host.docker.internal:8443',
  });
}

/**
 * Drive the federated login form and wait for `hug.session` in localStorage.
 *
 * @cluster-only — this helper hits a LIVE login remote + host shell, so it is
 * only exercised by scenarios tagged `@cluster` today (wave 2b ships dark). It
 * is written now so a later wave can un-tag a feature without rewriting steps.
 *
 * The host shell renders the login micro-frontend; on success the SessionService
 * writes `hug.session` (see set()/broadcast()) and the BFF sets the HttpOnly
 * `bff_` cookie via Set-Cookie. We wait for the `hug.session` key to carry the
 * identity so a follow-up guarded navigation doesn't race the write — the
 * browser holds NO bearer of any kind post-cutover, so `bffToken` never appears.
 */
export async function login(page: Page, user: SeedUser): Promise<void> {
  await page.goto('/login', { waitUntil: 'domcontentloaded' });
  // The login remote exposes its form via formControlName selectors (the public
  // selector contract shared across the HugMesh UIs).
  await page.locator('input[formControlName="username"]').waitFor({ state: 'visible', timeout: 15_000 });
  await page.fill('input[formControlName="username"]', user.username);
  await page.fill('input[formControlName="password"]', passwordFor(user));
  await page.click('button.login-btn');
  await page.waitForURL((url) => !url.pathname.startsWith('/login'), { timeout: 60_000 });
  await page.waitForFunction(
    () => {
      const raw = window.localStorage.getItem('hug.session');
      if (!raw) return false;
      try {
        return Boolean(JSON.parse(raw).id);
      } catch {
        return false;
      }
    },
    undefined,
    { timeout: 15_000 },
  );
}

/**
 * Seed a {@link HugSession} directly into localStorage WITHOUT a Casdoor round
 * trip. Mirrors the shape SessionService.set() writes, so the role-tier signals
 * (isUser/isMod/isAdmin) and the mastodonDomainLocked signal behave exactly as
 * in production. Used by the offline/dark scenarios that assert pure client-side
 * gating (skip-link focus, role-tier visibility, disabled+helptext) without
 * needing the BFF. NOTE: this seeds ONLY the non-secret metadata — it carries
 * no HttpOnly `bff_` cookie, so a seeded (non-`login()`) session cannot pass the
 * server-side @PreAuthorize gates, only the client-side role-tier gating.
 */
export async function seedSession(page: Page, user: SeedUser): Promise<void> {
  const session = {
    id: `${user.provider}:${user.username}@example.test`,
    label: user.username,
    provider: user.provider,
    roles: user.roles,
    registrationComplete: user.registered ?? true,
  };
  await page.addInitScript(
    ([key, value]) => {
      window.localStorage.setItem(key, value);
    },
    ['hug.session', JSON.stringify(session)] as const,
  );
  await seedRealSession(page, user);
}

/**
 * Give a seeded persona a REAL gateway session too (hugmesh-generator#618).
 *
 * Against a live gateway the hug.session mirror alone mounts no remote: the
 * gateway serves each remoteEntry.json only to a request that carries a real
 * `bff_` session cookie, so a seeded row could never load the remote behind it.
 * With E2E_SEED_REAL_SESSION=1 the persona is also signed in through the
 * gateway's native POST /bff/login on this page's own context, so the HttpOnly
 * cookie lands in the cookie jar the page uses. Off by default: the offline
 * scenarios still need no BFF. A non-200 fails the step by name rather than
 * leaving a page that looks signed in and loads nothing.
 */
async function seedRealSession(page: Page, user: SeedUser): Promise<void> {
  if (process.env['E2E_SEED_REAL_SESSION'] !== '1') return;
  const res = await page.context().request.post('/bff/login', {
    data: { username: user.username, password: passwordFor(user) },
  });
  if (res.status() !== 200) {
    throw new Error(
      `E2E_SEED_REAL_SESSION=1: POST /bff/login for "${user.username}" answered ${res.status()}. ` +
        'The persona must exist on this stack: run `make stack-seed` (hugmesh-generator) first.',
    );
  }
}

/** Clear the session — used between role swaps so a stale identity doesn't carry
 *  into the next scenario's guard check. */
export async function clearSession(page: Page): Promise<void> {
  await page.evaluate(() => window.localStorage.removeItem('hug.session'));
}
