import { Link, useNavigate } from 'react-router-dom';
import { Button } from '@/components/ui/button';
import { LayoutDashboard, Store, LogOut, Users, Package, ShoppingCart, Truck, CreditCard, Bike } from 'lucide-react';
import { supabase } from '@/integrations/supabase/client';
import { toast } from 'sonner';

export const AdminNavbar = () => {
  const navigate = useNavigate();

  const handleLogout = async () => {
    const { error } = await supabase.auth.signOut();
    if (error) {
      toast.error('Erreur lors de la déconnexion');
    } else {
      toast.success('Déconnexion réussie');
      navigate('/connexion');
    }
  };

  return (
    <nav className="border-b bg-background">
      <div className="container mx-auto px-4">
        <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-1 py-2 lg:flex-nowrap">
          <div className="contents lg:flex lg:items-center lg:gap-6">
            <Link to="/admin/dashboard" className="text-xl font-bold whitespace-nowrap">
              Admin Panel
            </Link>
            <div className="order-last flex w-full gap-1 overflow-x-auto lg:order-none lg:w-auto lg:flex-wrap">
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/dashboard">
                  <LayoutDashboard className="h-4 w-4 mr-2" />
                  Dashboard
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/boutiques">
                  <Store className="h-4 w-4 mr-2" />
                  Boutiques
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/users">
                  <Users className="h-4 w-4 mr-2" />
                  Utilisateurs
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/products">
                  <Package className="h-4 w-4 mr-2" />
                  Produits
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/orders">
                  <ShoppingCart className="h-4 w-4 mr-2" />
                  Commandes
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/couriers">
                  <Bike className="h-4 w-4 mr-2" />
                  Livreurs
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/deliveries">
                  <Truck className="h-4 w-4 mr-2" />
                  Livraisons
                </Link>
              </Button>
              <Button variant="ghost" size="sm" asChild>
                <Link to="/admin/payments">
                  <CreditCard className="h-4 w-4 mr-2" />
                  Paiements
                </Link>
              </Button>
            </div>
          </div>
          <div className="flex items-center gap-2">
            <Button variant="ghost" size="sm" onClick={handleLogout}>
              <LogOut className="h-4 w-4 mr-2" />
              Déconnexion
            </Button>
          </div>
        </div>
      </div>
    </nav>
  );
};
