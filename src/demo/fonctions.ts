import type { Fonctions } from "./espace";

/** Remplace les fonctions du serveur : paiement simulé, livreur choisi par la base, direct enregistré. */
const base = async () => (await import("@/integrations/supabase/client")).supabase;
const moi = async () => {
  const { data } = await (await base()).auth.getUser();
  if (!data.user) throw new Error("Choisissez d'abord un rôle.");
  return data.user.id;
};
const verifier = <T>({ data, error }: { data: T; error: { message: string } | null }) => {
  if (error) throw new Error(error.message);
  return data;
};

export const fonctions: Fonctions = {
  "paystack-initialize": async ({ orderIds }) => {
    const reference = verifier(await (await base()).rpc("payer_commandes", { p_commandes: orderIds, p_acheteur: await moi() }));
    return { authorization_url: `/confirmation-paiement?reference=${reference}` };
  },
  "assign-courier": async ({ orderId }) => ({ courierId: verifier(await (await base()).rpc("assigner_livreur", { p_commande: orderId })) }),
  "confirm-reception": async ({ orderId }) => ({ success: verifier(await (await base()).rpc("confirmer_reception", { p_commande: orderId, p_acheteur: await moi() })) }),
  "admin-backfill-payments": async ({ limit }) => verifier(await (await base()).rpc("regulariser_paiements", { p_limite: limit })),
  "manage-live-stream": async ({ action, liveStreamId, data }) => {
    const t = (await base()).from("live_streams");
    if (action === "start") {
      const liveStream = verifier(
        await t
          .insert({ titre: data.titre, description: data.description, shop_id: data.shopId, vendeur_id: await moi(), statut: "en_cours", agora_channel_id: data.canal, started_at: new Date().toISOString() })
          .select()
          .single(),
      );
      return { liveStream };
    }
    if (action === "end") return verifier(await t.update({ statut: "terminé", ended_at: new Date().toISOString(), viewers_count: 0 }).eq("id", liveStreamId).select());
    const { data: l } = await t.select("viewers_count").eq("id", liveStreamId).single();
    return verifier(await (await base()).from("live_streams").update({ viewers_count: Math.max(0, (l?.viewers_count ?? 0) + (action === "join" ? 1 : -1)) }).eq("id", liveStreamId).select());
  },
};
