import { useState } from 'react';
import { CheckCircle, XCircle, Search } from 'lucide-react';

export default function Verify() {
  const [proofHash, setProofHash] = useState('');
  const [verifying, setVerifying] = useState(false);
  const [verificationResult, setVerificationResult] = useState<any>(null);

  const handleVerify = async () => {
    setVerifying(true);
    
    // Simulate verification
    // In production, this would call the smart contract verifier
    setTimeout(() => {
      setVerificationResult({
        valid: true,
        company: 'ACME Corporation',
        reductionPercent: 20,
        credits: 180,
        timestamp: new Date().toISOString(),
        vintage: 2025,
        standard: 'ISO_14064'
      });
      setVerifying(false);
    }, 1500);
  };

  return (
    <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
      <h1 className="text-3xl font-bold text-gray-900 mb-4">Verify Proof</h1>
      <p className="text-gray-600 mb-8">
        Independently verify zkSNARK proofs without accessing private emission data.
        Anyone can verify that credits were legitimately earned.
      </p>

      {/* Verification Input */}
      <div className="bg-white p-6 rounded-lg shadow-md mb-8">
        <label className="block text-sm font-medium text-gray-700 mb-2">
          Proof Hash or Transaction ID
        </label>
        <div className="flex gap-2">
          <input
            type="text"
            value={proofHash}
            onChange={(e) => setProofHash(e.target.value)}
            placeholder="0x..."
            className="flex-1 px-3 py-2 border border-gray-300 rounded-md focus:ring-green-500 focus:border-green-500"
          />
          <button
            onClick={handleVerify}
            disabled={!proofHash || verifying}
            className="px-6 py-2 bg-green-600 text-white rounded-md hover:bg-green-700 disabled:bg-gray-400 flex items-center gap-2"
          >
            {verifying ? (
              <>
                <Search className="w-4 h-4 animate-spin" />
                Verifying...
              </>
            ) : (
              <>
                <Search className="w-4 h-4" />
                Verify
              </>
            )}
          </button>
        </div>
      </div>

      {/* Verification Result */}
      {verificationResult && (
        <div className="bg-white rounded-lg shadow-md overflow-hidden">
          {/* Status Header */}
          <div className={`p-6 ${verificationResult.valid ? 'bg-green-50' : 'bg-red-50'}`}>
            <div className="flex items-center gap-3">
              {verificationResult.valid ? (
                <CheckCircle className="w-8 h-8 text-green-600" />
              ) : (
                <XCircle className="w-8 h-8 text-red-600" />
              )}
              <div>
                <h2 className={`text-2xl font-bold ${verificationResult.valid ? 'text-green-800' : 'text-red-800'}`}>
                  {verificationResult.valid ? 'Valid Proof' : 'Invalid Proof'}
                </h2>
                <p className={`text-sm ${verificationResult.valid ? 'text-green-700' : 'text-red-700'}`}>
                  {verificationResult.valid
                    ? 'This proof has been cryptographically verified'
                    : 'This proof failed verification'}
                </p>
              </div>
            </div>
          </div>

          {/* Proof Details */}
          {verificationResult.valid && (
            <div className="p-6 space-y-4">
              <div className="grid md:grid-cols-2 gap-6">
                <DetailItem label="Company" value={verificationResult.company} />
                <DetailItem label="Vintage" value={verificationResult.vintage} />
                <DetailItem
                  label="Reduction Achieved"
                  value={`${verificationResult.reductionPercent}%`}
                  highlight
                />
                <DetailItem
                  label="Credits Issued"
                  value={`${verificationResult.credits} tons CO2e`}
                  highlight
                />
                <DetailItem label="Standard" value={verificationResult.standard} />
                <DetailItem
                  label="Verified At"
                  value={new Date(verificationResult.timestamp).toLocaleString()}
                />
              </div>

              <div className="pt-4 border-t">
                <h3 className="font-semibold text-gray-900 mb-2">What was verified?</h3>
                <ul className="space-y-2 text-sm text-gray-700">
                  <li className="flex gap-2">
                    <CheckCircle className="w-4 h-4 text-green-600 mt-0.5" />
                    <span>Emissions are below the required threshold</span>
                  </li>
                  <li className="flex gap-2">
                    <CheckCircle className="w-4 h-4 text-green-600 mt-0.5" />
                    <span>Reduction percentage meets minimum requirement</span>
                  </li>
                  <li className="flex gap-2">
                    <CheckCircle className="w-4 h-4 text-green-600 mt-0.5" />
                    <span>Credits calculated correctly according to methodology</span>
                  </li>
                  <li className="flex gap-2">
                    <CheckCircle className="w-4 h-4 text-green-600 mt-0.5" />
                    <span>Cryptographic proof is mathematically sound</span>
                  </li>
                </ul>
              </div>

              <div className="bg-blue-50 p-4 rounded-md">
                <h4 className="font-semibold text-blue-900 mb-1">Privacy Preserved</h4>
                <p className="text-sm text-blue-800">
                  This verification confirms the reduction was achieved WITHOUT revealing:
                  the exact emission values, production volumes, or any proprietary operational data.
                </p>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Info Panel */}
      {!verificationResult && (
        <div className="bg-white p-6 rounded-lg shadow-md">
          <h3 className="text-lg font-semibold mb-4">About Verification</h3>
          <div className="space-y-3 text-gray-700">
            <p>
              Zero-knowledge proofs allow anyone to verify that emissions reductions
              were achieved without accessing the company's private data.
            </p>
            <p>
              The verification process confirms:
            </p>
            <ul className="list-disc list-inside space-y-1 ml-4">
              <li>Mathematical soundness of the zkSNARK proof</li>
              <li>Proper credit calculation according to standards</li>
              <li>Compliance with reduction requirements</li>
              <li>Authenticity of the issuing registry</li>
            </ul>
            <p className="text-sm text-gray-600 italic mt-4">
              Try entering a proof hash from the Dashboard or from an on-chain transaction.
            </p>
          </div>
        </div>
      )}
    </div>
  );
}

function DetailItem({ label, value, highlight = false }: { label: string; value: string; highlight?: boolean }) {
  return (
    <div>
      <div className="text-sm text-gray-600">{label}</div>
      <div className={`font-semibold ${highlight ? 'text-green-600 text-lg' : 'text-gray-900'}`}>
        {value}
      </div>
    </div>
  );
}
