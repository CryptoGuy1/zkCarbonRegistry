// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/CarbonCreditRegistry.sol";
import "../src/CarbonCreditToken.sol";

contract CarbonCreditRegistryTest is Test {
    CarbonCreditRegistry public registry;
    CarbonCreditToken public token;
    
    address public owner = address(1);
    address public company = address(2);
    
    function setUp() public {
        vm.startPrank(owner);
        
        // Deploy token
        token = new CarbonCreditToken();
        
        // Deploy registry
        registry = new CarbonCreditRegistry(address(token));
        
        // Grant registry role to registry contract
        token.grantRole(token.REGISTRY_ROLE(), address(registry));
        
        vm.stopPrank();
    }
    
    function testRegisterCompany() public {
        vm.prank(company);
        registry.registerCompany("Test Company");
        
        (string memory name, bool registered, , , ,) = registry.getCompanyInfo(company);
        assertEq(name, "Test Company");
        assertTrue(registered);
    }
    
    function testFailDoubleRegister() public {
        vm.startPrank(company);
        registry.registerCompany("Test Company");
        registry.registerCompany("Test Company 2"); // Should fail
        vm.stopPrank();
    }
    
    function testSetBaseline() public {
        vm.startPrank(company);
        registry.registerCompany("Test Company");
        
        bytes32 commitment = keccak256(abi.encodePacked(uint256(1000), "salt123"));
        registry.setBaseline(commitment);
        
        (, , , , , bytes32 storedBaseline) = registry.getCompanyInfo(company);
        assertEq(storedBaseline, commitment);
        vm.stopPrank();
    }
    
    function testClaimCredits() public {
        // Register and set baseline
        vm.startPrank(company);
        registry.registerCompany("Test Company");
        bytes32 commitment = keccak256(abi.encodePacked(uint256(1000), "salt123"));
        registry.setBaseline(commitment);
        
        // Create mock proof (all non-zero)
        uint256[8] memory proof;
        for (uint i = 0; i < 8; i++) {
            proof[i] = i + 1;
        }
        
        uint256[4] memory publicSignals;
        publicSignals[0] = uint256(commitment);
        publicSignals[1] = 1000; // baseline
        publicSignals[2] = 20;   // reduction %
        publicSignals[3] = 800;  // current emissions
        
        uint256 tokenId = registry.claimCredits(
            proof,
            publicSignals,
            180, // credits
            2025, // vintage
            "ISO_14064",
            "Methane reduction"
        );
        
        // Check credits were issued
        assertEq(token.balanceOf(company, tokenId), 180);
        vm.stopPrank();
    }
    
    function testFailClaimWithoutBaseline() public {
        vm.startPrank(company);
        registry.registerCompany("Test Company");
        
        uint256[8] memory proof;
        uint256[4] memory publicSignals;
        
        registry.claimCredits(
            proof,
            publicSignals,
            180,
            2025,
            "ISO_14064",
            "Test"
        );
        vm.stopPrank();
    }
    
    function testFailClaimWithInvalidStandard() public {
        vm.startPrank(company);
        registry.registerCompany("Test Company");
        registry.setBaseline(keccak256("test"));
        
        uint256[8] memory proof;
        for (uint i = 0; i < 8; i++) proof[i] = i + 1;
        
        uint256[4] memory publicSignals;
        
        registry.claimCredits(
            proof,
            publicSignals,
            180,
            2025,
            "INVALID_STANDARD", // Should fail
            "Test"
        );
        vm.stopPrank();
    }
}
