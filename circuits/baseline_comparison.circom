pragma circom 2.1.0;

include "../../node_modules/circomlib/circuits/comparators.circom";
include "../../node_modules/circomlib/circuits/mux1.circom";

/*
 * BaselineComparison Circuit
 * 
 * More complex than EmissionsVerification - compares current emissions
 * against historical baseline with percentage reduction requirement.
 * 
 * Proves: current_emissions <= baseline * (1 - reduction_percentage / 100)
 * 
 * Example: If baseline=1000 tons, reduction=20%, must prove emissions <= 800 tons
 * 
 * Public inputs:
 *   - baselineCommitment: Hash of baseline (from oracle or registry)
 *   - reductionPercentage: Required reduction (e.g., 20 for 20%)
 *   - emissionsCommitment: Commitment to current emissions
 * 
 * Private inputs:
 *   - baseline: Historical baseline value
 *   - emissions: Current emissions value
 *   - baselineSalt: Salt for baseline commitment
 *   - emissionsSalt: Salt for emissions commitment
 */

template BaselineComparison() {
    // Public inputs
    signal input baselineCommitment;
    signal input reductionPercentage;  // 0-100
    signal input emissionsCommitment;
    
    // Private inputs
    signal input baseline;
    signal input emissions;
    signal input baselineSalt;
    signal input emissionsSalt;
    
    // Output
    signal output isCompliant;
    
    // Step 1: Verify commitments
    component verifyBaseline = Poseidon(2);
    verifyBaseline.inputs[0] <== baseline;
    verifyBaseline.inputs[1] <== baselineSalt;
    baselineCommitment === verifyBaseline.out;
    
    component verifyEmissions = Poseidon(2);
    verifyEmissions.inputs[0] <== emissions;
    verifyEmissions.inputs[1] <== emissionsSalt;
    emissionsCommitment === verifyEmissions.out;
    
    // Step 2: Calculate target threshold
    // target = baseline * (100 - reductionPercentage) / 100
    
    // First: 100 - reductionPercentage
    signal reductionFactor;
    reductionFactor <== 100 - reductionPercentage;
    
    // Second: baseline * reductionFactor
    signal temp;
    temp <== baseline * reductionFactor;
    
    // Third: divide by 100 to get threshold
    // NOTE: Division in circuits is tricky - using multiplication by inverse
    signal threshold;
    threshold <-- temp / 100;  // <-- is hint, not constraint
    
    // Verify the division is correct
    threshold * 100 === temp;
    
    // Step 3: Check emissions <= threshold
    component comparison = LessThan(64);
    comparison.in[0] <== emissions;
    comparison.in[1] <== threshold + 1; // +1 for inclusive <=
    
    isCompliant <== comparison.out;
    
    // Additional checks
    // Make sure reduction percentage is valid (0-100)
    component checkReduction = LessThan(7); // 2^7 = 128 > 100
    checkReduction.in[0] <== reductionPercentage;
    checkReduction.in[1] <== 101; // Must be <= 100
    checkReduction.out === 1;
}

// Placeholder Poseidon (same as before)
template Poseidon(nInputs) {
    signal input inputs[nInputs];
    signal output out;
    
    var sum = 0;
    for (var i = 0; i < nInputs; i++) {
        sum = sum + inputs[i];
    }
    out <== sum;
}

component main {public [baselineCommitment, reductionPercentage, emissionsCommitment]} = BaselineComparison();
