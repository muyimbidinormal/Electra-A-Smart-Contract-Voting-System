// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {CandidateElections} from "../src/CandidateElections.sol";
import {ProposalBallot} from "../src/ProposalBallot.sol";
import {DevOpsTools} from "foundry-devops/src/DevopsTools.sol";
import {Test} from "forge-std/Test.sol";

contract Interactions is Script, Test {
    CandidateElections V;
    string voterId2 = "VT002";
    string voterId1 = "VT001";
    bytes32 leafUser1;
    bytes32 leafUser2;
    bytes32[] proofUser1;
    bytes32[] proofUser2;
    bytes32 merkleRootForElection1;
    //play around with time to properly get time based function to succeed.
    uint256 constant PREP_TIME = 1 minutes;
    uint256 constant VOTING_TIME = 2 minutes;
    string metadataURI;

    function run() external {
        address deployedAddress = DevOpsTools.get_most_recent_deployment("CandidateElections", block.chainid);

        V = CandidateElections(payable(deployedAddress));
        uint256 voter1Key = vm.envUint("VOTER1_PRIVATE_KEY");
        address user1 = vm.addr(voter1Key);
        uint256 voter2Key = vm.envUint("VOTER2_PRIVATE_KEY");
        address user2 = vm.addr(voter2Key);

        leafUser1 = keccak256(abi.encodePacked("VT001", user1));
        leafUser2 = keccak256(abi.encodePacked("VT002", user2));

        proofUser1 = new bytes32[](1);
        proofUser1[0] = leafUser2;

        proofUser2 = new bytes32[](1);
        proofUser2[0] = leafUser1;

        metadataURI = "metadataURI";
        bytes32 left = leafUser1 < leafUser2 ? leafUser1 : leafUser2;
        bytes32 right = leafUser1 < leafUser2 ? leafUser2 : leafUser1;
        merkleRootForElection1 = keccak256(abi.encodePacked(left, right));

        vm.startBroadcast(voter1Key);

        //uncomment the functions u need to interract with.

        // createElection();
        // addPosition(0);
        // addCandidates(0, 1);
        // claimVotingRight(voterId2, proofUser2, 0, 1);
        // delegateCandidate(0, 1, user1);
        // extend(0, 1, 1 minutes, 2 minutes);
        // vote(0, 1, 0);
        // endVoting(0, 1);
        // createRunOff(0, 1, PREP_TIME, VOTING_TIME);
        // withdraw();
        // getBalance();
        // getLeadingCandidate(0, 1);

        vm.stopBroadcast();
    }

    function createElection() public {
        V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
    }

    function addPosition(uint256 electionId) public {
        V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
    }

    function addCandidates(uint256 electionId, uint256 positionId) public {
        string[] memory candidateNames = new string[](8);
        candidateNames[0] = "Andrew";
        candidateNames[1] = "Raihan";
        candidateNames[2] = "Sarah";
        candidateNames[3] = "Michael";
        candidateNames[4] = "Emily";
        candidateNames[5] = "David";
        candidateNames[6] = "Jessica";
        candidateNames[7] = "James";

        V.addCandidates(electionId, positionId, candidateNames);
    }

    function claimVotingRight(string memory _voterId, bytes32[] memory _proof, uint256 _electionId, uint256 _positionId)
        public
    {
        V.claimPositionRightToVote(_voterId, _proof, _electionId, _positionId);
    }

    function delegateCandidate(uint256 _electionId, uint256 _pollId, address _to) public {
        V.delegate(_electionId, _pollId, _to);
    }

    function vote(uint256 _electionId, uint256 _positionId, uint256 _candidateId) public {
        V.vote(_electionId, _positionId, _candidateId);
    }

    function endVoting(uint256 _electionId, uint256 _positionId) public {
        V.endVoting(_electionId, _positionId);
    }

    function createRunOff(uint256 _electionId, uint256 _positionId, uint256 _prepTime, uint256 _votingDuration) public {
        V.createRunoffElection(_electionId, _positionId, _prepTime, _votingDuration);
    }

    function withdraw() public {
        V.withdrawProtocolFees();
    }

    function getBalance() public view {
        V.checkContractBalance();
    }

    function extend(uint256 _electionId, uint256 _positionId, uint256 _newPrepDuration, uint256 _newVotingDuration)
        public
    {
        V.extendCandidateElectionTime(_electionId, _positionId, _newPrepDuration, _newVotingDuration);
    }

    function getLeadingCandidate(uint256 _electionId, uint256 _positionId) public view {
        V.getCurrentLeader(_electionId, _positionId);
    }
}

