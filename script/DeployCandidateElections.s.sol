//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;
import {Script} from "forge-std/script.sol";
import {CandidateElections} from "../src/CandidateElections.sol";

contract DeployCandidateElections is Script {
    function run() external returns (CandidateElections) {
        vm.startBroadcast();
        CandidateElections C = new CandidateElections();
        vm.stopBroadcast();
        return C;
    }
}
