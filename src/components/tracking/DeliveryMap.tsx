import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';

interface DeliveryMapProps {
  deliveryId: string;
  initialPosition?: { latitude: number; longitude: number };
}

/** Carte OpenStreetMap (sans clé), position du livreur relue toutes les 10 secondes. */
export const DeliveryMap = ({ deliveryId, initialPosition }: DeliveryMapProps) => {
  const { data } = useQuery({
    queryKey: ['position-livreur', deliveryId],
    refetchInterval: 10_000,
    queryFn: async () => {
      const { data, error } = await supabase.from('courier_locations').select('latitude, longitude').eq('delivery_id', deliveryId).maybeSingle();
      if (error) throw error;
      return data;
    },
  });
  const p = data ?? initialPosition;
  if (!p) return <p className="p-6 text-center text-muted-foreground">Le livreur n'a pas encore partagé sa position.</p>;

  const lat = Number(p.latitude);
  const lon = Number(p.longitude);
  const cadre = [lon - 0.012, lat - 0.008, lon + 0.012, lat + 0.008].map((x) => x.toFixed(5)).join(',');
  return (
    <div className="relative w-full h-full min-h-[400px]">
      <iframe
        title="Position du livreur"
        className="absolute inset-0 h-full w-full rounded-lg border-0"
        src={`https://www.openstreetmap.org/export/embed.html?bbox=${cadre}&layer=mapnik&marker=${lat.toFixed(5)},${lon.toFixed(5)}`}
      />
    </div>
  );
};
