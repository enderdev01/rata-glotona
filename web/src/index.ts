import { env } from "cloudflare:workers";

// Rata Glotona on the web: the Godot export in public/ is served as static assets; this Worker adds the online
// ranking (D1) and serves the engine's .wasm, which ships gzipped because Workers assets stop at 25 MiB per file.

const SCHEMA = [
	"CREATE TABLE IF NOT EXISTS runs (id TEXT PRIMARY KEY, daily INTEGER NOT NULL, day TEXT NOT NULL, started INTEGER NOT NULL, used INTEGER NOT NULL DEFAULT 0)",
	"CREATE INDEX IF NOT EXISTS runs_started ON runs (started)",
	"CREATE TABLE IF NOT EXISTS scores (id INTEGER PRIMARY KEY, player TEXT NOT NULL, name TEXT NOT NULL, score INTEGER NOT NULL, level INTEGER NOT NULL, daily INTEGER NOT NULL, day TEXT NOT NULL, created INTEGER NOT NULL)",
	"CREATE INDEX IF NOT EXISTS scores_day ON scores (daily, day, score)",
	"CREATE INDEX IF NOT EXISTS scores_player ON scores (player, score)",
];
const RUN_TTL = 6 * 3600e3; // a run token older than this cannot submit a score
const SECONDS_PER_LEVEL = 4; // no level can be cleared faster than this
const TOP = 20;
const DAY = /^\d{4}-\d{2}-\d{2}$/;
const NAME = /^[\p{L}\p{N} ._-]{2,12}$/u;
// Matched inside the name after lowercasing, removing accents and undoing digit swaps (4 -> a, 0 -> o...).
const BANNED = [
	"puta",
	"puto",
	"mierda",
	"joder",
	"cabron",
	"pendej",
	"verga",
	"polla",
	"marica",
	"zorra",
	"culer",
	"chinga",
	"follar",
	"nazi",
	"hitler",
	"fuck",
	"shit",
	"bitch",
	"cunt",
	"nigg",
	"fag",
	"whore",
	"rape",
	"porn",
	"dick",
	"cock",
	"pussy",
	"slut",
];

type Run = { daily: number; day: string; started: number };
type Body = Record<string, unknown>;

let ready: Promise<unknown> | null = null;
async function db(): Promise<D1Database> {
	ready ??= env.DB.batch(SCHEMA.map((q) => env.DB.prepare(q))).catch((e: unknown) => {
		ready = null;
		throw e;
	});
	await ready;
	return env.DB;
}

const json = (data: unknown, status = 200) =>
	Response.json(data, { status, headers: { "cache-control": "no-store" } });

const utcDay = (t: number) => new Date(t).toISOString().slice(0, 10);

// The game uses the player's local date for the daily challenge; noon UTC of that date is within 36 h of now everywhere.
const dayOk = (day: string) =>
	DAY.test(day) && Math.abs(Date.parse(`${day}T12:00:00Z`) - Date.now()) <= 36 * 3600e3;

// Generous ceiling from the game's scoring (godot/scripts/main.gd): per level, streak-boosted pickups and kills,
// the level bonus (250 x n), time and sweep bonuses, and a boss every 5 levels.
function maxScore(level: number): number {
	let s = 0;
	for (let k = 0; k <= level + 1; k++) s += 12000 + 250 * k + (k > 0 && k % 5 === 0 ? 12000 : 0);
	return s;
}

function cleanName(v: unknown): string | null {
	if (typeof v !== "string") return null;
	const name = v.normalize("NFC").replace(/\s+/g, " ").trim();
	if (!NAME.test(name)) return null;
	const flat = name
		.toLowerCase()
		.normalize("NFD")
		.replace(/\p{M}/gu, "")
		.replace(
			/[0134578@$]/g,
			(c) =>
				({
					"0": "o",
					"1": "i",
					"3": "e",
					"4": "a",
					"5": "s",
					"7": "t",
					"8": "b",
					"@": "a",
					$: "s",
				})[c] ?? c,
		)
		.replace(/[^a-z]/g, "");
	return BANNED.some((w) => flat.includes(w)) ? null : name;
}

async function newRun(b: Body): Promise<Response> {
	const daily = b.daily === true;
	const now = Date.now();
	const day = daily ? String(b.day) : utcDay(now);
	if (daily && !dayOk(day)) return json({ error: "day" }, 400);
	const id = crypto.randomUUID();
	const d = await db();
	await d.batch([
		d
			.prepare("INSERT INTO runs (id, daily, day, started) VALUES (?, ?, ?, ?)")
			.bind(id, daily ? 1 : 0, day, now),
		d.prepare("DELETE FROM runs WHERE started < ?").bind(now - RUN_TTL),
	]);
	return json({ run: id });
}