contract InteractionsPoll is Script, Test {
    ProposalBallot V;
    string voterId2 = "VT002";
    string voterId1 = "VT001";
    bytes32 leafUser1;
    bytes32 leafUser2;
    bytes32[] proofUser1;
    bytes32[] proofUser2;
    bytes32 merkleRootForElection1;
    //play around with time to properly get time based function to succeed.
    uint256 constant PREP_TIME = 2 minutes;
    uint256 constant VOTING_TIME = 3 minutes;
    string metadataURI;

    function run() external {
        address deployedAddress = DevOpsTools.get_most_recent_deployment("ProposalBallot", block.chainid);

        V = ProposalBallot(payable(deployedAddress));
        uint256 voter1Key = vm.envUint("VOTER1_PRIVATE_KEY");
        address user1 = vm.addr(voter1Key);
        uint256 voter2Key = vm.envUint("VOTER2_PRIVATE_KEY");
        address user2 = vm.addr(voter2Key);

        leafUser1 = keccak256(abi.encodePacked("VT001", user1));
        leafUser2 = keccak256(abi.encodePacked("VT002", user2));

        proofUser1 = new bytes32[](1);
        proofUser1[0] = leafUser2;

        proofUser2 = new bytes32[](1);
        proofUser2[0] = leafUser1;

        metadataURI = "metadataURI";
        bytes32 left = leafUser1 < leafUser2 ? leafUser1 : leafUser2;
        bytes32 right = leafUser1 < leafUser2 ? leafUser2 : leafUser1;
        merkleRootForElection1 = keccak256(abi.encodePacked(left, right));

        vm.startBroadcast(voter1Key);

        //uncomment the functions u need to interract with.

        // createElection();
        //createFreeTrial();
        //addPoll(0);
        //addProposals(0, 1);
        // claimVotingRight(voterId1, proofUser1, 0, 1);
        //delegate(0, 1, user1);
        // vote(0, 1, 0);
        //extendTime(0, 1, 2 minutes, 3 minutes);
        // endPollVoting(0, 1);
        //createRunOffProposal(0, 1, 2 minutes, 3 minutes);
        //  withdraw();
        // getBalance();
        // getLeadingProposal(0, 1);

        vm.stopBroadcast();
    }

    function createElection() public {
        V.createProposalElection{value: 2 ether}(merkleRootForElection1);
    }

    function createFreeTrial() public {
        string[3] memory proposals;
        proposals[0] = "Build AirStrip";
        proposals[1] = "Build Children Caring Home";
        proposals[2] = "Buy Land";
        V.createFreeTrialProposalPoll(merkleRootForElection1, PREP_TIME, VOTING_TIME, proposals, metadataURI);
    }

    function addPoll(uint256 _electionId) public {
        V.createPoll(_electionId, PREP_TIME, VOTING_TIME, metadataURI);
    }

    function addProposals(uint256 _electionId, uint256 _pollId) public {
        string[] memory proposals = new string[](3);
        proposals[0] = "Build AirStrip";
        proposals[1] = "Build Children Caring Home";
        proposals[2] = "Buy Land";
        V.addProposals(_electionId, _pollId, proposals);
    }

    function claimVotingRight(string memory _voterId, bytes32[] memory _proof, uint256 _electionId, uint256 _pollId)
        public
    {
        V.claimPollRightToVote(_voterId, _proof, _electionId, _pollId);
    }

    function delegate(uint256 _electionId, uint256 _pollId, address _to) public {
        V.delegatePoll(_electionId, _pollId, _to);
    }

    function vote(uint256 _electionId, uint256 _pollId, uint256 _proposalId) public {
        V.votePoll(_electionId, _pollId, _proposalId);
    }

    function getLeadingProposal(uint256 _electionId, uint256 _pollId) public view {
        V.getCurrentLeadingProposal(_electionId, _pollId);
    }

    function endPollVoting(uint256 _electionId, uint256 _pollId) public {
        V.endPollVoting(_electionId, _pollId);
    }

    function createRunOffProposal(uint256 _electionId, uint256 _pollId, uint256 _preptime, uint256 _votingTime) public {
        V.createRunoffProposalElection(_electionId, _pollId, _preptime, _votingTime);
    }

    function getTie(uint256 _electionId, uint256 _pollId, uint256 _index) public view {
        V.getTiedProposal(_electionId, _pollId, _index);
    }

    function extendTime(uint256 _electionId, uint256 _pollId, uint256 _newPrepDuration, uint256 _newVotingDuration)
        public
    {
        V.extendPollTime(_electionId, _pollId, _newPrepDuration, _newVotingDuration);
    }

    function updateFees(uint256 _newFee) public {
        V.updateProtocolFee(_newFee);
    }

    function withdraw() public {
        V.withdrawProtocolFees();
    }

    function getBalance() public view {
        V.checkContractBalance();
    }
}
