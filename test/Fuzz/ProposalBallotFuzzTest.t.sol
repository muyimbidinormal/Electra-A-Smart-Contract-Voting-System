// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {ProposalBallot} from "../../src/ProposalBallot.sol";
import {Elections} from "../../src/Elections.sol";

contract ProposalBallotFuzzTest is Test, Elections {
    ProposalBallot voteForPoll;

    address chairperson;
    address voter1;
    address voter2;

    bytes32 leafVoter1;
    bytes32 leafVoter2;
    bytes32 merkleRoot;

    bytes32[] proofVoter1;
    bytes32[] proofVoter2;

    string constant META_DATA_URI = "asjgdjkvk";
    string constant VOTER_ID_1 = "VT001";
    string constant VOTER_ID_2 = "VT002";
    receive() external payable {}

    function setUp() public {
        chairperson = makeAddr("chairperson");
        voter1 = makeAddr("voter1");
        voter2 = makeAddr("voter2");

        vm.deal(chairperson, 10_000 ether);
        vm.deal(voter1, 100 ether);
        vm.deal(voter2, 100 ether);

        leafVoter1 = keccak256(abi.encodePacked(VOTER_ID_1, voter1));
        leafVoter2 = keccak256(abi.encodePacked(VOTER_ID_2, voter2));

        proofVoter1 = new bytes32[](1);
        proofVoter1[0] = leafVoter2;

        proofVoter2 = new bytes32[](1);
        proofVoter2[0] = leafVoter1;

        bytes32 left = leafVoter1 < leafVoter2 ? leafVoter1 : leafVoter2;
        bytes32 right = leafVoter1 < leafVoter2 ? leafVoter2 : leafVoter1;
        merkleRoot = keccak256(abi.encodePacked(left, right));

        voteForPoll = new ProposalBallot();
    }

    /*//////////////////////////////////////////////////////////////
                                HELPERS
    //////////////////////////////////////////////////////////////*/

    function _createElection() internal returns (uint256 electionId) {
        vm.prank(chairperson);
        electionId = voteForPoll.createProposalElection{value: 2 ether}(merkleRoot);
    }

    function _createPoll(uint256 prepTime, uint256 votingDuration, uint256 proposalCount, string memory metadataURI)
        internal
        returns (uint256 electionId, uint256 pollId)
    {
        electionId = _createElection();

        string[] memory proposalNames = new string[](proposalCount);
        for (uint256 i; i < proposalCount; ++i) {
            proposalNames[i] = string.concat("Proposal-", vm.toString(i));
        }

        vm.startPrank(chairperson);
        pollId = voteForPoll.createPoll(electionId, prepTime, votingDuration, metadataURI);
        voteForPoll.addProposals(electionId, pollId, proposalNames);
    }

    function _claimVotingRights(string memory voterId, bytes32[] memory proof, uint256 electionId, uint256 pollId)
        internal
    {
        voteForPoll.claimPollRightToVote(voterId, proof, electionId, pollId);
    }

    /*//////////////////////////////////////////////////////////////
                         ELECTION CREATION FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_CreateElectionStoresChairperson(address fuzzChairperson, bytes32 fuzzMerkleRoot) public {
        vm.assume(fuzzChairperson != address(0));
        vm.assume(fuzzMerkleRoot != bytes32(0));
        vm.deal(fuzzChairperson, 10 ether);

        vm.prank(fuzzChairperson);
        uint256 electionId = voteForPoll.createProposalElection{value: 2 ether}(fuzzMerkleRoot);

        assertEq(electionId, 0);
        assertEq(voteForPoll.getElectionChairperson(electionId), fuzzChairperson);
    }

    function testFuzz_CreateElectionAcceptsPaymentAtOrAboveFee(uint96 extraPayment) public {
        uint256 boundedExtraPayment = bound(uint256(extraPayment), 0, 49.999 ether - 1);

        uint256 payment = 0.001 ether + boundedExtraPayment;

        vm.deal(chairperson, payment);

        vm.prank(chairperson);
        voteForPoll.createProposalElection{value: payment}(merkleRoot);

        assertEq(voteForPoll.checkContractBalance(), payment);
    }

    function testFuzz_CreateElectionRevertsBelowProtocolFee(uint96 payment) public {
        payment = uint96(bound(payment, 0, 0.001 ether - 1));
        vm.deal(chairperson, payment);

        vm.expectRevert(AmountNotEnough.selector);
        vm.prank(chairperson);
        voteForPoll.createProposalElection{value: payment}(merkleRoot);
    }

    /*//////////////////////////////////////////////////////////////
                            POLL FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_CreatePollStoresEveryProposal(uint8 proposalCount) public {
        proposalCount = uint8(bound(proposalCount, 1, 20));

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, proposalCount, META_DATA_URI);

        assertEq(voteForPoll.getNumOfPolls(electionId), 1);
        assertEq(voteForPoll.getNumProposals(electionId, pollId), proposalCount);

        for (uint256 i; i < proposalCount; ++i) {
            assertEq(voteForPoll.getProposalName(electionId, pollId, i), string.concat("Proposal-", vm.toString(i)));
            assertEq(voteForPoll.getProposalVoteCount(electionId, pollId, i), 0);
        }
    }

    function testFuzz_CreatePollStoresCurrentTimestampFormula(uint32 prepTime, uint32 votingDuration) public {
        prepTime = uint32(bound(prepTime, 1, 30 days));
        votingDuration = uint32(bound(votingDuration, 1, 30 days));

        uint256 timestampBefore = block.timestamp;

        (uint256 electionId, uint256 pollId) = _createPoll(prepTime, votingDuration, 2, META_DATA_URI);

        assertEq(voteForPoll.getPollVotingStart(electionId, pollId), timestampBefore + prepTime);
        assertEq(voteForPoll.getPollVotingEnd(electionId, pollId), (timestampBefore + prepTime) + votingDuration);
    }

    function testFuzz_ExtendPollTimeAddsExactDuration(uint32 prepExtension, uint32 votingExtension) public {
        prepExtension = uint32(bound(prepExtension, 1, 30 days));
        votingExtension = uint32(bound(votingExtension, 1, 30 days));

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, 2, META_DATA_URI);

        vm.startPrank(chairperson);
        voteForPoll.extendPollTime(electionId, pollId, prepExtension, votingExtension);

        assertEq(voteForPoll.getPollVotingStart(electionId, pollId), block.timestamp + prepExtension);
        assertEq(
            voteForPoll.getPollVotingEnd(electionId, pollId),
            voteForPoll.getPollVotingStart(electionId, pollId) + votingExtension
        );
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                            VOTING FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_ValidProposalReceivesExactlyOneVote(uint256 proposalSeed) public {
        uint256 proposalCount = 5;
        uint256 proposalId = bound(proposalSeed, 0, proposalCount - 1);

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, proposalCount, META_DATA_URI);
        vm.startPrank(voter1);

        _claimVotingRights(VOTER_ID_1, proofVoter1, electionId, pollId);

        vm.warp(voteForPoll.getPollVotingStart(electionId, pollId));

        voteForPoll.votePoll(electionId, pollId, proposalId);

        assertEq(voteForPoll.getProposalVoteCount(electionId, pollId, proposalId), 1);
        vm.stopPrank();
    }

    function testFuzz_InvalidProposalAlwaysReverts(uint256 proposalId) public {
        uint256 proposalCount = 3;
        proposalId = bound(proposalId, proposalCount, type(uint128).max);

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, proposalCount, META_DATA_URI);
        vm.startPrank(voter1);
        _claimVotingRights(VOTER_ID_1, proofVoter1, electionId, pollId);

        vm.warp(voteForPoll.getPollVotingStart(electionId, pollId));

        vm.expectRevert(InvalidProposalId.selector);

        voteForPoll.votePoll(electionId, pollId, proposalId);
        vm.stopPrank();
    }

    function testFuzz_VoteBeforePollStartAlwaysReverts(uint32 secondsBeforeStart) public {
        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, 2, META_DATA_URI);

        vm.startPrank(voter1);
        _claimVotingRights(VOTER_ID_1, proofVoter1, electionId, pollId);

        uint256 votingStart = voteForPoll.getPollVotingStart(electionId, pollId);

        secondsBeforeStart = uint32(bound(secondsBeforeStart, 1, votingStart - block.timestamp));

        vm.warp(votingStart - secondsBeforeStart);

        vm.expectRevert(Elections.TooEarly.selector);

        voteForPoll.votePoll(electionId, pollId, 0);
        vm.stopPrank();
    }

    function testFuzz_DelegatedWeightIsCountedExactlyOnce(uint256 proposalSeed) public {
        uint256 proposalCount = 4;
        uint256 proposalId = bound(proposalSeed, 0, proposalCount - 1);

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, proposalCount, META_DATA_URI);

        vm.startPrank(voter1);
        _claimVotingRights(VOTER_ID_1, proofVoter1, electionId, pollId);
        vm.stopPrank();

        vm.startPrank(voter2);
        _claimVotingRights(VOTER_ID_2, proofVoter2, electionId, pollId);
        voteForPoll.delegatePoll(electionId, pollId, voter1);

        assertEq(voteForPoll.checkVoterPollDelegate(voter2, electionId, pollId), voter1);
        vm.stopPrank();

        vm.warp(voteForPoll.getPollVotingStart(electionId, pollId));

        vm.startPrank(voter1);
        voteForPoll.votePoll(electionId, pollId, proposalId);

        assertEq(voteForPoll.getProposalVoteCount(electionId, pollId, proposalId), 2);
        vm.stopPrank();
    }

    function testFuzz_VoterCannotVoteTwice(uint256 proposalSeed) public {
        uint256 proposalCount = 3;
        uint256 proposalId = bound(proposalSeed, 0, proposalCount - 1);

        (uint256 electionId, uint256 pollId) = _createPoll(1 hours, 6 hours, proposalCount, META_DATA_URI);
        vm.startPrank(voter1);

        _claimVotingRights(VOTER_ID_1, proofVoter1, electionId, pollId);

        vm.warp(voteForPoll.getPollVotingStart(electionId, pollId));

        voteForPoll.votePoll(electionId, pollId, proposalId);

        vm.expectRevert(Elections.AlreadyVoted.selector);
        voteForPoll.votePoll(electionId, pollId, proposalId);
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                       REGRESSION TESTS AFTER BUG FIXES
    //////////////////////////////////////////////////////////////*/

    function testFuzz_PollEndIsAlwaysAfterStart(uint32 prepTime, uint32 votingDuration) public {
        prepTime = uint32(bound(prepTime, 1, 30 days));
        votingDuration = uint32(bound(votingDuration, 1, 30 days));

        (uint256 electionId, uint256 pollId) = _createPoll(prepTime, votingDuration, 2, META_DATA_URI);

        uint256 start = voteForPoll.getPollVotingStart(electionId, pollId);
        uint256 end = voteForPoll.getPollVotingEnd(electionId, pollId);

        assertEq(end, start + votingDuration);
        assertGt(end, start);
    }
}
