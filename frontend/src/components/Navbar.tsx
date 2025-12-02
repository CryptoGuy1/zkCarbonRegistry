import { Link, useLocation } from 'react-router-dom';
import { Leaf } from 'lucide-react';

export default function Navbar() {
  const location = useLocation();

  const isActive = (path: string) => location.pathname === path;

  return (
    <nav className="bg-white shadow-md">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex justify-between items-center h-16">
          {/* Logo */}
          <Link to="/" className="flex items-center gap-2">
            <Leaf className="w-8 h-8 text-green-600" />
            <div>
              <div className="text-xl font-bold text-gray-900">zkCarbon</div>
              <div className="text-xs text-gray-600">Privacy-Preserving Credits</div>
            </div>
          </Link>

          {/* Navigation Links */}
          <div className="flex gap-6">
            <NavLink to="/" label="Home" active={isActive('/')} />
            <NavLink to="/dashboard" label="Dashboard" active={isActive('/dashboard')} />
            <NavLink to="/verify" label="Verify" active={isActive('/verify')} />
            <NavLink to="/marketplace" label="Marketplace" active={isActive('/marketplace')} />
          </div>

          {/* Connect Wallet Button */}
          <button className="px-4 py-2 bg-green-600 text-white rounded-md hover:bg-green-700">
            Connect Wallet
          </button>
        </div>
      </div>
    </nav>
  );
}

function NavLink({ to, label, active }: { to: string; label: string; active: boolean }) {
  return (
    <Link
      to={to}
      className={`px-3 py-2 rounded-md text-sm font-medium transition ${
        active
          ? 'bg-green-50 text-green-700'
          : 'text-gray-700 hover:bg-gray-50 hover:text-gray-900'
      }`}
    >
      {label}
    </Link>
  );
}
