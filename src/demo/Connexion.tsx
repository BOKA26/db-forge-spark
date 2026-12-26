import { useState } from "react";
import { Link } from "react-router-dom";
import { ArrowRight, Loader2 } from "lucide-react";
import { toast } from "sonner";
import { entrer } from "./espace";
import { NOM, ROLES } from "./roles";

/** Remplace la page de connexion : un clic suffit pour essayer chaque rôle. */
export default function Connexion() {
  const [choix, setChoix] = useState<string | null>(null);
  const aller = async (role: string) => {
    setChoix(role);
    try {
      await entrer(role);
      window.location.assign(ROLES[role].chemin);
    } catch (e) {
      toast.error((e as Error).message);
      setChoix(null);
    }
  };
  return (
    <main className="min-h-screen bg-background text-foreground flex items-center justify-center px-4 py-12">
      <div className="w-full max-w-xl">
        <h1 className="text-3xl font-bold">Essayer {NOM}</h1>
        <p className="mt-2 text-muted-foreground">
          Choisissez un rôle. Aucun compte à créer : cet espace n'est visible que par vous et vous pouvez changer de rôle à tout moment.
        </p>
        <ul className="mt-8 divide-y divide-border border-y border-border">
          {Object.entries(ROLES).map(([r, { titre, texte }]) => (
            <li key={r}>
              <button
                onClick={() => aller(r)}
                disabled={!!choix}
                className="w-full flex items-center justify-between gap-4 py-4 text-left hover:text-primary focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary disabled:opacity-60"
              >
                <span>
                  <span className="block font-semibold text-lg">{titre}</span>
                  <span className="block text-sm text-muted-foreground">{texte}</span>
                </span>
                {choix === r ? <Loader2 className="h-5 w-5 animate-spin shrink-0" /> : <ArrowRight className="h-5 w-5 shrink-0" />}
              </button>
            </li>
          ))}
        </ul>
        <Link to="/" className="mt-6 inline-block text-sm underline underline-offset-4">Retour à l'accueil</Link>
      </div>
    </main>
  );
}
