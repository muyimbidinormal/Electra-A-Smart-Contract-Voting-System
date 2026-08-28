//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;
import {Test} from "forge-std/Test.sol";
import {ProposalBallot} from "../../src/ProposalBallot.sol";
import {Elections} from "../../src/Elections.sol";

contract ProposalBallotUnitTest is Test, Elections {
    ProposalBallot V;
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
        V = new ProposalBallot();
    }
    /*CREATE Proposal Election */

    function testChairpersonCreatesProposalElectionSucceeds() public {
        vm.startPrank(user1);
        uint256 _electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        assertEq(V.getNumOfElections(), 1);
        assertEq(V.getElectionChairperson(_electionId), user1);
        vm.stopPrank();
    }

    function testEventProposalElectionCreatedSucceeds() public {
        vm.startPrank(user1);
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.ProposalElectionCreated(0, user1);
        V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        vm.stopPrank();
    }

    /*CREATE FREE Proposal Election */
    function testCreateFreeProposalElectionSucceeds() public {
        vm.startPrank(user1);
        string[3] memory proposals;
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        proposals[2] = "Build a library";
        uint256 _electionId;
        (_electionId,) =
            V.createFreeTrialProposalPoll(merkleRootForElection1, PREP_TIME, VOTING_TIME, proposals, metadataURI);
        assertEq(V.getNumOfElections(), 1);
        assertEq(V.getElectionChairperson(_electionId), user1);
    }
    /* CREATE POLL */

    function testElectionChairpersonCreatePollSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 _pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        assertEq(_pollId, 1);
    }

    /* ADD PROPOSALS */
    function testElectionChairpersonAddProposalsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 _pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, _pollId, proposals);
        assertEq(V.getNumProposals(electionId, _pollId), 2);
    }

    /* CLAIM POLL VOTING RIGHTS */
    function testValidUserClaimsPollVotingRightsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        vm.warp(block.timestamp + 3 hours);
        V.votePoll(electionId, pollId, 1);
        assertEq(V.getProposalVoteCount(electionId, pollId, 1), 1);
        vm.stopPrank();
    }

    function testEventClaimedPollVotingRightSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, 1 hours, 6 hours, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
        vm.prank(user2);
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.ClaimedPollVotingRight(user2, electionId, pollId);
        V.claimPollRightToVote("VT002", proofUser2, 0, 1);
    }
    /* DELEGATE POLL VOTING RIGHTS */

    function testValidUserDelegatesPollVotingRightsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.delegatePoll(electionId, pollId, user1);
        assertEq(V.checkVoterPollDelegate(user2, electionId, pollId), user1);
        vm.stopPrank();
    }

    function testEventDelegatedPollVotingRightSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.DelegatedPollVotingRights(user2, user1, electionId, pollId);
        V.delegatePoll(electionId, pollId, user1);
        vm.stopPrank();
    }

    /* VOTE FOR PROPOSAL */

    function testValidUserVotesPollSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        assertEq(V.getProposalVoteCount(electionId, pollId, 0), 1);
        vm.stopPrank();
    }

    function testValidUserVoteForDifferentPollSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId1 = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        uint256 pollId2 = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId1, proposals);
        V.addProposals(electionId, pollId2, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId1);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId2);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId1, 0);
        V.votePoll(electionId, pollId2, 0);
        assertEq(V.getProposalVoteCount(electionId, pollId2, 0), 1);
        assertEq(V.getProposalVoteCount(electionId, pollId1, 0), 1);
        vm.stopPrank();
    }

    function testDelegateVotesForDifferentPollDoesnotIncrementVoteCountWithDelegatedWeight() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId1 = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        uint256 pollId2 = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId1, proposals);
        V.addProposals(electionId, pollId2, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId1);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId2);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId1);
        V.delegatePoll(electionId, pollId1, user1);
        vm.stopPrank();
        vm.startPrank(user1);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId2, 0);
        assertEq(V.getProposalVoteCount(electionId, pollId2, 0), 1);
        vm.stopPrank();
    }

    function testEventPollVotedSucceds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.VotedForProposal(electionId, pollId, 0, user1);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }
    /* GET WINNING PROPOSAL */

    function testGetWinningProposalSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.warp(block.timestamp + 2 hours);
        (string memory winningProposalName, uint256 winningVoteCount) = V.getCurrentLeadingProposal(electionId, pollId);
        assertEq(winningProposalName, "Build a school");
        assertEq(winningVoteCount, 1);
        vm.stopPrank();
    }

    /* END VOTING */
    function testEndVotingPollSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.warp(block.timestamp + 8 hours);
        V.endPollVoting(electionId, pollId);
        vm.expectRevert(VotingHasEnded.selector);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    function testEventPollWinningProposalDeclaredSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(0, 1, 0);
        vm.warp(block.timestamp + 8 hours);
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.PollWinningProposalDeclared(electionId, pollId, "Build a school", 1);
        V.endPollVoting(electionId, pollId);
        vm.stopPrank();
    }
    /*GET TIED PROPOSALS */

    function testGetTiedProposalsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 1);
        vm.warp(block.timestamp + 8 hours);
        V.endPollVoting(electionId, pollId);

        assertEq(V.getTiedProposalCount(electionId, pollId), 2);
        (string memory tiedProposal) = V.getTiedProposal(electionId, pollId, 0);
        assertEq(tiedProposal, "Build a school");

        vm.stopPrank();
    }
    /* EXTEND VOTING TIME */

    function testElectionChairpersonCanExtendPollTime() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.extendPollTime(electionId, pollId, 1 hours, 2 hours);
        uint256 newStartTime = V.getPollVotingStart(electionId, pollId);
        assertEq(newStartTime, block.timestamp + 1 hours);
        uint256 newEndTime = V.getPollVotingEnd(electionId, pollId);
        assertEq(newEndTime, newStartTime + 2 hours);
        vm.stopPrank();
    }

    function testLateVotersCanVoteAfterTimeExtension() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 8 hours);
        vm.expectRevert(VotingHasEnded.selector);
        V.votePoll(electionId, pollId, 0);
        V.extendPollTime(electionId, pollId, 1 hours, 2 hours);
        vm.warp(block.timestamp + 70 minutes);
        V.votePoll(electionId, pollId, 0);
        assertEq(V.getProposalVoteCount(electionId, pollId, 0), 1);
        vm.stopPrank();
    }
    /* WITHDRAW PROTOCOL FEES */

    function testOwnerCanWithdrawProtocolFees() public {
        vm.prank(user1);
        V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 balanceBefore = V.checkContractBalance();
        V.withdrawProtocolFees();
        uint256 balanceAfter = V.checkContractBalance();
        assertEq(balanceAfter, balanceBefore - 2 ether);
    }

    /* RUNOFF Proposal ELECTION TESTS */
    function testChairpersonCanCreateRunOffProposalElection() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](3);
        proposals[0] = "Build School";
        proposals[1] = "Build hospital";
        proposals[2] = "Build Road";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 3 hours);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.votePoll(electionId, pollId, 2);
        vm.warp(block.timestamp + 8 hours);
        V.endPollVoting(electionId, pollId);
        vm.stopPrank();

        vm.prank(user1);
        (uint256 _electionId, uint256 _pollId) =
            V.createRunoffProposalElection(electionId, pollId, PREP_TIME, VOTING_TIME);

        assertEq(V.getNumProposals(_electionId, _pollId), 2);
        assertEq(V.getElectionChairperson(_electionId), user1);
        assertEq(V.getProposalName(_electionId, _pollId, 0), "Build School");
        assertEq(V.getProposalVoteCount(_electionId, _pollId, 1), 0);
    }

    function testUserCanVoteOnRunOffProposalElection() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](3);
        proposals[0] = "Build School";
        proposals[1] = "Build hospital";
        proposals[2] = "Build Road";
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 3 hours);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.votePoll(electionId, pollId, 2);
        vm.warp(block.timestamp + 8 hours);
        V.endPollVoting(electionId, pollId);
        vm.stopPrank();

        vm.startPrank(user1);
        (uint256 _electionId, uint256 _pollId) =
            V.createRunoffProposalElection(electionId, pollId, PREP_TIME, VOTING_TIME);
        V.claimPollRightToVote("VT001", proofUser1, _electionId, _pollId);
        vm.warp(block.timestamp + 4 hours);
        V.votePoll(_electionId, _pollId, 0);
        vm.stopPrank();
        assertEq(V.getProposalVoteCount(_electionId, _pollId, 0), 1);
    }
}
