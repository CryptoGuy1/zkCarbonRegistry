import { useState } from 'react';
import { ShoppingCart, TrendingUp } from 'lucide-react';

interface Listing {
  id: string;
  seller: string;
  tokenId: number;
  amount: number;
  pricePerCredit: number;
  vintage: number;
  standard: string;
}

const MOCK_LISTINGS: Listing[] = [
  {
    id: '1',
    seller: 'ACME Corp',
    tokenId: 1,
    amount: 500,
    pricePerCredit: 25,
    vintage: 2025,
    standard: 'ISO_14064'
  },
  {
    id: '2',
    seller: 'GreenTech Industries',
    tokenId: 2,
    amount: 1200,
    pricePerCredit: 22,
    vintage: 2024,
    standard: 'GHG_PROTOCOL'
  },
  {
    id: '3',
    seller: 'EcoManufacturing',
    tokenId: 3,
    amount: 750,
    pricePerCredit: 28,
    vintage: 2025,
    standard: 'VERRA'
  },
  {
    id: '4',
    seller: 'CleanEnergy Co',
    tokenId: 4,
    amount: 2000,
    pricePerCredit: 20,
    vintage: 2024,
    standard: 'ISO_14064'
  }
];

export default function Marketplace() {
  const [listings] = useState<Listing[]>(MOCK_LISTINGS);
  const [selectedVintage, setSelectedVintage] = useState<number | null>(null);
  const [selectedStandard, setSelectedStandard] = useState<string | null>(null);

  const filteredListings = listings.filter(listing => {
    if (selectedVintage && listing.vintage !== selectedVintage) return false;
    if (selectedStandard && listing.standard !== selectedStandard) return false;
    return true;
  });

  const totalAvailable = filteredListings.reduce((sum, l) => sum + l.amount, 0);
  const avgPrice = filteredListings.length > 0
    ? filteredListings.reduce((sum, l) => sum + l.pricePerCredit, 0) / filteredListings.length
    : 0;

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <div className="mb-8">
        <h1 className="text-3xl font-bold text-gray-900 mb-2">Carbon Credit Marketplace</h1>
        <p className="text-gray-600">
          Trade verified, zero-knowledge carbon credits on-chain
        </p>
      </div>

      {/* Stats */}
      <div className="grid md:grid-cols-3 gap-6 mb-8">
        <StatCard
          title="Total Available"
          value={`${totalAvailable.toLocaleString()} tons`}
          icon={<TrendingUp className="w-6 h-6" />}
        />
        <StatCard
          title="Average Price"
          value={`$${avgPrice.toFixed(2)}/ton`}
          icon={<ShoppingCart className="w-6 h-6" />}
        />
        <StatCard
          title="Active Listings"
          value={filteredListings.length}
          icon={<TrendingUp className="w-6 h-6" />}
        />
      </div>

      {/* Filters */}
      <div className="bg-white p-4 rounded-lg shadow-md mb-6">
        <div className="flex gap-4 flex-wrap">
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Vintage</label>
            <select
              value={selectedVintage || ''}
              onChange={(e) => setSelectedVintage(e.target.value ? parseInt(e.target.value) : null)}
              className="px-3 py-2 border border-gray-300 rounded-md"
            >
              <option value="">All</option>
              <option value="2025">2025</option>
              <option value="2024">2024</option>
            </select>
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-700 mb-1">Standard</label>
            <select
              value={selectedStandard || ''}
              onChange={(e) => setSelectedStandard(e.target.value || null)}
              className="px-3 py-2 border border-gray-300 rounded-md"
            >
              <option value="">All</option>
              <option value="ISO_14064">ISO 14064</option>
              <option value="GHG_PROTOCOL">GHG Protocol</option>
              <option value="VERRA">Verra</option>
            </select>
          </div>
          {(selectedVintage || selectedStandard) && (
            <button
              onClick={() => {
                setSelectedVintage(null);
                setSelectedStandard(null);
              }}
              className="mt-auto px-4 py-2 text-sm text-gray-600 hover:text-gray-900"
            >
              Clear Filters
            </button>
          )}
        </div>
      </div>

      {/* Listings */}
      <div className="space-y-4">
        {filteredListings.map((listing) => (
          <ListingCard key={listing.id} listing={listing} />
        ))}
      </div>

      {filteredListings.length === 0 && (
        <div className="bg-white p-12 rounded-lg shadow-md text-center">
          <p className="text-gray-600">No listings match your filters</p>
        </div>
      )}
    </div>
  );
}

