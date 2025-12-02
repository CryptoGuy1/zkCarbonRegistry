import { useState, useEffect } from 'react';
import axios from 'axios';
import { AlertCircle, CheckCircle, Loader } from 'lucide-react';

const API_URL = 'http://localhost:8001';

interface EmissionData {
  companyId: string;
  baseline: number;
  currentEmissions: number;
  periodStart: string;
  periodEnd: string;
}

export default function Dashboard() {
  const [companyId, setCompanyId] = useState('acme-corp');
  const [baseline, setBaseline] = useState(1000);
  const [currentEmissions, setCurrentEmissions] = useState(800);
  const [loading, setLoading] = useState(false);
  const [result, setResult] = useState<any>(null);
  const [error, setError] = useState<string | null>(null);
  const [stats, setStats] = useState<any>(null);

  useEffect(() => {
    fetchStats();
  }, []);

  const fetchStats = async () => {
    try {
      const response = await axios.get(`${API_URL}/api/stats`);
      setStats(response.data);
    } catch (err) {
      console.error('Failed to fetch stats:', err);
    }
  };

  const handleSetBaseline = async () => {
    try {
      setLoading(true);
      setError(null);
      
      const response = await axios.post(
        `${API_URL}/api/company/${companyId}/baseline`,
        baseline,
        { headers: { 'Content-Type': 'application/json' } }
      );
      
      alert(`Baseline set! Commitment: ${response.data.commitment.substring(0, 16)}...`);
    } catch (err: any) {
      setError(err.response?.data?.detail || 'Failed to set baseline');
    } finally {
      setLoading(false);
    }
  };

  const handleSubmitProof = async () => {
    try {
      setLoading(true);
      setError(null);
      setResult(null);

      const report = {
        company_id: companyId,
        period_start: new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString(),
        period_end: new Date().toISOString(),
        total_emissions: currentEmissions,
        baseline_emissions: baseline,
        sensor_readings: []
      };

      const response = await axios.post(`${API_URL}/api/emissions/report`, report);
      setResult(response.data);
      
      // Refresh stats
      fetchStats();
    } catch (err: any) {
      setError(err.response?.data?.detail || 'Proof generation failed');
    } finally {
      setLoading(false);
    }
  };

  const reductionPercent = baseline > 0 ? ((baseline - currentEmissions) / baseline * 100).toFixed(1) : 0;
  const isValidReduction = parseFloat(reductionPercent.toString()) > 0;

  return (
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <h1 className="text-3xl font-bold text-gray-900 mb-8">Company Dashboard</h1>

      {/* Stats Grid */}
      {stats && (
        <div className="grid md:grid-cols-3 gap-6 mb-8">
          <StatCard title="Total Sensors" value={stats.total_sensors} />
          <StatCard title="Total Readings" value={stats.total_readings} />
          <StatCard title="Registered Companies" value={stats.total_companies} />
        </div>
      )}

      <div className="grid lg:grid-cols-2 gap-8">
        {/* Left Column - Input Form */}
        <div className="space-y-6">
          {/* Company Info */}
          <div className="bg-white p-6 rounded-lg shadow-md">
            <h2 className="text-xl font-semibold mb-4">Company Information</h2>
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-2">
                Company ID
              </label>
              <input
                type="text"
                value={companyId}
                onChange={(e) => setCompanyId(e.target.value)}
                className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-green-500 focus:border-green-500"
              />
            </div>
          </div>

          {/* Baseline */}
          <div className="bg-white p-6 rounded-lg shadow-md">
            <h2 className="text-xl font-semibold mb-4">Set Baseline</h2>
            <p className="text-sm text-gray-600 mb-4">
              Set your historical baseline emissions. This creates a cryptographic commitment
              that you'll prove reductions against.
            </p>
            <div className="mb-4">
              <label className="block text-sm font-medium text-gray-700 mb-2">
                Baseline Emissions (tons CO2e)
              </label>
              <input
                type="number"
                value={baseline}
                onChange={(e) => setBaseline(parseFloat(e.target.value))}
                className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-green-500 focus:border-green-500"
              />
            </div>
            <button
              onClick={handleSetBaseline}
              disabled={loading}
              className="w-full px-4 py-2 bg-blue-600 text-white rounded-md hover:bg-blue-700 disabled:bg-gray-400"
            >
              {loading ? 'Setting...' : 'Set Baseline'}
            </button>
          </div>

          {/* Current Emissions */}
          <div className="bg-white p-6 rounded-lg shadow-md">
            <h2 className="text-xl font-semibold mb-4">Current Emissions</h2>
            <div className="mb-4">
              <label className="block text-sm font-medium text-gray-700 mb-2">
                Current Period Emissions (tons CO2e)
              </label>
              <input
                type="number"
                value={currentEmissions}
                onChange={(e) => setCurrentEmissions(parseFloat(e.target.value))}
                className="w-full px-3 py-2 border border-gray-300 rounded-md focus:ring-green-500 focus:border-green-500"
              />
            </div>

            {/* Reduction Preview */}
            <div className={`p-4 rounded-md mb-4 ${isValidReduction ? 'bg-green-50' : 'bg-red-50'}`}>
              <div className="flex items-center gap-2">
                {isValidReduction ? (
                  <CheckCircle className="w-5 h-5 text-green-600" />
                ) : (
                  <AlertCircle className="w-5 h-5 text-red-600" />
                )}
                <span className={`font-semibold ${isValidReduction ? 'text-green-800' : 'text-red-800'}`}>
                  {isValidReduction
                    ? `${reductionPercent}% Reduction - Eligible for Credits`
                    : `Emissions increased - No credits available`}
                </span>
              </div>
            </div>

            <button
              onClick={handleSubmitProof}
              disabled={loading || !isValidReduction}
              className="w-full px-4 py-2 bg-green-600 text-white rounded-md hover:bg-green-700 disabled:bg-gray-400 flex items-center justify-center gap-2"
            >
              {loading && <Loader className="w-4 h-4 animate-spin" />}
              {loading ? 'Generating Proof...' : 'Generate Proof & Claim Credits'}
            </button>
          </div>
        </div>

        {/* Right Column - Results */}
        <div className="space-y-6">
          {/* Error Display */}
          {error && (
            <div className="bg-red-50 border border-red-200 p-4 rounded-lg">
              <div className="flex items-start gap-2">
                <AlertCircle className="w-5 h-5 text-red-600 mt-0.5" />
                <div>
                  <h3 className="font-semibold text-red-800">Error</h3>
                  <p className="text-red-700 text-sm">{error}</p>
                </div>
              </div>
            </div>
          )}

          {/* Success Result */}
          {result && (
            <div className="bg-white p-6 rounded-lg shadow-md">
              <div className="flex items-center gap-2 mb-4">
                <CheckCircle className="w-6 h-6 text-green-600" />
                <h2 className="text-xl font-semibold text-green-800">Proof Generated!</h2>
              </div>

              <div className="space-y-3">
                <div>
                  <div className="text-sm text-gray-600">Reduction Achieved</div>
                  <div className="text-2xl font-bold text-green-600">
                    {result.reduction_percentage.toFixed(1)}%
                  </div>
                </div>

                <div>
                  <div className="text-sm text-gray-600">Credits Eligible</div>
                  <div className="text-2xl font-bold text-gray-900">
                    {result.credits_eligible.toLocaleString()} tons CO2e
                  </div>
                </div>

                <div>
                  <div className="text-sm text-gray-600">Proof Generation Time</div>
                  <div className="text-lg font-semibold text-gray-700">
                    {result.generation_time_ms}ms
                  </div>
                </div>

                <div className="pt-4 border-t">
                  <div className="text-sm text-gray-600 mb-2">zkSNARK Proof (truncated)</div>
                  <div className="bg-gray-100 p-3 rounded text-xs font-mono break-all">
                    {result.proof[0].substring(0, 64)}...
                  </div>
                </div>

                <div>
                  <div className="text-sm text-gray-600 mb-2">Public Signals</div>
                  <div className="bg-gray-100 p-3 rounded text-xs font-mono">
                    {result.public_signals.map((sig: string, i: number) => (
                      <div key={i} className="mb-1">
                        [{i}] {sig.substring(0, 32)}...
                      </div>
                    ))}
                  </div>
                </div>
              </div>

              <div className="mt-6">
                <button className="w-full px-4 py-2 bg-green-600 text-white rounded-md hover:bg-green-700">
                  Submit to Blockchain
                </button>
                <p className="text-xs text-gray-500 mt-2 text-center">
                  This would submit the proof to the smart contract for verification and credit minting
                </p>
              </div>
            </div>
          )}

          {/* Info Panel */}
          {!result && !error && (
            <div className="bg-blue-50 p-6 rounded-lg">
              <h3 className="font-semibold text-blue-900 mb-2">How This Works</h3>
              <ul className="space-y-2 text-sm text-blue-800">
                <li className="flex gap-2">
                  <span>1.</span>
                  <span>Set your baseline emissions (historical reference point)</span>
                </li>
                <li className="flex gap-2">
                  <span>2.</span>
                  <span>Enter your current period emissions from IoT sensors</span>
                </li>
                <li className="flex gap-2">
                  <span>3.</span>
                  <span>System generates zkSNARK proof that emissions decreased</span>
                </li>
                <li className="flex gap-2">
                  <span>4.</span>
                  <span>Proof is verified on-chain without revealing exact values</span>
                </li>
                <li className="flex gap-2">
                  <span>5.</span>
                  <span>Carbon credits automatically minted to your account</span>
                </li>
              </ul>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

function StatCard({ title, value }: { title: string; value: number }) {
  return (
    <div className="bg-white p-6 rounded-lg shadow-md">
      <div className="text-3xl font-bold text-green-600 mb-1">{value}</div>
      <div className="text-gray-600">{title}</div>
    </div>
  );
}
