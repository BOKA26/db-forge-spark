create schema bokatrade;
grant usage on schema bokatrade to anon, authenticated, service_role;
create type bokatrade.app_role as enum ('acheteur', 'vendeur', 'livreur', 'admin');
-- Chaque navigateur a son espace privé : son numéro secret arrive dans l'en-tête x-visiteur
create function bokatrade.visiteur() returns uuid language sql stable set search_path = ''
as $$ select case when h ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then h::uuid end
from (select nullif(current_setting('request.headers', true), '')::json ->> 'x-visiteur' as h) x $$;
create table bokatrade.visiteurs (id uuid primary key, vu_le timestamptz not null default now());
alter table bokatrade.visiteurs enable row level security;
-- Numéro stable de chaque personnage de l'espace
create function bokatrade.pid(cle text) returns uuid language sql stable set search_path = '' as $$ select md5(bokatrade.visiteur()::text || ':' || cle)::uuid $$;
create table bokatrade.beta_sellers (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  created_at timestamptz default now() not null,
  nom_complet text not null,
  email text not null,
  telephone text not null,
  nom_entreprise text not null,
  secteur_activite text not null,
  ca_mensuel_range text not null,
  nombre_produits integer,
  ville text not null,
  message text,
  statut text default 'en_attente'::text not null,
  source text default 'landing-vendeurs'::text,
  ip_address text,
  user_agent text,
  admin_notes text,
  date_contact timestamptz,
  date_acceptation timestamptz,
  UNIQUE (visiteur, email),
  PRIMARY KEY (id),
  CHECK ((statut = ANY (ARRAY['en_attente'::text, 'contacte'::text, 'accepte'::text, 'refuse'::text])))
);
create table bokatrade.conversations (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  participant_1_id uuid not null,
  participant_2_id uuid not null,
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null,
  UNIQUE (participant_1_id, participant_2_id),
  PRIMARY KEY (id)
);
create table bokatrade.courier_locations (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  delivery_id uuid not null,
  livreur_id uuid not null,
  latitude numeric(10,8) not null,
  longitude numeric(11,8) not null,
  accuracy numeric,
  heading numeric,
  speed numeric,
  created_at timestamptz default now() not null,
  UNIQUE (delivery_id),
  PRIMARY KEY (id)
);
create table bokatrade.courier_ratings (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  delivery_id uuid not null,
  livreur_id uuid not null,
  acheteur_id uuid not null,
  rating integer not null,
  comment text,
  created_at timestamptz default now() not null,
  updated_at timestamptz default now() not null,
  UNIQUE (delivery_id, acheteur_id),
  PRIMARY KEY (id),
  CHECK (((rating >= 1) AND (rating <= 5)))
);
create table bokatrade.deliveries (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  order_id uuid,
  livreur_id uuid,
  vendeur_id uuid,
  acheteur_id uuid,
  statut text default 'en_attente'::text not null,
  tracking_code text,
  date_assignation timestamptz,
  date_livraison timestamptz,
  created_at timestamptz default now(),
  UNIQUE (order_id),
  PRIMARY KEY (id),
  CHECK (statut in ('en_attente','en_livraison','livré','livrée','annulé'))
);
create table bokatrade.inquiries (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  product_id uuid,
  buyer_name text not null,
  buyer_email text not null,
  buyer_phone text,
  message text not null,
  quantity integer not null,
  created_at timestamptz default now(),
  PRIMARY KEY (id)
);
create table bokatrade.live_streams (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  shop_id uuid,
  vendeur_id uuid not null,
  titre text not null,
  description text,
  statut text default 'planifié'::text not null,
  agora_channel_id text,
  agora_token text,
  viewers_count integer default 0,
  started_at timestamptz,
  ended_at timestamptz,
  thumbnail_url text,
  recorded_url text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  PRIMARY KEY (id),
  CHECK ((statut = ANY (ARRAY['planifié'::text, 'en_cours'::text, 'terminé'::text])))
);
create table bokatrade.live_viewers (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  live_stream_id uuid not null,
  user_id uuid,
  joined_at timestamptz default now(),
  left_at timestamptz,
  created_at timestamptz default now(),
  PRIMARY KEY (id)
);
create table bokatrade.messages (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  conversation_id uuid not null,
  sender_id uuid not null,
  receiver_id uuid not null,
  content text not null,
  is_read boolean default false not null,
  created_at timestamptz default now() not null,
  PRIMARY KEY (id)
);
create table bokatrade.notifications (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  user_id uuid,
  message text not null,
  canal text default 'app'::text,
  lu boolean default false,
  created_at timestamptz default now(),
  lue boolean default false not null,
  PRIMARY KEY (id),
  CHECK ((canal = ANY (ARRAY['email'::text, 'sms'::text, 'app'::text])))
);
create table bokatrade.orders (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  acheteur_id uuid,
  vendeur_id uuid,
  livreur_id uuid,
  produit_id uuid,
  quantite integer default 1 not null,
  montant numeric not null,
  statut text default 'en_attente_paiement'::text not null,
  reference_gateway text,
  created_at timestamptz default now(),
  nom_destinataire text,
  telephone_destinataire text,
  adresse_livraison text,
  PRIMARY KEY (id),
  CHECK ((quantite > 0)),
  CHECK ((montant >= (0)::numeric)),
  CHECK ((statut = ANY (ARRAY['en_attente_paiement'::text, 'fonds_bloques'::text, 'en_attente_livreur'::text, 'en_livraison'::text, 'livré'::text, 'terminé'::text, 'annulé'::text, 'litige'::text])))
);
create table bokatrade.payments (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  order_id uuid,
  montant numeric not null,
  mode text,
  statut text default 'bloqué'::text not null,
  reference_gateway text,
  created_at timestamptz default now(),
  debloque_at timestamptz,
  UNIQUE (order_id),
  PRIMARY KEY (id),
  CHECK ((montant >= (0)::numeric)),
  CHECK ((statut = ANY (ARRAY['bloqué'::text, 'débloqué'::text, 'remboursé'::text])))
);
create table bokatrade.products (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  vendeur_id uuid,
  nom text not null,
  prix numeric not null,
  description text,
  images jsonb default '[]'::jsonb,
  stock integer default 0,
  categorie text,
  statut text default 'actif'::text,
  created_at timestamptz default now(),
  shop_id uuid,
  price_tier_1 numeric,
  price_tier_2 numeric,
  price_tier_3 numeric,
  price_tier_4 numeric,
  sample_price numeric,
  sizes jsonb default '[]'::jsonb,
  colors jsonb default '[]'::jsonb,
  customization_options jsonb default '[]'::jsonb,
  origin_country text default 'CI'::text,
  PRIMARY KEY (id),
  CHECK ((prix >= (0)::numeric)),
  CHECK ((stock >= 0))
);
create table bokatrade.shops (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  vendeur_id uuid not null,
  nom_boutique text not null,
  description text,
  logo_url text,
  adresse text,
  telephone text,
  email text,
  site_web text,
  statut text default 'actif'::text not null,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  document_identite_url text,
  photo_vendeur_url text,
  statut_verification text default 'en_attente'::text,
  raison_rejet text,
  date_verification timestamptz,
  owner_id uuid,
  PRIMARY KEY (id),
  CHECK ((statut_verification = ANY (ARRAY['en_attente'::text, 'verifie'::text, 'rejete'::text])))
);
create table bokatrade.user_roles (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  user_id uuid not null,
  role bokatrade.app_role not null,
  created_at timestamptz default now(),
  is_active boolean default false,
  UNIQUE (user_id, role),
  PRIMARY KEY (id)
);
create table bokatrade.users (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid not null,
  nom text not null,
  email text not null,
  entreprise text,
  pays text,
  telephone text,
  statut text default 'actif'::text,
  created_at timestamptz default now(),
  points integer default 0,
  UNIQUE (visiteur, email),
  PRIMARY KEY (id)
);
create table bokatrade.validations (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid default gen_random_uuid() not null,
  order_id uuid,
  acheteur_ok boolean default false,
  vendeur_ok boolean default false,
  livreur_ok boolean default false,
  updated_at timestamptz default now(),
  UNIQUE (order_id),
  PRIMARY KEY (id)
);
alter table bokatrade.courier_locations add constraint courier_locations_delivery_id_fkey foreign key (delivery_id) references bokatrade.deliveries(id) ON DELETE CASCADE;
create index on bokatrade.courier_locations (delivery_id);
alter table bokatrade.courier_ratings add constraint courier_ratings_acheteur_id_fkey foreign key (acheteur_id) references bokatrade.users(id) ON DELETE CASCADE;
create index on bokatrade.courier_ratings (acheteur_id);
alter table bokatrade.courier_ratings add constraint courier_ratings_delivery_id_fkey foreign key (delivery_id) references bokatrade.deliveries(id) ON DELETE CASCADE;
create index on bokatrade.courier_ratings (delivery_id);
alter table bokatrade.courier_ratings add constraint courier_ratings_livreur_id_fkey foreign key (livreur_id) references bokatrade.users(id) ON DELETE CASCADE;
create index on bokatrade.courier_ratings (livreur_id);
alter table bokatrade.deliveries add constraint deliveries_livreur_id_fkey foreign key (livreur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.deliveries (livreur_id);
alter table bokatrade.deliveries add constraint deliveries_order_id_fkey foreign key (order_id) references bokatrade.orders(id) ON DELETE CASCADE;
create index on bokatrade.deliveries (order_id);
alter table bokatrade.deliveries add constraint deliveries_acheteur_id_fkey foreign key (acheteur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.deliveries (acheteur_id);
alter table bokatrade.deliveries add constraint deliveries_vendeur_id_fkey foreign key (vendeur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.deliveries (vendeur_id);
alter table bokatrade.inquiries add constraint inquiries_product_id_fkey foreign key (product_id) references bokatrade.products(id) on delete cascade;
create index on bokatrade.inquiries (product_id);
alter table bokatrade.live_streams add constraint live_streams_shop_id_fkey foreign key (shop_id) references bokatrade.shops(id) ON DELETE CASCADE;
create index on bokatrade.live_streams (shop_id);
alter table bokatrade.live_viewers add constraint live_viewers_live_stream_id_fkey foreign key (live_stream_id) references bokatrade.live_streams(id) ON DELETE CASCADE;
create index on bokatrade.live_viewers (live_stream_id);
alter table bokatrade.messages add constraint messages_conversation_id_fkey foreign key (conversation_id) references bokatrade.conversations(id) ON DELETE CASCADE;
create index on bokatrade.messages (conversation_id);
alter table bokatrade.notifications add constraint notifications_user_id_fkey foreign key (user_id) references bokatrade.users(id) ON DELETE CASCADE;
create index on bokatrade.notifications (user_id);
alter table bokatrade.orders add constraint orders_livreur_id_fkey foreign key (livreur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.orders (livreur_id);
alter table bokatrade.orders add constraint orders_vendeur_id_fkey foreign key (vendeur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.orders (vendeur_id);
alter table bokatrade.orders add constraint orders_produit_id_fkey foreign key (produit_id) references bokatrade.products(id) ON DELETE SET NULL;
create index on bokatrade.orders (produit_id);
alter table bokatrade.orders add constraint orders_acheteur_id_fkey foreign key (acheteur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.orders (acheteur_id);
alter table bokatrade.payments add constraint payments_order_id_fkey foreign key (order_id) references bokatrade.orders(id) ON DELETE CASCADE;
create index on bokatrade.payments (order_id);
alter table bokatrade.products add constraint products_shop_id_fkey foreign key (shop_id) references bokatrade.shops(id) on delete cascade;
create index on bokatrade.products (shop_id);
alter table bokatrade.products add constraint products_vendeur_id_fkey foreign key (vendeur_id) references bokatrade.users(id) ON DELETE SET NULL;
create index on bokatrade.products (vendeur_id);
alter table bokatrade.user_roles add constraint user_roles_user_id_fkey foreign key (user_id) references bokatrade.users(id) ON DELETE CASCADE;
create index on bokatrade.user_roles (user_id);
alter table bokatrade.validations add constraint validations_order_id_fkey foreign key (order_id) references bokatrade.orders(id) ON DELETE CASCADE;
create index on bokatrade.validations (order_id);
create table bokatrade.contact_submissions (
  visiteur uuid not null default bokatrade.visiteur() references bokatrade.visiteurs(id) on delete cascade,
  id uuid primary key default gen_random_uuid(), name text not null, email text not null, phone text, message text not null, project_type text, created_at timestamptz not null default now());
create function bokatrade.limite() returns trigger language plpgsql security definer set search_path = '' as $$
declare n integer;
begin
  new.visiteur := bokatrade.visiteur();
  if length(new::text) > 320000 then raise exception 'Élément trop lourd pour la démonstration.'; end if;
  if tg_op = 'UPDATE' then return new; end if;
  execute format('select count(*) from bokatrade.%I where visiteur = $1', tg_table_name) into n using new.visiteur;
  if n >= 120 then
    if tg_table_name in ('notifications', 'messages', 'live_viewers', 'contact_submissions', 'inquiries') then
      execute format('delete from bokatrade.%I where id in (select id from bokatrade.%I where visiteur = $1 order by created_at limit 20)', tg_table_name, tg_table_name) using new.visiteur;
    else raise exception 'Limite de la démonstration atteinte : supprimez des éléments pour en ajouter.'; end if;
  end if;
  return new;
end $$;
do $$
declare t text;
begin
  foreach t in array array['beta_sellers','conversations','courier_locations','courier_ratings','deliveries','inquiries','live_streams','live_viewers','messages','notifications','orders','payments','products','shops','user_roles','users','validations','contact_submissions'] loop
    execute format('create index on bokatrade.%I (visiteur)', t);
    execute format('alter table bokatrade.%I enable row level security', t);
    execute format('create policy "son espace" on bokatrade.%I for all to anon, authenticated using (visiteur = (select bokatrade.visiteur())) with check (visiteur = (select bokatrade.visiteur()))', t);
    execute format('grant select, insert, update, delete on bokatrade.%I to anon, authenticated', t);
    execute format('create trigger limite before insert or update on bokatrade.%I for each row execute function bokatrade.limite()', t);
  end loop;
end $$;

create function bokatrade.creer_validation() returns trigger language plpgsql set search_path = '' as $$
begin insert into bokatrade.validations(order_id) values (new.id) on conflict do nothing; return new; end $$;
create trigger creer_validation after insert on bokatrade.orders for each row execute function bokatrade.creer_validation();
create function bokatrade.maj() returns trigger language plpgsql set search_path = '' as $$ begin new.updated_at = now(); return new; end $$;
create trigger maj before update on bokatrade.shops for each row execute function bokatrade.maj();
create trigger maj before update on bokatrade.live_streams for each row execute function bokatrade.maj();
create trigger maj before update on bokatrade.courier_ratings for each row execute function bokatrade.maj();
create function bokatrade.dater_conversation() returns trigger language plpgsql set search_path = '' as $$
begin update bokatrade.conversations set updated_at = now() where id = new.conversation_id; return new; end $$;
create trigger dater_conversation after insert on bokatrade.messages for each row execute function bokatrade.dater_conversation();
-- Séquestre : l'argent n'est libéré que si le livreur a livré ET que l'acheteur confirme
create function bokatrade.liberer_paiement() returns trigger language plpgsql set search_path = '' as $$
begin
  if new.acheteur_ok and (new.livreur_ok or exists (select 1 from bokatrade.deliveries d where d.order_id = new.order_id and d.statut in ('livré','livrée'))) then
    update bokatrade.payments set statut = 'débloqué', debloque_at = now() where order_id = new.order_id and statut = 'bloqué';
    if found then
      insert into bokatrade.notifications(user_id, message) select o.vendeur_id, '💰 Paiement libéré ! Les fonds de votre commande ont été débloqués.' from bokatrade.orders o where o.id = new.order_id;
    end if;
    update bokatrade.orders set statut = 'terminé' where id = new.order_id and statut in ('livré','en_livraison','en_attente_livreur','fonds_bloques');
  end if;
  return new;
end $$;
create trigger liberer_paiement after update on bokatrade.validations for each row execute function bokatrade.liberer_paiement();
create function bokatrade.suivre_livraison() returns trigger language plpgsql set search_path = '' as $$
begin
  if new.statut = 'en_livraison' and old.statut is distinct from new.statut then
    update bokatrade.orders set statut = 'en_livraison' where id = new.order_id and statut in ('fonds_bloques','en_attente_livreur');
  end if;
  if new.statut in ('livré','livrée') and old.statut not in ('livré','livrée') then
    update bokatrade.validations set livreur_ok = true, updated_at = now() where order_id = new.order_id;
    update bokatrade.orders set statut = 'livré' where id = new.order_id and statut in ('en_livraison','en_attente_livreur','fonds_bloques');
    insert into bokatrade.notifications(user_id, message) values (new.acheteur_id, '📦 Votre commande a été livrée ! Confirmez la réception pour finaliser la transaction.');
  end if;
  return new;
end $$;
create trigger suivre_livraison after update on bokatrade.deliveries for each row execute function bokatrade.suivre_livraison();
-- Notes des livreurs (pages d'administration)
create view bokatrade.courier_stats with (security_invoker = true) as
  select u.id as courier_id, u.nom as courier_name, count(distinct d.id) as total_deliveries,
    count(distinct d.id) filter (where d.statut in ('livré','livrée')) as completed_deliveries,
    round(avg(r.rating), 1) as average_rating, count(distinct r.id) as total_ratings
  from bokatrade.users u join bokatrade.user_roles ur on ur.user_id = u.id and ur.role = 'livreur'
  left join bokatrade.deliveries d on d.livreur_id = u.id left join bokatrade.courier_ratings r on r.livreur_id = u.id
  group by u.id, u.nom;
grant select on bokatrade.courier_stats to anon, authenticated;

-- Paiement simulé : aucune vraie transaction
create function bokatrade.payer_commandes(p_commandes uuid[], p_acheteur uuid) returns text language plpgsql set search_path = '' as $$
declare o record; ref text := 'DEMO-' || upper(substr(md5(gen_random_uuid()::text), 1, 10)); n integer := 0;
begin
  for o in select c.*, p.nom, p.stock, p.prix from bokatrade.orders c join bokatrade.products p on p.id = c.produit_id
    where c.id = any(p_commandes) and c.acheteur_id = p_acheteur and c.statut = 'en_attente_paiement' for update of c, p loop
    if coalesce(o.adresse_livraison, '') = '' then raise exception 'Adresse de livraison manquante.'; end if;
    update bokatrade.products set stock = stock - o.quantite where id = o.produit_id and stock >= o.quantite;
    if not found then raise exception 'Stock insuffisant pour « % ».', o.nom; end if;
    update bokatrade.orders set statut = 'fonds_bloques', montant = o.prix * o.quantite, reference_gateway = ref where id = o.id;
    insert into bokatrade.payments(order_id, montant, mode, statut, reference_gateway) values (o.id, o.prix * o.quantite, 'Simulation', 'bloqué', ref);
    insert into bokatrade.deliveries(order_id, vendeur_id, acheteur_id) values (o.id, o.vendeur_id, o.acheteur_id);
    insert into bokatrade.notifications(user_id, message) values (o.vendeur_id, 'Nouvelle commande payée : ' || o.nom || '. Préparez l''expédition.');
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'Aucune commande à payer.'; end if;
  insert into bokatrade.notifications(user_id, message) values (p_acheteur, 'Votre paiement a été sécurisé avec succès.');
  return ref;
end $$;
create function bokatrade.assigner_livreur(p_commande uuid) returns uuid language plpgsql set search_path = '' as $$
declare o bokatrade.orders; l uuid;
begin
  select * into o from bokatrade.orders where id = p_commande for update;
  if not found then raise exception 'Commande introuvable'; end if;
  if o.statut not in ('fonds_bloques','en_attente_livreur') then raise exception 'Cette commande n''attend pas de livreur.'; end if;
  -- d'abord le livreur que le visiteur peut incarner, puis le moins occupé
  select u.id into l from bokatrade.users u join bokatrade.user_roles r on r.user_id = u.id and r.role = 'livreur' and r.is_active where u.statut = 'actif'
    order by (u.id = bokatrade.pid('livreur')) desc, (select count(*) from bokatrade.deliveries d where d.livreur_id = u.id and d.statut in ('en_attente','en_livraison')), u.created_at limit 1;
  if l is null then raise exception 'Aucun livreur disponible pour le moment'; end if;
  insert into bokatrade.deliveries(order_id, livreur_id, vendeur_id, acheteur_id, tracking_code) values (o.id, l, o.vendeur_id, o.acheteur_id, 'TRK-' || upper(substr(md5(gen_random_uuid()::text), 1, 10)))
    on conflict (order_id) do update set livreur_id = excluded.livreur_id, statut = 'en_attente', tracking_code = excluded.tracking_code;
  update bokatrade.orders set livreur_id = l, statut = 'en_attente_livreur' where id = o.id;
  insert into bokatrade.notifications(user_id, message) values (l, '🚚 Une nouvelle livraison vous a été assignée.'), (o.acheteur_id, 'Un livreur a été choisi pour votre commande.');
  return l;
end $$;
create function bokatrade.confirmer_reception(p_commande uuid, p_acheteur uuid) returns boolean language plpgsql set search_path = '' as $$
declare o bokatrade.orders;
begin
  select * into o from bokatrade.orders where id = p_commande and acheteur_id = p_acheteur;
  if not found then raise exception 'Commande introuvable'; end if;
  if o.statut not in ('livré','terminé') then raise exception 'Livraison pas encore terminée'; end if;
  update bokatrade.validations set acheteur_ok = true, updated_at = now() where order_id = o.id;
  if o.livreur_id is not null then insert into bokatrade.notifications(user_id, message) values (o.livreur_id, '✅ Livraison validée par le client. Merci !'); end if;
  return true;
end $$;
create function bokatrade.regulariser_paiements(p_limite integer default 200) returns json language plpgsql set search_path = '' as $$
declare a integer; b integer; c integer;
begin
  select count(*) into a from (select 1 from bokatrade.orders where statut in ('livré','terminé') limit p_limite) x;
  insert into bokatrade.payments(order_id, montant, mode, statut, reference_gateway, debloque_at)
    select o.id, o.montant, 'Simulation', 'débloqué', o.reference_gateway, now() from bokatrade.orders o join bokatrade.validations v on v.order_id = o.id
    where o.statut in ('livré','terminé') and v.acheteur_ok and v.livreur_ok on conflict (order_id) do nothing;
  get diagnostics b = row_count;
  update bokatrade.payments p set statut = 'débloqué', debloque_at = now() from bokatrade.validations v where v.order_id = p.order_id and v.acheteur_ok and v.livreur_ok and p.statut = 'bloqué';
  get diagnostics c = row_count;
  return json_build_object('scanned', a, 'created', b, 'unlocked', c);
end $$;
create function bokatrade.personnes() returns table (role text, id uuid, nom text, email text) language sql stable set search_path = '' as $$
  select r, bokatrade.pid(r), n, r || '@demo.example' from (values ('acheteur','Awa, acheteuse'),('vendeur','Yao, vendeur'),('livreur','Issa, livreur'),('admin','Administration')) x(r, n) where bokatrade.visiteur() is not null $$;
-- Première visite : crée l'espace avec ses exemples ; efface les espaces oubliés depuis 30 jours
create function bokatrade.preparer() returns boolean language plpgsql security definer set search_path = '' as $$
declare v uuid := bokatrade.visiteur(); a uuid := bokatrade.pid('acheteur'); d uuid := bokatrade.pid('vendeur'); l uuid := bokatrade.pid('livreur'); d2 uuid := bokatrade.pid('vendeur2'); l2 uuid := bokatrade.pid('livreur2'); s1 uuid := bokatrade.pid('b1'); s2 uuid := bokatrade.pid('b2'); s3 uuid := bokatrade.pid('b3'); o1 uuid := bokatrade.pid('o1'); o2 uuid := bokatrade.pid('o2'); o3 uuid := bokatrade.pid('o3'); c uuid := bokatrade.pid('c');
begin
  if v is null then return false; end if;
  update bokatrade.visiteurs set vu_le = now() where id = v;
  if found then return true; end if;
  delete from bokatrade.visiteurs where vu_le < now() - interval '30 days';
  if pg_catalog.pg_database_size(pg_catalog.current_database()) > 380000000 then raise exception 'Démonstration momentanément complète.'; end if;
  insert into bokatrade.visiteurs (id) values (v) on conflict do nothing;
  if not found then return true; end if;
  insert into bokatrade.users(id, nom, email, telephone, pays) select p.id, p.nom, p.email, '', 'Côte d''Ivoire' from bokatrade.personnes() p;
  insert into bokatrade.users(id, nom, email, telephone, pays) values (d2, 'Mariam, vendeuse', 'vendeur2@demo.example', '', 'Côte d''Ivoire'), (l2, 'Koffi, livreur', 'livreur2@demo.example', '', 'Côte d''Ivoire');
  insert into bokatrade.user_roles(user_id, role, is_active) select p.id, p.role::bokatrade.app_role, true from bokatrade.personnes() p;
  insert into bokatrade.user_roles(user_id, role, is_active) values (d2, 'vendeur', true), (l2, 'livreur', true);
  insert into bokatrade.shops(id, vendeur_id, nom_boutique, description, adresse, statut, statut_verification, logo_url) values
   (s1, d, 'Maison Yao (exemple)', 'Mode, maison et beauté, en gros et au détail.', 'Abidjan, Treichville', 'actif', 'verifie', '/demo/boutique1.svg'),
   (s2, d2, 'Mariam Négoce (exemple)', 'Alimentation et électronique pour les revendeurs.', 'Abidjan, Adjamé', 'actif', 'verifie', '/demo/boutique2.svg'),
   (s3, d2, 'Nouvelle boutique (exemple)', 'Boutique qui attend la vérification de l''administration.', 'Bouaké', 'en_attente', 'en_attente', null);
  insert into bokatrade.products(id, shop_id, vendeur_id, nom, prix, description, images, stock, categorie, price_tier_1, price_tier_2, price_tier_3) values
   (bokatrade.pid('p1'), s1, d, 'T-shirt en coton', 3500, 'T-shirt en coton, coupe droite, plusieurs couleurs.', '["/demo/tshirt.svg"]', 240, 'Mode', 3500, 3000, 2600),
   (bokatrade.pid('p2'), s1, d, 'Sac en pagne tissé', 15000, 'Sac à main en pagne tissé, doublé, avec fermeture.', '["/demo/sac.svg"]', 35, 'Mode', 15000, 13500, 12000),
   (bokatrade.pid('p3'), s1, d, 'Lampe de table', 12000, 'Lampe de table à lumière chaude, pied en bois.', '["/demo/lampe.svg"]', 60, 'Maison', null, null, null),
   (bokatrade.pid('p4'), s1, d, 'Fauteuil de salon', 85000, 'Fauteuil rembourré, structure en bois.', '["/demo/fauteuil.svg"]', 12, 'Maison', null, null, null),
   (bokatrade.pid('p5'), s1, d, 'Savon au karité, lot de 12', 14000, 'Savons doux au beurre de karité, emballés un par un.', '["/demo/savon.svg"]', 150, 'Beauté', 14000, 12500, 11000),
   (bokatrade.pid('p6'), s2, d2, 'Écouteurs sans fil', 9500, 'Écouteurs Bluetooth avec boîtier de charge.', '["/demo/ecouteurs.svg"]', 80, 'Électronique', 9500, 8800, 8000),
   (bokatrade.pid('p7'), s2, d2, 'Téléphone 128 Go', 95000, 'Téléphone double SIM, 128 Go, chargeur fourni.', '["/demo/telephone.svg"]', 25, 'Électronique', null, null, null),
   (bokatrade.pid('p8'), s2, d2, 'Riz parfumé, sac de 25 kg', 17500, 'Riz long grain parfumé, sac de 25 kg.', '["/demo/riz.svg"]', 300, 'Alimentation', 17500, 16800, 16000),
   (bokatrade.pid('p9'), s2, d2, 'Café torréfié 1 kg', 6000, 'Café en grains, torréfaction moyenne.', '["/demo/cafe.svg"]', 90, 'Alimentation', null, null, null),
   (bokatrade.pid('p10'), s2, d2, 'Ballon de football', 7000, 'Ballon taille 5, cousu, pour terrain dur ou herbe.', '["/demo/ballon.svg"]', 70, 'Sport', null, null, null),
   (bokatrade.pid('p11'), s2, d2, 'Briques à assembler', 11000, 'Boîte de 200 pièces, dès 4 ans.', '["/demo/jouet.svg"]', 40, 'Jouets', null, null, null);
  insert into bokatrade.orders(id, acheteur_id, vendeur_id, livreur_id, produit_id, quantite, montant, statut, reference_gateway, nom_destinataire, telephone_destinataire, adresse_livraison, created_at) values
   (o1, a, d, null, bokatrade.pid('p1'), 10, 35000, 'fonds_bloques', 'DEMO-EXEMPLE1', 'Awa', '00 00 00 00 00', 'Cocody, Abidjan', now() - interval '3 hours'),
   (o2, a, d, l, bokatrade.pid('p3'), 1, 12000, 'en_livraison', 'DEMO-EXEMPLE2', 'Awa', '00 00 00 00 00', 'Cocody, Abidjan', now() - interval '1 day'),
   (o3, a, d, l, bokatrade.pid('p5'), 2, 28000, 'terminé', 'DEMO-EXEMPLE3', 'Awa', '00 00 00 00 00', 'Cocody, Abidjan', now() - interval '6 days');
  update bokatrade.validations set vendeur_ok = true where order_id in (o2, o3);
  insert into bokatrade.payments(order_id, montant, mode, statut, reference_gateway, debloque_at, created_at) values
   (o1, 35000, 'Simulation', 'bloqué', 'DEMO-EXEMPLE1', null, now() - interval '3 hours'), (o2, 12000, 'Simulation', 'bloqué', 'DEMO-EXEMPLE2', null, now() - interval '1 day'),
   (o3, 28000, 'Simulation', 'débloqué', 'DEMO-EXEMPLE3', now() - interval '4 days', now() - interval '6 days');
  insert into bokatrade.deliveries(id, order_id, livreur_id, vendeur_id, acheteur_id, statut, tracking_code, date_assignation, date_livraison) values
   (bokatrade.pid('l1'), o1, null, d, a, 'en_attente', null, null, null), (bokatrade.pid('l2'), o2, l, d, a, 'en_livraison', 'TRK-EXEMPLE2', now() - interval '2 hours', null),
   (bokatrade.pid('l3'), o3, l, d, a, 'livré', 'TRK-EXEMPLE3', now() - interval '5 days', now() - interval '4 days');
  update bokatrade.validations set acheteur_ok = true, livreur_ok = true where order_id = o3;
  insert into bokatrade.courier_locations(delivery_id, livreur_id, latitude, longitude) values (bokatrade.pid('l2'), l, 5.3364, -4.0267);
  insert into bokatrade.courier_ratings(delivery_id, livreur_id, acheteur_id, rating, comment) values (bokatrade.pid('l3'), l, a, 5, 'Exemple : livraison rapide.');
  insert into bokatrade.conversations(id, participant_1_id, participant_2_id) values (c, a, d);
  insert into bokatrade.messages(conversation_id, sender_id, receiver_id, content, is_read, created_at) values
   (c, a, d, 'Bonjour, faites-vous un prix pour 50 t-shirts ?', true, now() - interval '5 hours'), (c, d, a, 'Bonjour Awa. À partir de 50 pièces, le t-shirt est à 3 000 FCFA.', false, now() - interval '4 hours');
  insert into bokatrade.notifications(user_id, message, created_at) values (d, 'Nouvelle commande payée : T-shirt en coton. Préparez l''expédition.', now() - interval '3 hours'),
   (a, 'Votre lampe de table est en route.', now() - interval '2 hours'), (l, '🚚 Livraison en cours : lampe de table vers Cocody.', now() - interval '2 hours');
  return true;
end $$;
revoke all on all functions in schema bokatrade from public;
grant execute on function bokatrade.visiteur(), bokatrade.pid(text), bokatrade.preparer(), bokatrade.personnes(), bokatrade.payer_commandes(uuid[],uuid), bokatrade.assigner_livreur(uuid), bokatrade.confirmer_reception(uuid,uuid), bokatrade.regulariser_paiements(integer) to anon, authenticated;
grant all on all tables in schema bokatrade to service_role;
