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

    function testCreateProposalElectionWithZeroMerkleRootReverts() public {
        vm.expectRevert(FieldsRequired.selector);
        vm.prank(user1);
        V.createProposalElection{value: 2 ether}(bytes32(0));
    }

    /*CREATE FREE Proposal Election */
    function testCreateFreeProposalElectionWithZeroMerkleRootReverts() public {
        string[3] memory proposals;
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        proposals[2] = "Build a library";
        vm.expectRevert(FieldsRequired.selector);
        vm.prank(user1);
        V.createFreeTrialProposalPoll(bytes32(0), PREP_TIME, VOTING_TIME, proposals, metadataURI);
    }

    /* CREATE POLL */

    function testNotElectionChairpersoncreatePollFails() public {
        vm.prank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        vm.expectRevert(NotChairperson.selector);
        vm.prank(user2);
        V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
    }

    function testCreatePollWithEmptyMetadataStringFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        vm.expectRevert(EmptyMetadataURI.selector);
        V.createPoll(electionId, PREP_TIME, VOTING_TIME, "");
        vm.stopPrank();
    }

    function testElectionChairpersonAddsMultiplePollsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        uint256 numPolls = 5;
        for (uint256 i = 0; i < numPolls; i++) {
            V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        }
        assertEq(V.getNumOfPolls(electionId), numPolls);
        vm.stopPrank();
    }

    function testEventPollCreatedSucceds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        emit ProposalBallot.PollCreated(1);
        V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        vm.stopPrank();
    }

    function testElectionChairpersonAddsMoreThan10PollsReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        for (uint256 i = 0; i < 10; i++) {
            V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        }
        vm.expectRevert(NotAccepted.selector);
        V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        vm.stopPrank();
    }

    /* ADD PROPOSALS TO POLL TESTS */
    function testElectionChairpersonAddEmptyProposalArrayFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        string[] memory proposals;
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        vm.expectRevert(EmptyArray.selector);
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
    }

    function testElectionChairpersonAddProposalsSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        assertEq(V.getNumProposals(electionId, pollId), 2);
        vm.stopPrank();
    }

    function testProposalsAddedEventSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        vm.expectEmit(true, true, false, true);
        emit ProposalBallot.ProposalsAdded(electionId, pollId);
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
    }

    function testNotElectionChairpersonAddProposalReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        vm.stopPrank();
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        vm.prank(user2);
        vm.expectRevert(NotChairperson.selector);
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
    }

    /* CLAIM POLL VOTING RIGHTS */

    function testInvalidUserClaimsPollVotingRightsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
        vm.prank(user3);
        vm.expectRevert(InvalidProof.selector);
        V.claimPollRightToVote("VT003", proofUser2, electionId, pollId);
    }

    /* DELEGATE POLL VOTING RIGHTS */

    function testInvalidUserDelegatesPollVotingRightsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user3);
        vm.expectRevert(NotAllowed.selector);
        V.delegatePoll(electionId, pollId, user1);
        vm.stopPrank();
    }

    function testUserDelegatesTwicePollVotingRightsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.delegatePoll(electionId, pollId, user1);
        vm.expectRevert(NotAllowed.selector);
        V.delegatePoll(electionId, pollId, user1);
        vm.stopPrank();
    }

    function testUserDelegatesToSelfPollVotingRightsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        vm.expectRevert(SelfDelegationDisallowed.selector);
        V.delegatePoll(electionId, pollId, user2);
        vm.stopPrank();
    }

    function testDelegationLoopReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.delegatePoll(electionId, pollId, user1);
        vm.stopPrank();
        vm.startPrank(user1);
        vm.expectRevert(FoundLoopInDelegation.selector);
        V.delegatePoll(electionId, pollId, user2);
        vm.stopPrank();
    }

    /* VOTE FOR PROPOSAL */

    function testValidUserWithDelegatedWeightVotesPollSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.delegatePoll(electionId, pollId, user1);
        vm.stopPrank();
        vm.startPrank(user1);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        assertEq(V.getProposalVoteCount(electionId, pollId, 0), 2);
        vm.stopPrank();
    }

    function testValidUserVotesTwicePollFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, 1 hours, 6 hours, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.expectRevert(AlreadyVoted.selector);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    function testValidUserVotesBeforeVotingPeriodFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.expectRevert(TooEarly.selector);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    function testValidUserVotesAfterVotingPeriodFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 8 hours);
        vm.expectRevert(VotingHasEnded.selector);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    function testInvalidUserVotesPollFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        vm.stopPrank();
        vm.startPrank(user3);
        vm.expectRevert(NotAllowed.selector);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    /* END VOTING */

    function testEndVotingWithNoVotesCastReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        vm.warp(block.timestamp + 8 hours);
        vm.expectRevert(NoVotesCast.selector);
        V.endPollVoting(electionId, pollId);
        vm.stopPrank();
    }

    function testGetTiedProposalCountWithNoTieReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](2);
        proposals[0] = "Build a school";
        proposals[1] = "Build a hospital";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 2 hours);
        V.votePoll(electionId, pollId, 0);
        vm.warp(block.timestamp + 8 hours);
        V.endPollVoting(electionId, pollId);
        vm.expectRevert(NoTieFound.selector);
        V.getTiedProposalCount(electionId, pollId);
        vm.stopPrank();
    }

    /* WITHDRAW PROTOCOL FEES */

    function testNonOwnerCannotWithdrawProtocolFees() public {
        vm.startPrank(user2);
        V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        vm.expectRevert();
        V.withdrawProtocolFees();
        vm.stopPrank();
    }

    /* RUNOFF ELECTION TESTS */
    function testOnlyChairpersonCanCreateProposalRunOffElections() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](3);
        proposals[0] = "Build School";
        proposals[1] = "Build hospital";
        proposals[2] = "Build Road";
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

        vm.expectRevert(NotChairperson.selector);
        vm.prank(user2);
        V.createRunoffProposalElection(electionId, pollId, PREP_TIME, VOTING_TIME);
    }

    function testChairpersonCannotCreateProposalRunOffElectionsBeforeVoteEnd() public {
        vm.startPrank(user1);
        uint256 electionId = V.createProposalElection{value: 2 ether}(merkleRootForElection1);
        uint256 pollId = V.createPoll(electionId, PREP_TIME, VOTING_TIME, metadataURI);
        string[] memory proposals = new string[](3);
        proposals[0] = "Build School";
        proposals[1] = "Build hospital";
        proposals[2] = "Build Road";
        V.addProposals(electionId, pollId, proposals);
        V.claimPollRightToVote("VT001", proofUser1, electionId, pollId);
        vm.warp(block.timestamp + 3 hours);
        V.votePoll(electionId, pollId, 0);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPollRightToVote("VT002", proofUser2, electionId, pollId);
        V.votePoll(electionId, pollId, 2);
        vm.warp(block.timestamp + 8 hours);
        vm.stopPrank();

        vm.expectRevert(VotingHasNotEnded.selector);
        vm.prank(user1);
        V.createRunoffProposalElection(electionId, pollId, PREP_TIME, VOTING_TIME);
    }
}
