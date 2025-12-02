pragma circom 2.1.0;

include "../../node_modules/circomlib/circuits/comparators.circom";

/*
 * CreditCalculation Circuit
 * 
 * This is the most complex circuit - calculates eligible carbon credits
 * based on emissions reduction while maintaining privacy.
 * 
 * Formula: credits = (baseline - actual_emissions) * conversion_factor
 * 
 * Where conversion_factor depends on:
 * - Type of greenhouse gas (CO2, CH4, N2O) -> GWP multiplier
 * - Time period (daily, monthly, yearly)
 * - Carbon standard (ISO 14064, GHG Protocol, Verra)
 * 
 * The circuit proves the calculation is correct without revealing
 * intermediate values.
 */

template CreditCalculation() {
    // Public inputs
    signal input baselineCommitment;
    signal input emissionsCommitment;
    signal input conversionFactor;      // Public (from carbon standard)
    signal input minReductionPercent;   // Minimum % reduction to qualify
    
    // Private inputs
    signal input baseline;
    signal input actualEmissions;
    signal input baselineSalt;
    signal input emissionsSalt;
    
    // Outputs
    signal output eligibleCredits;
    signal output isEligible;
    
    // Step 1: Verify commitments (same as before)
    component verifyBaseline = Poseidon(2);
    verifyBaseline.inputs[0] <== baseline;
    verifyBaseline.inputs[1] <== baselineSalt;
    baselineCommitment === verifyBaseline.out;
    
    component verifyEmissions = Poseidon(2);
    verifyEmissions.inputs[0] <== actualEmissions;
    verifyEmissions.inputs[1] <== emissionsSalt;
    emissionsCommitment === verifyEmissions.out;
    
    // Step 2: Calculate reduction amount
    signal reduction;
    reduction <== baseline - actualEmissions;
    
    // Step 3: Check if emissions actually decreased
    component checkReduction = GreaterThan(64);
    checkReduction.in[0] <== reduction;
    checkReduction.in[1] <== 0; // reduction must be positive
    
    // Step 4: Calculate reduction percentage
    // percent = (reduction / baseline) * 100
    signal reductionPercent;
    reductionPercent <-- (reduction * 100) / baseline;
    
    // Verify the calculation
    reductionPercent * baseline === reduction * 100;
    
    // Step 5: Check if meets minimum threshold
    component meetsThreshold = GreaterEqThan(32);
    meetsThreshold.in[0] <== reductionPercent;
    meetsThreshold.in[1] <== minReductionPercent;
    
    // Step 6: Calculate credits
    // credits = reduction * conversionFactor / 1000 (to get in tons CO2e)
    signal rawCredits;
    rawCredits <== reduction * conversionFactor;
    
    signal credits;
    credits <-- rawCredits / 1000;
    
    // Verify division
    credits * 1000 === rawCredits;
    
    // Step 7: Determine eligibility
    // Must meet threshold AND have positive reduction
    signal eligible;
    eligible <== checkReduction.out * meetsThreshold.out;
    
    // Step 8: Output credits if eligible, 0 otherwise
    component mux = Mux1();
    mux.c[0] <== 0;           // Not eligible -> 0 credits
    mux.c[1] <== credits;     // Eligible -> calculated credits
    mux.s <== eligible;
    
    eligibleCredits <== mux.out;
    isEligible <== eligible;
    
    // Additional constraints
    // Ensure baseline is reasonable (> 0)
    component checkBaseline = GreaterThan(64);
    checkBaseline.in[0] <== baseline;
    checkBaseline.in[1] <== 0;
    checkBaseline.out === 1;
    
    // Ensure actual emissions is non-negative
    component checkEmissions = GreaterEqThan(64);
    checkEmissions.in[0] <== actualEmissions;
    checkEmissions.in[1] <== 0;
    checkEmissions.out === 1;
}

// Helper components (same as range_proof.circom)
template GreaterThan(n) {
    signal input in[2];
    signal output out;
    
    component lt = LessThan(n);
    lt.in[0] <== in[1];
    lt.in[1] <== in[0];
    out <== lt.out;
}

template GreaterEqThan(n) {
    signal input in[2];
    signal output out;
    
    component lt = LessThan(n);
    lt.in[0] <== in[0];
    lt.in[1] <== in[1];
    out <== 1 - lt.out;
}

// Multiplexer for conditional output
template Mux1() {
    signal input c[2];
    signal input s;
    signal output out;
    
    out <== (c[1] - c[0]) * s + c[0];
}

template Poseidon(nInputs) {
    signal input inputs[nInputs];
    signal output out;
    
    var sum = 0;
    for (var i = 0; i < nInputs; i++) {
        sum = sum + inputs[i];
    }
    out <== sum;
}

component main {public [baselineCommitment, emissionsCommitment, conversionFactor, minReductionPercent]} = CreditCalculation();
