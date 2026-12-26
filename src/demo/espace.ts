import type { Session, SupabaseClient, User } from "@supabase/supabase-js";

/** Version de démonstration des comptes : on choisit un personnage, sans mot de passe ni e-mail. */
type Personne = { role: string; id: string; nom: string; email: string };
export type Fonctions = Record<string, (corps: any) => Promise<unknown>>;
type Ecouteur = (evenement: string, session: Session | null) => void;

const SANS_COMPTE = new Error("Démonstration : il n'y a pas de mot de passe ici. Choisissez un rôle sur la page de connexion.");
let entrerDans: ((role: string) => Promise<void>) | null = null;
/** Entre dans l'espace avec le rôle choisi. */
export const entrer = (role: string) => entrerDans!(role);

/** Réduit une photo dans le navigateur ; elle est gardée dans l'espace privé du visiteur. */
const reduire = async (fichier: Blob, cote = 700): Promise<string> => {
  const img = await createImageBitmap(fichier);
  const k = Math.min(1, cote / Math.max(img.width, img.height));
  const c = document.createElement("canvas");
  c.width = Math.round(img.width * k);
  c.height = Math.round(img.height * k);
  const g = c.getContext("2d")!;
  g.fillStyle = "#fff";
  g.fillRect(0, 0, c.width, c.height);
  g.drawImage(img, 0, 0, c.width, c.height);
  for (let q = 0.8; q > 0.3; q -= 0.15) {
    const url = c.toDataURL("image/jpeg", q);
    if (url.length < 60_000) return url;
  }
  if (cote < 250) throw new Error("Image trop lourde");
  return reduire(fichier, Math.round(cote * 0.7));
};
const PIECE = "/demo/piece.svg";

export const brancher = <T extends SupabaseClient<any, any, any>>(client: T, cle: string, fonctions: Fonctions): T => {
  const lire = (): User | null => JSON.parse(localStorage.getItem(`${cle}-role`) ?? "null");
  const ecouteurs = new Set<Ecouteur>();
  const session = () => {
    const user = lire();
    return user && ({ user, access_token: "", refresh_token: "", token_type: "bearer", expires_in: 3600 } as Session);
  };
  const annoncer = (e: string) => ecouteurs.forEach((f) => f(e, session()));
  const garder = (u: User | null) => (u ? localStorage.setItem(`${cle}-role`, JSON.stringify(u)) : localStorage.removeItem(`${cle}-role`));

  entrerDans = async (role) => {
    const { data, error } = await client.rpc("personnes");
    const p = (data as Personne[] | null)?.find((x) => x.role === role);
    if (error || !p) throw new Error("Espace indisponible, réessayez dans un instant.");
    garder({
      id: p.id,
      email: p.email,
      app_metadata: { role },
      user_metadata: { nom: p.nom, nom_complet: p.nom, full_name: p.nom },
      aud: "authenticated",
      created_at: new Date().toISOString(),
    } as User);
    annoncer("SIGNED_IN");
  };

  const refus = async () => ({ data: { user: null, session: null }, error: SANS_COMPTE });
  const auth = {
    getUser: async () => ({ data: { user: lire() }, error: null }),
    getSession: async () => ({ data: { session: session() }, error: null }),
    onAuthStateChange: (f: Ecouteur) => {
      ecouteurs.add(f);
      setTimeout(() => ecouteurs.has(f) && f("INITIAL_SESSION", session()));
      return { data: { subscription: { unsubscribe: () => ecouteurs.delete(f) } } };
    },
    signOut: async () => (garder(null), annoncer("SIGNED_OUT"), { error: null }),
    updateUser: async (m: { data?: object; password?: string }) => {
      const u = lire();
      if (!u || m.password) return { data: { user: u }, error: SANS_COMPTE };
      u.user_metadata = { ...u.user_metadata, ...m.data };
      garder(u);
      annoncer("USER_UPDATED");
      return { data: { user: u }, error: null };
    },
    signInWithPassword: refus,
    signUp: refus,
    resetPasswordForEmail: refus,
  };

  const fichiers = new Map<string, string>();
  const storage = {
    from: (dossier: string) => ({
      upload: async (chemin: string, fichier: File) => {
        try {
          // Les pièces d'identité ne sont jamais envoyées ni gardées
          const prive = dossier === "identity-documents";
          if (!prive && !fichier.type.startsWith("image/")) throw new Error("Démonstration : seules les images sont acceptées.");
          fichiers.set(`${dossier}/${chemin}`, prive ? PIECE : await reduire(fichier));
          return { data: { path: chemin }, error: null };
        } catch (e) {
          return { data: null, error: e as Error };
        }
      },
      getPublicUrl: (chemin: string) => ({ data: { publicUrl: fichiers.get(`${dossier}/${chemin}`) ?? "" } }),
      remove: async (chemins: string[]) => (chemins.forEach((x) => fichiers.delete(`${dossier}/${x}`)), { data: [], error: null }),
    }),
  };

  const functions = {
    invoke: async (nom: string, { body }: { body?: unknown } = {}) => {
      try {
        if (!fonctions[nom]) throw new Error("Fonction absente de la démonstration.");
        return { data: await fonctions[nom](body), error: null };
      } catch (e) {
        return { data: null, error: e instanceof Error ? e : new Error((e as { message?: string })?.message ?? "Action impossible") };
      }
    },
  };

  // Un seul visiteur par espace : les pages relisent la base, sans canal en direct
  const canal: any = { on: () => canal, subscribe: () => canal, unsubscribe: async () => "ok" };
  const remplacer = { auth, storage, functions, channel: () => canal, removeChannel: async () => "ok" };
  for (const [k, value] of Object.entries(remplacer)) Object.defineProperty(client, k, { value, configurable: true });
  return client;
};
