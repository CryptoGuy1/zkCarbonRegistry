// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/CarbonCreditToken.sol";

contract CarbonCreditTokenTest is Test {
    CarbonCreditToken public token;
    
    address public owner = address(1);
    address public registry = address(2);
    address public company1 = address(3);
    address public company2 = address(4);
    
    function setUp() public {
        vm.prank(owner);
        token = new CarbonCreditToken();
        
        // Grant registry role
        vm.prank(owner);
        token.grantRole(token.REGISTRY_ROLE(), registry);
    }
    
    function testIssueCredits() public {
        vm.prank(registry);
        uint256 tokenId = token.issueCredits(
            company1,
            1000,
            keccak256("proof1"),
            2025,
            "ISO_14064",
            "Methane reduction"
        );
        
        assertEq(token.balanceOf(company1, tokenId), 1000);
        assertEq(token.totalIssued(), 1000);
    }
    
    function testFailIssueCreditsUnauthorized() public {
        // Should fail - not registry role
        vm.prank(company1);
        token.issueCredits(
            company1,
            1000,
            keccak256("proof1"),
            2025,
            "ISO_14064",
            "Test"
        );
    }
    
    function testRetireCredits() public {
        // Issue credits first
        vm.prank(registry);
        uint256 tokenId = token.issueCredits(
            company1,
            1000,
            keccak256("proof1"),
            2025,
            "ISO_14064",
            "Test"
        );
        
        // Retire some credits
        vm.prank(company1);
        token.retireCredits(tokenId, 300);
        
        assertEq(token.balanceOf(company1, tokenId), 700);
        assertEq(token.retiredAmount(tokenId), 300);
        assertEq(token.totalRetired(), 300);
    }
    
    function testTransferCredits() public {
        // Issue credits
        vm.prank(registry);
        uint256 tokenId = token.issueCredits(
            company1,
            1000,
            keccak256("proof1"),
            2025,
            "ISO_14064",
            "Test"
        );
        
        // Transfer to company2
        vm.prank(company1);
        token.safeTransferFrom(company1, company2, tokenId, 400, "");
        
        assertEq(token.balanceOf(company1, tokenId), 600);
        assertEq(token.balanceOf(company2, tokenId), 400);
    }
    
    function testGetCreditInfo() public {
        vm.prank(registry);
        uint256 tokenId = token.issueCredits(
            company1,
            1000,
            keccak256("proof1"),
            2025,
            "ISO_14064",
            "Test methodology"
        );
        
        (
            address issuer,
            bytes32 proofHash,
            uint256 vintage,
            uint256 timestamp,
            string memory standard,
            string memory methodology,
            ,
            
        ) = token.getCreditInfo(tokenId);
        
        assertEq(issuer, company1);
        assertEq(proofHash, keccak256("proof1"));
        assertEq(vintage, 2025);
        assertEq(standard, "ISO_14064");
        assertEq(methodology, "Test methodology");
        assertTrue(timestamp > 0);
    }
}
