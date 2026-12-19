import { bindings, defineConfig } from "cf/config";
import * as entrypoint from "./src/index.ts" with { type: "cf-worker" };

export default defineConfig({
	worker: {
		name: "rata-glotona",
		compatibilityDate: "2026-12-08",
		entrypoint,
		env: {
			ASSETS: bindings.assets(),
			DB: bindings.d1({ name: "rata-glotona" }),
			// score posts per IP: 20 a minute is several games a minute, far more than anyone plays
			LIMIT: bindings.rateLimit({ namespace: "1001", simple: { limit: 20, period: 60 } }),
		},
	},
});
