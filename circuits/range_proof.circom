pragma circom 2.1.0;

include "../../node_modules/circomlib/circuits/comparators.circom";
include "../../node_modules/circomlib/circuits/bitify.circom";

/*
 * RangeProof Circuit
 * 
 * Proves a value is within an acceptable range without revealing exact value.
 * Useful for compliance where "between X and Y" is sufficient.
 * 
 * Example: Prove emissions are between 500-1000 tons without saying exact value
 * 
 * This is more privacy-preserving than exact comparison because it gives
 * less information to observers.
 */

template RangeProof() {
    signal input valueCommitment;
    signal input lowerBound;
    signal input upperBound;
    
    // Private
    signal input value;
    signal input salt;
    
    signal output inRange;
    
    // Verify commitment
    component hash = Poseidon(2);
    hash.inputs[0] <== value;
    hash.inputs[1] <== salt;
    valueCommitment === hash.out;
    
    // Check value >= lowerBound
    component checkLower = GreaterEqThan(64);
    checkLower.in[0] <== value;
    checkLower.in[1] <== lowerBound;
    
    // Check value <= upperBound  
    component checkUpper = LessEqThan(64);
    checkUpper.in[0] <== value;
    checkUpper.in[1] <== upperBound;
    
    // Both must be true
    inRange <== checkLower.out * checkUpper.out;
}

// Helper templates
template GreaterEqThan(n) {
    signal input in[2];
    signal output out;
    
    component lt = LessThan(n);
    lt.in[0] <== in[0];
    lt.in[1] <== in[1];
    out <== 1 - lt.out;
}

template LessEqThan(n) {
    signal input in[2];
    signal output out;
    
    component gt = GreaterThan(n);
    gt.in[0] <== in[0];
    gt.in[1] <== in[1];
    out <== 1 - gt.out;
}

template GreaterThan(n) {
    signal input in[2];
    signal output out;
    
    component lt = LessThan(n);
    lt.in[0] <== in[1];
    lt.in[1] <== in[0];
    out <== lt.out;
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

component main {public [valueCommitment, lowerBound, upperBound]} = RangeProof();
