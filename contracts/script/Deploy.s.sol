// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/CarbonCreditToken.sol";
import "../src/CarbonCreditRegistry.sol";
import "../src/CreditMarketplace.sol";

contract DeployScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying contracts with account:", deployer);
        console.log("Account balance:", deployer.balance);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Deploy CarbonCreditToken
        console.log("Deploying CarbonCreditToken...");
        CarbonCreditToken token = new CarbonCreditToken();
        console.log("CarbonCreditToken deployed at:", address(token));
        
        // 2. Deploy CarbonCreditRegistry
        console.log("Deploying CarbonCreditRegistry...");
        CarbonCreditRegistry registry = new CarbonCreditRegistry(address(token));
        console.log("CarbonCreditRegistry deployed at:", address(registry));
        
        // 3. Grant registry role to registry contract
        console.log("Granting REGISTRY_ROLE to registry contract...");
        token.grantRole(token.REGISTRY_ROLE(), address(registry));
        
        // 4. Deploy Marketplace
        console.log("Deploying CreditMarketplace...");
        CreditMarketplace marketplace = new CreditMarketplace(
            address(token),
            deployer // Fee recipient
        );
        console.log("CreditMarketplace deployed at:", address(marketplace));
        
        vm.stopBroadcast();
        
        console.log("\n=== Deployment Complete ===");
        console.log("CarbonCreditToken:", address(token));
        console.log("CarbonCreditRegistry:", address(registry));
        console.log("CreditMarketplace:", address(marketplace));
        console.log("\nNext steps:");
        console.log("1. Verify contracts on block explorer");
        console.log("2. Update frontend config with contract addresses");
        console.log("3. Set verifier contracts on registry");
    }
}
