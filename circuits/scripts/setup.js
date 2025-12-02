/*
 * Setup script for zkSNARK circuits
 * 
 * This script:
 * 1. Compiles all Circom circuits
 * 2. Performs trusted setup (Powers of Tau)
 * 3. Generates proving and verification keys
 * 4. Exports Solidity verifier contracts
 */

const { exec } = require('child_process');
const fs = require('fs');
const path = require('path');
const snarkjs = require('snarkjs');

const circuits = [
    'emissions_verification',
    'baseline_comparison',
    'range_proof',
    'credit_calculation'
];

const PTAU_FILE = 'powersOfTau28_hez_final_15.ptau';
const BUILD_DIR = 'build';

async function downloadPtau() {
    console.log('Downloading Powers of Tau file...');
    // In production, download from ceremony
    // For now, generate small one for testing
    exec(`snarkjs powersoftau new bn128 15 ${PTAU_FILE}_0`, (err) => {
        if (err) {
            console.error('Error generating ptau:', err);
            process.exit(1);
        }
        exec(`snarkjs powersoftau contribute ${PTAU_FILE}_0 ${PTAU_FILE} --name="First contribution" -v -e="random entropy"`, (err) => {
            if (err) {
                console.error('Error contributing to ptau:', err);
                process.exit(1);
            }
            console.log('✓ Powers of Tau ready');
        });
    });
}

async function setupCircuit(circuitName) {
    console.log(`\n Setting up ${circuitName}...`);
    
    const circuitPath = `${BUILD_DIR}/${circuitName}`;
    const r1csFile = `${circuitPath}.r1cs`;
    const wasmFile = `${circuitPath}_js/${circuitName}.wasm`;
    const zkeyFile = `${circuitPath}.zkey`;
    const vkeyFile = `${circuitPath}.vkey.json`;
    
    try {
        // Generate zkey
        console.log('  - Generating proving key...');
        await snarkjs.zKey.newZKey(r1csFile, PTAU_FILE, zkeyFile);
        
        // Export verification key
        console.log('  - Exporting verification key...');
        const vkey = await snarkjs.zKey.exportVerificationKey(zkeyFile);
        fs.writeFileSync(vkeyFile, JSON.stringify(vkey, null, 2));
        
        // Generate Solidity verifier
        console.log('  - Generating Solidity verifier...');
        const verifierCode = await snarkjs.zKey.exportSolidityVerifier(zkeyFile);
        const verifierPath = `../contracts/src/verifiers/${circuitName}_verifier.sol`;
        
        // Create verifiers directory if it doesn't exist
        const verifiersDir = path.dirname(verifierPath);
        if (!fs.existsSync(verifiersDir)) {
            fs.mkdirSync(verifiersDir, { recursive: true });
        }
        
        fs.writeFileSync(verifierPath, verifierCode);
        
        console.log(`✓ ${circuitName} setup complete`);
    } catch (error) {
        console.error(`✗ Error setting up ${circuitName}:`, error);
        throw error;
    }
}

async function main() {
    console.log('='.repeat(50));
    console.log('zkSNARK Circuit Setup');
    console.log('='.repeat(50));
    
    // Check if build directory exists
    if (!fs.existsSync(BUILD_DIR)) {
        console.error(`Error: ${BUILD_DIR} directory not found. Run 'npm run compile' first.`);
        process.exit(1);
    }
    
    // Download/generate Powers of Tau if needed
    if (!fs.existsSync(PTAU_FILE)) {
        await downloadPtau();
    }
    
    // Setup each circuit
    for (const circuit of circuits) {
        await setupCircuit(circuit);
    }
    
    console.log('\n' + '='.repeat(50));
    console.log('✓ All circuits setup complete!');
    console.log('='.repeat(50));
    console.log('\nGenerated files:');
    console.log('  - Proving keys: build/*.zkey');
    console.log('  - Verification keys: build/*.vkey.json');
    console.log('  - Solidity verifiers: ../contracts/src/verifiers/*_verifier.sol');
}

main().catch(error => {
    console.error('Setup failed:', error);
    process.exit(1);
});
