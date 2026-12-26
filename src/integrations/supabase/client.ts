import { createClient } from "@supabase/supabase-js";
import type { Database } from "./types";
import { brancher } from "@/demo/espace";
import { fonctions } from "@/demo/fonctions";

// Adresse et clé publique : voir le fichier .env
const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL;
const SUPABASE_PUBLISHABLE_KEY = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;

// Pas de compte à créer : chaque navigateur reçoit un numéro secret, donc un espace privé.
const numero = () => {
  let v = localStorage.getItem("bokatrade-visiteur");
  if (!v) localStorage.setItem("bokatrade-visiteur", (v = crypto.randomUUID()));
  return v;
};
const entetes = { "x-visiteur": numero() };

// L'espace est préparé une seule fois, avant la première lecture
let pret: Promise<unknown> | null = null;
const preparer = () =>
  (pret ??= fetch(`${SUPABASE_URL}/rest/v1/rpc/preparer`, {
    method: "POST",
    headers: { apikey: SUPABASE_PUBLISHABLE_KEY, "Content-Type": "application/json", "Content-Profile": "bokatrade", ...entetes },
    body: "{}",
  })
    .then((r) => {
      if (!r.ok) throw new Error("Espace indisponible");
    })
    .catch((e) => {
      pret = null;
      throw e;
    }));

const client = createClient<Database, "bokatrade">(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  db: { schema: "bokatrade" },
  global: {
    headers: { ...entetes, Authorization: `Bearer ${SUPABASE_PUBLISHABLE_KEY}` },
    fetch: async (url, options) => (await preparer(), fetch(url, options)),
  },
  auth: { persistSession: false, autoRefreshToken: false },
});

// Comptes, fichiers et fonctions sont remplacés par leur version de démonstration
export const supabase = brancher(client, "bokatrade", fonctions);
