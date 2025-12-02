import { Link } from 'react-router-dom';
import { Shield, Lock, Leaf, TrendingUp } from 'lucide-react';

export default function Home() {
  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      {/* Hero Section */}
      <div className="text-center mb-16">
        <h1 className="text-5xl font-bold text-gray-900 mb-4">
          Privacy-Preserving Carbon Credits
        </h1>
        <p className="text-xl text-gray-600 mb-8 max-w-3xl mx-auto">
          Prove emissions reductions without revealing proprietary data.
          Zero-knowledge proofs enable corporate climate action while
          maintaining competitive advantage.
        </p>
        <div className="flex gap-4 justify-center">
          <Link
            to="/dashboard"
            className="px-8 py-3 bg-green-600 text-white rounded-lg hover:bg-green-700 transition"
          >
            Get Started
          </Link>
          <Link
            to="/verify"
            className="px-8 py-3 bg-gray-200 text-gray-800 rounded-lg hover:bg-gray-300 transition"
          >
            Verify Proofs
          </Link>
        </div>
      </div>

      {/* Features Grid */}
      <div className="grid md:grid-cols-2 lg:grid-cols-4 gap-8 mb-16">
        <FeatureCard
          icon={<Lock className="w-8 h-8 text-green-600" />}
          title="Zero-Knowledge Proofs"
          description="Prove compliance without revealing exact emission values or operational details"
        />
        <FeatureCard
          icon={<Shield className="w-8 h-8 text-blue-600" />}
          title="Cryptographic Security"
          description="Groth16 zkSNARKs provide mathematical guarantees of proof validity"
        />
        <FeatureCard
          icon={<Leaf className="w-8 h-8 text-emerald-600" />}
          title="Automated Issuance"
          description="IoT sensors trigger automatic credit generation upon verified reductions"
        />
        <FeatureCard
          icon={<TrendingUp className="w-8 h-8 text-indigo-600" />}
          title="On-Chain Trading"
          description="ERC-1155 fractional credits enable efficient marketplace liquidity"
        />
      </div>

      {/* How It Works */}
      <div className="bg-white rounded-xl shadow-lg p-8 mb-16">
        <h2 className="text-3xl font-bold text-center mb-8">How It Works</h2>
        <div className="grid md:grid-cols-3 gap-8">
          <Step
            number="1"
            title="Monitor Emissions"
            description="IoT sensors continuously track emissions data from your facilities"
          />
          <Step
            number="2"
            title="Generate Proof"
            description="Our zkSNARK prover creates cryptographic proof of reduction without revealing data"
          />
          <Step
            number="3"
            title="Claim Credits"
            description="Smart contracts verify proof and automatically mint tradeable carbon credits"
          />
        </div>
      </div>

      {/* Stats */}
      <div className="grid md:grid-cols-3 gap-8 mb-16">
        <StatCard title="Proof Generation" value="<10s" />
        <StatCard title="Verification Cost" value="~$0.01" />
        <StatCard title="Privacy Level" value="100%" />
      </div>

      {/* CTA */}
      <div className="bg-gradient-to-r from-green-600 to-emerald-600 rounded-xl p-12 text-center text-white">
        <h2 className="text-3xl font-bold mb-4">
          Ready to Start Reducing Emissions?
        </h2>
        <p className="text-xl mb-8 opacity-90">
          Join companies using zero-knowledge technology for climate action
        </p>
        <Link
          to="/dashboard"
          className="inline-block px-8 py-3 bg-white text-green-600 rounded-lg hover:bg-gray-100 transition font-semibold"
        >
          Launch Dashboard
        </Link>
      </div>
    </div>
  );
}

function FeatureCard({ icon, title, description }: { icon: React.ReactNode; title: string; description: string }) {
  return (
    <div className="bg-white p-6 rounded-lg shadow-md hover:shadow-lg transition">
      <div className="mb-4">{icon}</div>
      <h3 className="text-xl font-semibold mb-2">{title}</h3>
      <p className="text-gray-600">{description}</p>
    </div>
  );
}

function Step({ number, title, description }: { number: string; title: string; description: string }) {
  return (
    <div className="text-center">
      <div className="w-12 h-12 bg-green-600 text-white rounded-full flex items-center justify-center text-xl font-bold mx-auto mb-4">
        {number}
      </div>
      <h3 className="text-lg font-semibold mb-2">{title}</h3>
      <p className="text-gray-600">{description}</p>
    </div>
  );
}

function StatCard({ title, value }: { title: string; value: string }) {
  return (
    <div className="bg-white p-6 rounded-lg shadow-md text-center">
      <div className="text-3xl font-bold text-green-600 mb-2">{value}</div>
      <div className="text-gray-600">{title}</div>
    </div>
  );
}
