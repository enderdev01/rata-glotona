// Online ranking for the web build. The game calls rata.run(), rata.over() and rata.board()
// (web_call in godot/scripts/main.gd); the API lives in src/index.ts.
"use strict";
(() => {
	const read = (k) => {
		try {
			return localStorage.getItem(k);
		} catch {
			return null;
		}
	};
	const write = (k, v) => {
		try {
			localStorage.setItem(k, v);
		} catch {}
	};
	let player = read("rata.player");
	if (!player) write("rata.player", (player = crypto.randomUUID()));

	// Same local date as today_key() in the game, so "Reto de hoy" matches the daily levels being played.
	const today = () => {
		const d = new Date();
		return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
	};
	const fmt = (n) => n.toLocaleString("es");
	const points = (n) => `${fmt(n)} ${n === 1 ? "punto" : "puntos"}`;

	async function api(path, body) {
		const res = await fetch(
			`/api/${path}`,
			body
				? {
						method: "POST",
						headers: { "content-type": "application/json" },
						body: JSON.stringify(body),
					}
				: undefined,
		);
		const data = await res.json().catch(() => ({}));
		if (!res.ok)
			throw Object.assign(new Error(data.error || String(res.status)), { status: res.status });
		return data;
	}

	const el = (tag, props = {}, ...kids) => {
		const e = Object.assign(document.createElement(tag), props);
		e.append(...kids);
		return e;
	};

	// ---- loading screen: the rat runs along the bar to a burger while Godot downloads the game.
	// Godot's own overlay (#status in index.html) keeps the real progress in <progress> attributes and is removed when the game starts.
	(() => {
		const status = document.getElementById("status");
		const progress = document.getElementById("status-progress");
		const notice = document.getElementById("status-notice");
		if (!status || !progress || !notice) return;
		const rat = el(
			"div",
			{ className: "rata-load-rat" },
			el("div", { className: "rata-load-strip" }),
		);
		const fill = el("div", { className: "rata-load-fill" });
		const bar = el(
			"div",
			{
				className: "rata-load-bar",
				role: "progressbar",
				ariaLabel: "Carga del juego",
				ariaValueMin: "0",
				ariaValueMax: "100",
				ariaValueNow: "0",
			},
			fill,
		);
		const label = el("p", { className: "rata-load-label", textContent: "Cargando…" });
		const loader = el(
			"div",
			{ id: "rata-loading", className: "rata-ui" },
			el("h1", { className: "rata-load-title" }, "Rata ", el("span", { textContent: "Glotona" })),
			el("p", {
				className: "rata-load-sub",
				textContent: "La cocina cerró. Las hamburguesas siguen ahí.",
			}),
			el("div", { className: "rata-load-run" }, rat, el("div", { className: "rata-load-burger" })),
			bar,
			label,
		);
		document.body.append(loader);

		// Godot retries a failed download without saying so: tell the player when nothing has moved for a while.
		const STALL_MS = 15000;
		let stall = 0;
		const watch = () => {
			clearTimeout(stall);
			stall = setTimeout(() => {
				label.textContent = "La conexión va lenta. Si no avanza, recarga la página.";
			}, STALL_MS);
		};
		watch();
		new MutationObserver(() => {
			const max = Number(progress.getAttribute("max")) || 0;
			const p = max > 0 ? Math.min(1, Number(progress.getAttribute("value")) / max) : 0;
			const pct = Math.floor(p * 100);
			rat.style.setProperty("--p", String(p));
			fill.style.setProperty("--p", String(p));
			bar.ariaValueNow = String(pct);
			loader.classList.toggle("ate", p >= 1);
			label.textContent =
				p >= 1 ? "Preparando la cocina…" : max > 0 ? `Cargando… ${pct}\u00a0%` : "Cargando…";
			if (p < 1) watch();
			else clearTimeout(stall);
		}).observe(progress, { attributes: true, attributeFilter: ["value", "max"] });

		// An error shows Godot's notice instead; a started game removes #status, and the loader fades over the first frame.
		const end = new MutationObserver(() => {
			if (notice.style.display === "block") {
				clearTimeout(stall);
				end.disconnect();
				loader.remove();
			} else if (!status.isConnected) {
				clearTimeout(stall);
				end.disconnect();
				loader.classList.add("out");
				loader.addEventListener("transitionend", () => loader.remove(), { once: true });
				setTimeout(() => loader.remove(), 600); // no transitionend under reduced motion
			}
		});
		end.observe(document.body, { childList: true });
		end.observe(notice, { attributes: true, attributeFilter: ["style"] });
	})();

	// ---- markup
	const title = el("h2", { id: "rata-title" }, "Ranking");
	const lead = el("p", { className: "rata-lead" });
	const tabAll = el("button", { type: "button", role: "tab", textContent: "Siempre" });
	const tabDay = el("button", { type: "button", role: "tab", textContent: "Reto de hoy" });
	const tabs = el("div", { className: "rata-tabs", role: "tablist" }, tabAll, tabDay);
	const list = el("ol", { className: "rata-list", ariaLive: "polite" });
	const me = el("p", { className: "rata-me" });
	const input = el("input", {
		name: "name",
		required: true,
		minLength: 2,
		maxLength: 12,
		autocomplete: "nickname",
		enterKeyHint: "done",
		spellcheck: false,
	});
	const nameError = el("p", { className: "rata-error", role: "alert" });
	const form = el(
		"form",
		{ className: "rata-name" },
		el("label", {}, "Tu nombre en el ranking", input),
		el("button", { type: "submit", className: "rata-primary", textContent: "Guardar" }),
		nameError,
	);
	const rename = el("button", {
		type: "button",
		className: "rata-link",
		textContent: "Cambiar nombre",
	});
	const close = el("button", {
		type: "button",
		className: "rata-close",
		textContent: "Volver al juego",
	});
	const dialog = el(
		"dialog",
		{ id: "rata-board", className: "rata-ui" },
		title,
		lead,
		form,
		tabs,
		list,
		me,
		el(
			"p",
			{ className: "rata-note" },
			"Tu nombre y tu puntuación se publican en este ranking. ",
			rename,
		),
		close,
	);
	dialog.setAttribute("aria-labelledby", "rata-title");
	// focus lands on the dialog itself, so opening it with a click or a tap shows no focus ring
	dialog.tabIndex = -1;
	dialog.autofocus = true;
	const toast = el("div", { id: "rata-toast", className: "rata-ui", role: "status" });
	const rotate = el(
		"div",
		{ id: "rata-rotate", className: "rata-ui" },
		el("p", {}, "Gira el teléfono para jugar"),
	);
	document.body.append(dialog, toast, rotate);

	// ---- state
	let run = null; // promise of the server's token for the game in progress
	let runDaily = false;
	let runDay = today();
	let pending = null; // a finished game waiting for the player to choose a name

	function showToast(text) {
		toast.textContent = text;
		toast.classList.add("on");
		clearTimeout(showToast.t);
		showToast.t = setTimeout(() => toast.classList.remove("on"), 4000);
	}

	// While the name is asked for, the board waits: on a phone in landscape both do not fit.
	function setForm(open) {
		form.hidden = !open;
		tabs.hidden = list.hidden = me.hidden = open;
		rename.hidden = open || !read("rata.name");
		nameError.textContent = "";
		if (open) {
			input.value = read("rata.name") || "";
			input.focus();
		}
	}

	async function load(daily, day = today()) {
		tabAll.setAttribute("aria-selected", String(!daily));
		tabDay.setAttribute("aria-selected", String(daily));
		list.replaceChildren(el("li", { className: "rata-empty", textContent: "Cargando…" }));
		try {
			const q = new URLSearchParams({ board: daily ? "daily" : "all", day, player });
			const data = await api(`scores?${q}`);
			if (!data.top.length) {
				list.replaceChildren(
					el("li", {
						className: "rata-empty",
						textContent: daily
							? "Nadie ha jugado el reto de hoy todavía."
							: "Todavía no hay puntuaciones.",
					}),
				);
			} else {
				list.replaceChildren(
					...data.top.map((r, i) =>
						el(
							"li",
							{ className: r.me ? "mine" : "" },
							el("span", { className: "rank", textContent: `${i + 1}` }),
							el("span", { className: "who", textContent: r.name }),
							el("span", { className: "lvl", textContent: `nivel ${r.level}` }),
							el("span", { className: "pts", textContent: fmt(r.score) }),
						),
					),
				);
			}
			me.textContent = data.me?.rank
				? `Vas ${data.me.rank}.º de ${fmt(data.players)} con ${points(data.me.score)}.`
				: "";
		} catch {
			list.replaceChildren(
				el("li", {
					className: "rata-empty",
					textContent: "No se pudo cargar el ranking. Revisa tu conexión.",
				}),
			);
			me.textContent = "";
		}
	}

	function open({ daily, day, heading = "Ranking", text = "", askName = false }) {
		title.textContent = heading;
		lead.textContent = text;
		lead.hidden = !text;
		close.textContent = askName ? "Seguir sin guardar" : "Volver al juego";
		if (!dialog.open) dialog.showModal();
		setForm(askName);
		return askName ? undefined : load(daily, day);
	}

	async function submit(game, name) {
		const token = await game.run;
		if (!token) throw new Error("offline");
		return api("scores", { run: token, player, name, score: game.score, level: game.level });
	}

	const failText = (e) =>
		!e.status
			? "Sin conexión: esta partida no entró en el ranking."
			: e.message === "name"
				? "Ese nombre no vale. Prueba con otro de 2 a 12 letras o números."
				: "Esta partida no se pudo guardar en el ranking.";

	form.addEventListener("submit", async (ev) => {
		ev.preventDefault();
		const name = input.value.replace(/\s+/g, " ").trim();
		if (!pending) {
			// changing the name only affects the next games
			write("rata.name", name);
			setForm(false);
			return;
		}
		try {
			const res = await submit(pending, name);
			write("rata.name", name);
			pending = null;
			setForm(false);
			close.textContent = "Volver al juego";
			lead.hidden = true;
			void load(res.daily, res.day);
		} catch (e) {
			nameError.textContent = failText(e);
			if (e.message !== "name") pending = null;
		}
	});
	rename.addEventListener("click", () => setForm(true));
	tabAll.addEventListener("click", () => load(false));
	tabDay.addEventListener("click", () => load(true, runDaily ? runDay : today()));
	close.addEventListener("click", () => dialog.close());
	dialog.addEventListener("close", () => {
		pending = null;
		document.getElementById("canvas")?.focus();
	});

	window.rata = {
		run(daily, day) {
			runDaily = daily;
			runDay = day;
			run = api("runs", { daily, day })
				.then((r) => r.run)
				.catch(() => null);
		},
		over(score, level) {
			if (score < 1 || !run) return;
			const game = { run, score, level };
			run = null;
			const name = read("rata.name");
			if (!name) {
				pending = game;
				void open({
					daily: runDaily,
					day: runDay,
					heading: `¡${points(score)}!`,
					text: "Pon tu nombre para entrar en el ranking.",
					askName: true,
				});
				return;
			}
			submit(game, name).then(
				(res) =>
					showToast(`Puesto ${res.rank} en el ranking${res.daily ? " del reto de hoy" : ""}`),
				(e) => showToast(failText(e)),
			);
		},
		board(daily) {
			void open({ daily, day: daily ? runDay : today() });
		},
	};
})();