function ListingCard({ listing }: { listing: Listing }) {
  const [buying, setBuying] = useState(false);
  const [amount, setAmount] = useState(100);

  const handleBuy = () => {
    setBuying(true);
    // Simulate purchase
    setTimeout(() => {
      alert(`Successfully purchased ${amount} credits for $${(amount * listing.pricePerCredit).toLocaleString()}!`);
      setBuying(false);
    }, 1500);
  };

  const totalPrice = amount * listing.pricePerCredit;

  return (
    <div className="bg-white p-6 rounded-lg shadow-md hover:shadow-lg transition">
      <div className="flex justify-between items-start mb-4">
        <div>
          <h3 className="text-xl font-semibold text-gray-900">{listing.seller}</h3>
          <div className="flex gap-2 mt-1">
            <span className="px-2 py-1 bg-green-100 text-green-800 text-xs rounded">
              {listing.standard}
            </span>
            <span className="px-2 py-1 bg-blue-100 text-blue-800 text-xs rounded">
              Vintage {listing.vintage}
            </span>
          </div>
        </div>
        <div className="text-right">
          <div className="text-2xl font-bold text-green-600">
            ${listing.pricePerCredit}
          </div>
          <div className="text-sm text-gray-600">per ton CO2e</div>
        </div>
      </div>

      <div className="grid md:grid-cols-2 gap-4 mb-4">
        <div>
          <div className="text-sm text-gray-600">Available</div>
          <div className="text-lg font-semibold">{listing.amount.toLocaleString()} tons</div>
        </div>
        <div>
          <div className="text-sm text-gray-600">Token ID</div>
          <div className="text-lg font-semibold">#{listing.tokenId}</div>
        </div>
      </div>

      <div className="border-t pt-4">
        <div className="flex gap-4 items-end">
          <div className="flex-1">
            <label className="block text-sm font-medium text-gray-700 mb-1">
              Amount (tons)
            </label>
            <input
              type="number"
              value={amount}
              onChange={(e) => setAmount(Math.min(parseInt(e.target.value) || 0, listing.amount))}
              max={listing.amount}
              min={1}
              className="w-full px-3 py-2 border border-gray-300 rounded-md"
            />
          </div>
          <div className="flex-1">
            <div className="text-sm text-gray-600 mb-1">Total Price</div>
            <div className="text-2xl font-bold text-gray-900">
              ${totalPrice.toLocaleString()}
            </div>
          </div>
          <button
            onClick={handleBuy}
            disabled={buying || amount <= 0 || amount > listing.amount}
            className="px-6 py-2 bg-green-600 text-white rounded-md hover:bg-green-700 disabled:bg-gray-400 flex items-center gap-2"
          >
            {buying ? (
              <>
                <ShoppingCart className="w-4 h-4 animate-pulse" />
                Buying...
              </>
            ) : (
              <>
                <ShoppingCart className="w-4 h-4" />
                Buy Now
              </>
            )}
          </button>
        </div>
      </div>
    </div>
  );
}

function StatCard({ title, value, icon }: { title: string; value: string | number; icon: React.ReactNode }) {
  return (
    <div className="bg-white p-6 rounded-lg shadow-md">
      <div className="flex justify-between items-start mb-2">
        <div className="text-gray-600">{title}</div>
        <div className="text-green-600">{icon}</div>
      </div>
      <div className="text-2xl font-bold text-gray-900">{value}</div>
    </div>
  );
}
