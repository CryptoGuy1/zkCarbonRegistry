// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IVerifier
 * @dev Interface for zkSNARK verifier contracts
 * 
 * Verifier contracts are auto-generated from Circom circuits via snarkjs.
 * This interface allows the registry to interact with different verifiers.
 */

interface IVerifier {
    /**
     * @dev Verify a Groth16 zkSNARK proof
     * 
     * @param proof The proof components [pA.x, pA.y, pB.x[0], pB.x[1], pB.y[0], pB.y[1], pC.x, pC.y]
     * @param publicSignals The public inputs to the circuit
     * @return True if proof is valid, false otherwise
     */
    function verifyProof(
        uint256[8] memory proof,
        uint256[] memory publicSignals
    ) external view returns (bool);
}
