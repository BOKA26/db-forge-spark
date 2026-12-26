export const NOM = "BokaTrade";
export const ROLES: Record<string, { titre: string; texte: string; chemin: string }> = {
  acheteur: { titre: "Acheteur", texte: "Commander, payer (simulation), suivre la livraison", chemin: "/dashboard-acheteur" },
  vendeur: { titre: "Vendeur", texte: "Gérer la boutique, les produits et les ventes", chemin: "/dashboard-vendeur" },
  livreur: { titre: "Livreur", texte: "Accepter et terminer les livraisons", chemin: "/dashboard-livreur" },
  admin: { titre: "Administrateur", texte: "Vérifier les boutiques, suivre les paiements", chemin: "/admin/dashboard" },
};
