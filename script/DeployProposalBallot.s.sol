//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;
import {Script} from "forge-std/script.sol";
import {ProposalBallot} from "../src/ProposalBallot.sol";

contract DeployProposalBallot is Script {
    function run() external returns (ProposalBallot) {
        vm.startBroadcast();
        ProposalBallot P = new ProposalBallot();
        vm.stopBroadcast();
        return P;
    }
}
