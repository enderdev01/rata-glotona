import { exports } from "cloudflare:workers";
import { expect, it } from "vite-plus/test";

const post = (path: string, body: unknown) =>
	exports.default.fetch(`https://example.com/api/${path}`, {
		method: "POST",
		// a fresh client address per request keeps the per-IP rate limit out of these tests
		headers: { "content-type": "application/json", "cf-connecting-ip": crypto.randomUUID() },
		body: JSON.stringify(body),
	});

const today = new Date().toISOString().slice(0, 10);

async function run(daily = false): Promise<string> {
	const res = await post("runs", { daily, day: today });
	expect(res.status).toBe(200);
	return ((await res.json()) as { run: string }).run;
}

it("ranks a submitted score and lists it on both boards", async () => {
	const id = await run(true);
	const res = await post("scores", {
		run: id,
		player: "player-aaaa",
		name: "Ratón",
		score: 1500,
		level: 1,
	});
	expect(res.status).toBe(200);
	expect(await res.json()).toMatchObject({ rank: 1, score: 1500, daily: true, day: today });

	const all = await exports.default.fetch(
		"https://example.com/api/scores?board=all&player=player-aaaa",
	);
	expect(await all.json()).toMatchObject({
		top: [{ name: "Ratón", score: 1500, level: 1, me: true }],
		players: 1,
		me: { rank: 1 },
	});
	const daily = await exports.default.fetch(
		`https://example.com/api/scores?board=daily&day=${today}`,
	);
	expect(((await daily.json()) as { top: unknown[] }).top).toHaveLength(1);
});

it("keeps each player's best score and orders players by it", async () => {
	for (const [player, score] of [
		["player-bbbb", 900],
		["player-cccc", 2000],
		["player-bbbb", 2500],
	] as const) {
		const res = await post("scores", {
			run: await run(),
			player,
			name: player.slice(-4),
			score,
			level: 1,
		});
		expect(res.status).toBe(200);
	}
	const res = await exports.default.fetch(
		"https://example.com/api/scores?board=all&player=player-cccc",
	);
	const body = (await res.json()) as {
		top: { name: string; score: number }[];
		me: { rank: number };
	};
	const mine = body.top.filter((r) => r.name === "bbbb" || r.name === "cccc");
	expect(mine.map((r) => [r.name, r.score])).toEqual([
		["bbbb", 2500],
		["cccc", 2000],
	]);
	expect(body.me.rank).toBe(body.top.findIndex((r) => r.name === "cccc") + 1);
});

it("rejects a reused run, an impossible score and a bad name", async () => {
	const id = await run();
	expect(
		(await post("scores", { run: id, player: "player-dddd", name: "Rata", score: 100, level: 1 }))
			.status,
	).toBe(200);
	expect(
		(await post("scores", { run: id, player: "player-dddd", name: "Rata", score: 100, level: 1 }))
			.status,
	).toBe(409);
	expect(
		(
			await post("scores", {
				run: await run(),
				player: "player-dddd",
				name: "Rata",
				score: 9_999_999,
				level: 2,
			})
		).status,
	).toBe(422);
	// level 50 needs at least 196 s of play
	expect(
		(
			await post("scores", {
				run: await run(),
				player: "player-dddd",
				name: "Rata",
				score: 100,
				level: 50,
			})
		).status,
	).toBe(422);
	expect(
		(
			await post("scores", {
				run: await run(),
				player: "player-dddd",
				name: "P0LL4",
				score: 100,
				level: 1,
			})
		).status,
	).toBe(400);
	expect(
		(
			await post("scores", {
				run: await run(),
				player: "player-dddd",
				name: "<b>x</b>",
				score: 100,
				level: 1,
			})
		).status,
	).toBe(400);
	expect((await post("runs", { daily: true, day: "2001-01-01" })).status).toBe(400);
});
