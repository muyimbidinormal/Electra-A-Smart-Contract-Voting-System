// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {CandidateElections} from "../../src/CandidateElections.sol";
import {Elections} from "../../src/Elections.sol";

contract CandidateElectionIntegrationTest is Test, Elections {
    CandidateElections V;
    address user1;
    address user2;
    address user3;
    bytes32 leafUser1;
    bytes32 leafUser2;
    bytes32[] proofUser1;
    bytes32[] proofUser2;
    bytes32 merkleRootForElection1;
    string metadataURI;

    uint256 constant PREP_TIME = 1 hours;
    uint256 constant VOTING_TIME = 6 hours;

    receive() external payable {}

    function setUp() public {
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");

        vm.deal(user1, 1000 ether);
        vm.deal(user2, 100 ether);

        leafUser1 = keccak256(abi.encodePacked("VT001", user1));
        leafUser2 = keccak256(abi.encodePacked("VT002", user2));

        proofUser1 = new bytes32[](1);
        proofUser1[0] = leafUser2;

        proofUser2 = new bytes32[](1);
        proofUser2[0] = leafUser1;

        bytes32 left = leafUser1 < leafUser2 ? leafUser1 : leafUser2;
        bytes32 right = leafUser1 < leafUser2 ? leafUser2 : leafUser1;
        merkleRootForElection1 = keccak256(abi.encodePacked(left, right));

        metadataURI = "metadataURI";
        V = new CandidateElections();
    }

    ////////Election Creation Tests ////////////
    function testUserCreatesElectionSucceeds() public {
        vm.prank(user1);
        V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        assertEq(V.getNumOfElections(), 1);
        assertEq(V.getElectionChairperson(0), user1);
    }

    function testUsersCanCreateMultipleElections() public {
        vm.startPrank(user1);
        uint256 numElections = 6;
        for (uint256 i = 0; i < numElections; i++) {
            V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        }
        vm.stopPrank();
        assertEq(V.getNumOfElections(), numElections);
    }

    function testEventElectionCreatedSucceeds() public {
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.CandidateElectionCreated(0, user1);
        vm.prank(user1);
        V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
    }

    //////////Add Candidate Tests ////////////
    function testElectionChairpersonAddCandidatesSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        assertEq(V.getCandidateCount(electionId, positionId), 2);
        assertEq(V.getCandidateName(electionId, positionId, 0), "Andrew");
        assertEq(V.getCandidateName(electionId, positionId, 1), "Raihan");
    }

    ///////Claim Voting Rights Tests ////////////
    function testValidUserClaimPostVotingRightsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.warp(block.timestamp + 3 hours);
        V.vote(electionId, positionId, 0);
        assertEq(V.getCandidateVoteCount(electionId, positionId, 0), 1);
        vm.stopPrank();
    }

    function testEventClaimedPositionVotingRightSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.startPrank(user2);
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.ClaimedPositionVotingRight(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.stopPrank();
    }

    ////////Delegate Voting Rights Tests ////////////
    function testWhiteListedAddressDelegatePositionVotingRightsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.delegate(electionId, positionId, user1);
        assertEq(V.checkVoterPositionDelegate(user2, electionId, positionId), user1);
    }

    function testWhitelistedAddressDelegatePositionVotingRightsToUserWithNoVotingRightsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(0, 1, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.expectRevert(NotAllowed.selector);
        V.delegate(electionId, positionId, user3);
        vm.stopPrank();
    }

    /////////Voting Tests ////////////
    function testDelegateIncrementsCandidateVoteCountByDelegateWeightSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(0, 1, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.delegate(electionId, positionId, user1);
        vm.stopPrank();
        vm.prank(user1);
        vm.warp(block.timestamp + 61 minutes);
        V.vote(electionId, positionId, 0);
        assertEq(V.getCandidateVoteCount(electionId, positionId, 0), 2);
    }

    function testWhitelistedUserVotes() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 hours);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        assertEq(V.getCandidateVoteCount(electionId, positionId, 0), 1);
    }

    function testWhitelistedAddressCanVoteForDifferentPositions() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId1 = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        uint256 positionId2 = V.addPosition(electionId, "Vice President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId1, _candidateNames);
        V.addCandidates(electionId, positionId2, _candidateNames);
        vm.stopPrank();
        vm.warp(block.timestamp + 3 hours);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId1);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId2);
        V.vote(electionId, positionId1, 0);
        V.vote(electionId, positionId2, 1);
        assertEq(V.getCandidateVoteCount(electionId, positionId1, 0), 1);
        assertEq(V.getCandidateVoteCount(electionId, positionId2, 1), 1);
        vm.stopPrank();
    }

    function testWhenDelegateVotesForDifferentPositionDoesNotIncrementCandidateVoteCountWithDelegatedPositionWeight()
        public
    {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId1 = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        uint256 positionId2 = V.addPosition(electionId, "Vice President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId1, _candidateNames);
        V.addCandidates(electionId, positionId2, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId1);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId2);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId1);
        V.delegate(electionId, positionId1, user1);
        vm.stopPrank();
        vm.prank(user1);
        vm.warp(block.timestamp + 121 minutes);
        V.vote(electionId, positionId2, 0);
        assertEq(V.getCandidateVoteCount(electionId, positionId2, 0), 1);
    }

    function testEventVoteCastSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.warp(block.timestamp + 3 hours);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.CandidateVoteCast(electionId, positionId, 0, user2);
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
    }

    /////////End Voting Tests ////////////

    function testCallToGetWinningCandidateSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 hours);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        string memory winnerName;
        uint256 winningVoteCount;
        (winnerName, winningVoteCount) = V.getCurrentLeader(electionId, positionId);
        assertEq(winnerName, "Andrew");
        assertEq(winningVoteCount, 1);
    }

    function testUserCallToEndVotingSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.warp(block.timestamp + 90 minutes);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
        vm.warp(block.timestamp + 6 hours);
        vm.startPrank(user2);
        V.endVoting(electionId, positionId);
        vm.expectRevert(VotingHasEnded.selector);
        V.vote(electionId, positionId, 1);
        vm.stopPrank();
    }

    function testEventWinnerDeclaredSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.warp(block.timestamp + 90 minutes);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
        vm.warp(block.timestamp + 6 hours);
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.WinnerCandidateDeclared(electionId, "President", "Andrew", 1);
        vm.prank(user2);
        V.endVoting(electionId, positionId);
    }

    //////////Withdraw Protocol Fees Tests ////////////
    function testOwnerCanWithdrawProtocolFees() public {
        vm.prank(user1);
        V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 balanceBefore = V.checkContractBalance();
        V.withdrawProtocolFees();
        uint256 balanceAfter = V.checkContractBalance();
        assertEq(balanceAfter, balanceBefore - 2 ether);
    }

    //////////Extend Voting Time Tests ////////////
    function testElectionChairpersonCanExtendPollTime() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        V.addCandidates(electionId, positionId, _candidateNames);
        V.extendCandidateElectionTime(electionId, positionId, 1 hours, 2 hours);
        uint256 newEndTime = V.getPositionVotingEnd(electionId, positionId);
        uint256 newStartTime = V.getPositionVotingStart(electionId, positionId);
        assertEq(newStartTime, block.timestamp + 1 hours);
        assertEq(newEndTime, newStartTime + 2 hours);
        vm.stopPrank();
    }

    function testLateVotersCanVoteAfterElectionTimeHasBeenExtended() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.warp(block.timestamp + 9 hours);
        V.extendCandidateElectionTime(electionId, positionId, 1 hours, 2 hours);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.warp(block.timestamp + 70 minutes);
        V.vote(electionId, positionId, 0);
        assertEq(V.getCandidateVoteCount(electionId, positionId, 0), 1);
        vm.stopPrank();
    }

    ////////////Create Free Trial Election Tests ////////////
    function testUserCreateFreeTrialElectionSucceeds() public {
        vm.startPrank(user1);
        string[3] memory _candidateNames;
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        uint256 electionId;
        uint256 positionId;
        (electionId, positionId) = V.createCandidateElectionFreeTrial(
            merkleRootForElection1, "President", _candidateNames, PREP_TIME, VOTING_TIME, metadataURI
        );
        assertEq(electionId, 0);
        assertEq(positionId, 1);
        vm.stopPrank();
    }

    /////////////////////RUNOFF ELECTION TEST ////////////////////
    function testChairpersonCreateRunOFFElectionAfterTieSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory candidates = new string[](3);
        candidates[0] = "Andrew";
        candidates[1] = "Raihan";
        candidates[2] = "Kisakye";
        V.addCandidates(electionId, positionId, candidates);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.warp(block.timestamp + 3 hours);
        V.vote(electionId, positionId, 1);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
        vm.startPrank(user1);
        vm.warp(block.timestamp + 8 hours);
        V.endVoting(electionId, positionId);

        (uint256 _runOFFElectionId, uint256 _positionId) =
            V.createRunoffElection(electionId, positionId, PREP_TIME, VOTING_TIME);

        assertEq(V.getPositionName(_runOFFElectionId, _positionId), "President");
        assertEq(V.getCandidateName(_runOFFElectionId, _positionId, 0), "Andrew");
        assertEq(V.getCandidateVoteCount(_runOFFElectionId, _positionId, 1), 0);
        assertEq(V.getCandidateCount(_runOFFElectionId, _positionId), 2);
        vm.stopPrank();
    }

    function testUserCanVoteForRunOFFElection() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory candidates = new string[](3);
        candidates[0] = "Andrew";
        candidates[1] = "Raihan";
        candidates[2] = "Kisakye";
        V.addCandidates(electionId, positionId, candidates);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.warp(block.timestamp + 3 hours);
        V.vote(electionId, positionId, 1);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
        vm.startPrank(user1);
        vm.warp(block.timestamp + 8 hours);
        V.endVoting(electionId, positionId);

        (uint256 _runOFFElectionId, uint256 _positionId) =
            V.createRunoffElection(electionId, positionId, PREP_TIME, VOTING_TIME);
        V.claimPositionRightToVote("VT001", proofUser1, _runOFFElectionId, _positionId);
        vm.warp(block.timestamp + 4 hours);
        V.vote(_runOFFElectionId, _positionId, 0);

        assertEq(V.getCandidateVoteCount(_runOFFElectionId, _positionId, 0), 1);
        vm.stopPrank();
    }
}
