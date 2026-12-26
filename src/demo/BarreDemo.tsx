import { useEffect, useState } from "react";
import { supabase } from "@/integrations/supabase/client";
import { entrer } from "./espace";
import { ROLES } from "./roles";

/** Rappelle que c'est une démonstration et permet de changer de rôle. */
export const BarreDemo = () => {
  const [role, setRole] = useState("");
  useEffect(() => {
    const { data } = supabase.auth.onAuthStateChange((_e, s) => setRole((s?.user.app_metadata.role as string) ?? ""));
    return () => data.subscription.unsubscribe();
  }, []);
  const changer = async (r: string) => {
    await entrer(r);
    window.location.assign(ROLES[r].chemin);
  };
  return (
    <div className="relative z-[60] flex flex-wrap items-center justify-center gap-x-3 gap-y-1 bg-foreground px-3 py-1.5 text-xs text-background print:hidden">
      <span>Démonstration : données fictives, paiements simulés.</span>
      <label className="flex items-center gap-1.5">
        Vous êtes
        <select
          value={role}
          onChange={(e) => changer(e.target.value)}
          className="rounded border border-background/40 bg-foreground px-1.5 py-1 text-background"
        >
          {!role && <option value="">Visiteur</option>}
          {Object.entries(ROLES).map(([r, x]) => (
            <option key={r} value={r}>{x.titre}</option>
          ))}
        </select>
      </label>
    </div>
  );
};