async function submit(b: Body): Promise<Response> {
	const name = cleanName(b.name);
	if (!name) return json({ error: "name" }, 400);
	const { player, score, level } = b;
	if (typeof player !== "string" || !/^[\w-]{8,64}$/.test(player))
		return json({ error: "player" }, 400);
	if (!Number.isSafeInteger(score) || !Number.isSafeInteger(level))
		return json({ error: "score" }, 400);
	const pts = score as number;
	const lv = level as number;
	if (pts < 1 || lv < 0 || lv > 999) return json({ error: "score" }, 400);
	const d = await db();
	const run = await d
		.prepare(
			"UPDATE runs SET used = 1 WHERE id = ? AND used = 0 AND started >= ? RETURNING daily, day, started",
		)
		.bind(String(b.run), Date.now() - RUN_TTL)
		.first<Run>();
	if (!run) return json({ error: "run" }, 409);
	const secs = (Date.now() - run.started) / 1000;
	if (pts > maxScore(lv) || secs < (lv - 1) * SECONDS_PER_LEVEL)
		return json({ error: "score" }, 422);
	await d
		.prepare(
			"INSERT INTO scores (player, name, score, level, daily, day, created) VALUES (?, ?, ?, ?, ?, ?, ?)",
		)
		.bind(player, name, pts, lv, run.daily, run.day, Date.now())
		.run();
	const me = await standing(d, run.daily === 1, run.day, player);
	return json({ daily: run.daily === 1, day: run.day, ...me });
}

// The all-time board counts every run; the daily board only the daily challenge of that date.
function scope(daily: boolean, day: string): [string, unknown[]] {
	return daily ? ["daily = 1 AND day = ?", [day]] : ["1 = 1", []];
}

async function standing(d: D1Database, daily: boolean, day: string, player: string) {
	const [w, args] = scope(daily, day);
	const best = await d
		.prepare(`SELECT MAX(score) AS score FROM scores WHERE ${w} AND player = ?`)
		.bind(...args, player)
		.first<{ score: number | null }>();
	if (best?.score == null) return { rank: null, score: null };
	const above = await d
		.prepare(
			`SELECT COUNT(*) AS n FROM (SELECT MAX(score) AS s FROM scores WHERE ${w} GROUP BY player) WHERE s > ?`,
		)
		.bind(...args, best.score)
		.first<{ n: number }>();
	return { rank: (above?.n ?? 0) + 1, score: best.score };
}

async function board(url: URL): Promise<Response> {
	const daily = url.searchParams.get("board") === "daily";
	const day = url.searchParams.get("day") ?? "";
	if (daily && !DAY.test(day)) return json({ error: "day" }, 400);
	const player = url.searchParams.get("player") ?? "";
	const [w, args] = scope(daily, day);
	const d = await db();
	// SQLite takes the bare columns (name, level) from the row that holds MAX(score).
	const [top, count] = await d.batch<{
		player: string;
		name: string;
		score: number;
		level: number;
		n: number;
	}>([
		d
			.prepare(
				`SELECT player, name, MAX(score) AS score, level FROM scores WHERE ${w} GROUP BY player ORDER BY score DESC, name LIMIT ?`,
			)
			.bind(...args, TOP),
		d.prepare(`SELECT COUNT(DISTINCT player) AS n FROM scores WHERE ${w}`).bind(...args),
	]);
	return json({
		top: top.results.map((r) => ({
			name: r.name,
			score: r.score,
			level: r.level,
			me: r.player === player,
		})),
		players: count.results[0]?.n ?? 0,
		me: player ? await standing(d, daily, day, player) : null,
	});
}

async function api(req: Request, url: URL): Promise<Response> {
	const path = url.pathname.slice("/api/".length);
	if (req.method === "GET" && path === "scores") return board(url);
	if (req.method !== "POST" || (path !== "runs" && path !== "scores"))
		return json({ error: "not found" }, 404);
	if (Number(req.headers.get("content-length") ?? 0) > 1024)
		return json({ error: "too large" }, 413);
	const { success } = await env.LIMIT.limit({
		key: req.headers.get("cf-connecting-ip") ?? "local",
	});
	if (!success) return json({ error: "slow down" }, 429);
	const b = await req.json().catch(() => null);
	if (!b || typeof b !== "object" || Array.isArray(b)) return json({ error: "body" }, 400);
	return path === "runs" ? newRun(b as Body) : submit(b as Body);
}

// Serves X.wasm from the X.wasm.gz asset as a gzip-encoded response, keeping the asset's ETag and 304s.
async function gzipped(req: Request, url: URL): Promise<Response> {
	// Only the validators are forwarded: no Accept-Encoding, so the asset comes back as the stored bytes.
	const headers = new Headers();
	for (const h of ["if-none-match", "if-modified-since"]) {
		const v = req.headers.get(h);
		if (v) headers.set(h, v);
	}
	const res = await env.ASSETS.fetch(new URL(`${url.pathname}.gz`, url), { headers });
	if (res.status !== 200) return res;
	const out = new Headers(res.headers);
	out.set("content-type", "application/wasm");
	// The local dev server (Vite) already labels .gz files as gzip and decodes them on the way in.
	if (res.headers.has("content-encoding")) return new Response(res.body, { headers: out });
	out.set("content-encoding", "gzip");
	return new Response(res.body, { headers: out, encodeBody: "manual" });
}

export default {
	async fetch(req: Request): Promise<Response> {
		const url = new URL(req.url);
		if (url.pathname.startsWith("/api/")) {
			return api(req, url).catch((e: unknown) => {
				console.error(e);
				return json({ error: "server" }, 500);
			});
		}
		if (url.pathname.endsWith(".wasm")) return gzipped(req, url);
		return env.ASSETS.fetch(req);
	},
} satisfies ExportedHandler;
