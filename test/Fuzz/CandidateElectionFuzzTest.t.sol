// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {CandidateElections} from "../../src/CandidateElections.sol";
import {Elections} from "../../src/Elections.sol";

contract CandidateElectionFuzzTest is Test, Elections {
    CandidateElections voteForCandidate;

    address chairperson;
    address voter1;
    address voter2;

    bytes32 leafVoter1;
    bytes32 leafVoter2;
    bytes32 merkleRoot;

    bytes32[] proofVoter1;
    bytes32[] proofVoter2;

    string constant META_DATA_URI = "awqfgvn";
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

        voteForCandidate = new CandidateElections();
    }

    /*//////////////////////////////////////////////////////////////
                                HELPERS
    //////////////////////////////////////////////////////////////*/

    function _createElection() internal returns (uint256 electionId) {
        vm.prank(chairperson);
        electionId = voteForCandidate.createCandidateElection{value: 2 ether}(merkleRoot, META_DATA_URI);
    }

    function _createPositionWithCandidates(uint256 prepTime, uint256 votingDuration, uint256 candidateCount)
        internal
        returns (uint256 electionId, uint256 positionId)
    {
        electionId = _createElection();

        vm.startPrank(chairperson);

        positionId = voteForCandidate.addPosition(electionId, "President", prepTime, votingDuration);

        string[] memory candidateNames = new string[](candidateCount);
        for (uint256 i; i < candidateCount; ++i) {
            candidateNames[i] = string.concat("Candidate-", vm.toString(i));
        }

        voteForCandidate.addCandidates(electionId, positionId, candidateNames);
        vm.stopPrank();
    }

    function _claimVotingRights(
        address voter,
        string memory voterId,
        bytes32[] memory proof,
        uint256 electionId,
        uint256 positionId
    ) internal {
        vm.prank(voter);
        voteForCandidate.claimPositionRightToVote(voterId, proof, electionId, positionId);
    }

    /*//////////////////////////////////////////////////////////////
                         ELECTION CREATION FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_CreateElectionStoresChairperson(
        address fuzzChairperson,
        bytes32 fuzzMerkleRoot,
        string memory fuzzMetadataURI
    ) public {
        vm.assume(fuzzChairperson != address(0));
        vm.assume(fuzzMerkleRoot != bytes32(0));
        vm.assume(bytes(fuzzMetadataURI).length != 0);
        vm.deal(fuzzChairperson, 10 ether);

        vm.prank(fuzzChairperson);
        uint256 electionId = voteForCandidate.createCandidateElection{value: 2 ether}(fuzzMerkleRoot, fuzzMetadataURI);

        assertEq(electionId, 0);
        assertEq(voteForCandidate.getNumOfElections(), 1);
        assertEq(voteForCandidate.getElectionChairperson(electionId), fuzzChairperson);
    }

    function testFuzz_CreateElectionAcceptsPaymentAtOrAboveFee(uint96 extraPayment) public {
        uint256 boundedExtraPayment = bound(uint256(extraPayment), 0, 49.999 ether - 1);

        uint256 payment = 0.001 ether + boundedExtraPayment;

        vm.deal(chairperson, payment);

        vm.prank(chairperson);
        voteForCandidate.createCandidateElection{value: payment}(merkleRoot, META_DATA_URI);

        assertEq(voteForCandidate.getNumOfElections(), 1);
        assertEq(voteForCandidate.checkContractBalance(), payment);
    }

    function testFuzz_CreateElectionRevertsBelowProtocolFee(uint96 payment) public {
        payment = uint96(bound(payment, 0, 0.001 ether - 1));
        vm.deal(chairperson, payment);

        vm.expectRevert(AmountNotEnough.selector);
        vm.prank(chairperson);
        voteForCandidate.createCandidateElection{value: payment}(merkleRoot, META_DATA_URI);
    }

    /*//////////////////////////////////////////////////////////////
                            POSITION FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_AddPositionStoresCorrectTimes(uint32 prepTime, uint32 votingDuration) public {
        prepTime = uint32(bound(prepTime, 1, 30 days));
        votingDuration = uint32(bound(votingDuration, 1, 30 days));

        uint256 timestampBefore = block.timestamp;
        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(prepTime, votingDuration, 2);

        uint256 expectedStart = timestampBefore + prepTime;
        uint256 expectedEnd = expectedStart + votingDuration;

        assertEq(voteForCandidate.getPositionVotingStart(electionId, positionId), expectedStart);
        assertEq(voteForCandidate.getPositionVotingEnd(electionId, positionId), expectedEnd);
    }

    function testFuzz_AddCandidatesStoresEveryCandidate(uint8 candidateCount) public {
        candidateCount = uint8(bound(candidateCount, 1, 20));

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, candidateCount);

        assertEq(voteForCandidate.getCandidateCount(electionId, positionId), candidateCount);

        for (uint256 i; i < candidateCount; ++i) {
            assertEq(
                voteForCandidate.getCandidateName(electionId, positionId, i),
                string.concat("Candidate-", vm.toString(i))
            );
            assertEq(voteForCandidate.getCandidateVoteCount(electionId, positionId, i), 0);
        }
    }

    function testFuzz_ExtendElectionTimeAddsExactDuration(uint32 prepExtension, uint32 votingExtension) public {
        prepExtension = uint32(bound(prepExtension, 1, 30 days));
        votingExtension = uint32(bound(votingExtension, 1, 30 days));

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, 2);

        vm.prank(chairperson);
        voteForCandidate.extendCandidateElectionTime(electionId, positionId, prepExtension, votingExtension);

        assertEq(voteForCandidate.getPositionVotingStart(electionId, positionId), block.timestamp + prepExtension);
        assertEq(
            voteForCandidate.getPositionVotingEnd(electionId, positionId),
            voteForCandidate.getPositionVotingStart(electionId, positionId) + votingExtension
        );
    }

    /*//////////////////////////////////////////////////////////////
                            VOTING FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_ValidCandidateReceivesExactlyOneVote(uint256 candidateSeed) public {
        uint256 candidateCount = 5;
        uint256 candidateId = bound(candidateSeed, 0, candidateCount - 1);

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, candidateCount);

        _claimVotingRights(voter1, VOTER_ID_1, proofVoter1, electionId, positionId);

        vm.warp(voteForCandidate.getPositionVotingStart(electionId, positionId));

        vm.prank(voter1);
        voteForCandidate.vote(electionId, positionId, candidateId);

        assertEq(voteForCandidate.getCandidateVoteCount(electionId, positionId, candidateId), 1);
        vm.prank(voter1);
        vm.expectRevert(Elections.AlreadyVoted.selector);
        voteForCandidate.vote(electionId, positionId, candidateId);
    }

    function testFuzz_InvalidCandidateAlwaysReverts(uint256 candidateId) public {
        uint256 candidateCount = 3;
        candidateId = bound(candidateId, candidateCount, type(uint128).max);

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, candidateCount);

        _claimVotingRights(voter1, VOTER_ID_1, proofVoter1, electionId, positionId);

        vm.warp(voteForCandidate.getPositionVotingStart(electionId, positionId));

        vm.expectRevert(Elections.InvalidCandidate.selector);
        vm.prank(voter1);
        voteForCandidate.vote(electionId, positionId, candidateId);
    }

    function testFuzz_VoteBeforeStartAlwaysReverts(uint32 secondsBeforeStart) public {
        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, 2);

        _claimVotingRights(voter1, VOTER_ID_1, proofVoter1, electionId, positionId);

        uint256 votingStart = voteForCandidate.getPositionVotingStart(electionId, positionId);

        secondsBeforeStart = uint32(bound(secondsBeforeStart, 1, votingStart - block.timestamp));

        vm.warp(votingStart - secondsBeforeStart);

        vm.expectRevert(TooEarly.selector);
        vm.prank(voter1);
        voteForCandidate.vote(electionId, positionId, 0);
    }

    function testFuzz_DelegationTransfersCompleteWeight(uint256 candidateSeed) public {
        uint256 candidateCount = 4;
        uint256 candidateId = bound(candidateSeed, 0, candidateCount - 1);

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, candidateCount);

        _claimVotingRights(voter1, VOTER_ID_1, proofVoter1, electionId, positionId);

        _claimVotingRights(voter2, VOTER_ID_2, proofVoter2, electionId, positionId);

        vm.prank(voter2);
        voteForCandidate.delegate(electionId, positionId, voter1);

        assertEq(voteForCandidate.checkVoterPositionDelegate(voter2, electionId, positionId), voter1);

        vm.warp(voteForCandidate.getPositionVotingStart(electionId, positionId));

        vm.prank(voter1);
        voteForCandidate.vote(electionId, positionId, candidateId);

        assertEq(voteForCandidate.getCandidateVoteCount(electionId, positionId, candidateId), 2);
    }

    function testFuzz_VoterCannotVoteTwice(uint256 candidateSeed) public {
        uint256 candidateCount = 3;
        uint256 candidateId = bound(candidateSeed, 0, candidateCount - 1);

        (uint256 electionId, uint256 positionId) = _createPositionWithCandidates(1 hours, 6 hours, candidateCount);

        _claimVotingRights(voter1, VOTER_ID_1, proofVoter1, electionId, positionId);

        vm.warp(voteForCandidate.getPositionVotingStart(electionId, positionId));

        vm.startPrank(voter1);
        voteForCandidate.vote(electionId, positionId, candidateId);

        vm.expectRevert(Elections.AlreadyVoted.selector);
        voteForCandidate.vote(electionId, positionId, candidateId);
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                         FREE-TRIAL FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_FreeTrialStoresTimesAndCandidates(uint32 prepTime, uint32 votingDuration) public {
        prepTime = uint32(bound(prepTime, 1, 30 days));
        votingDuration = uint32(bound(votingDuration, 1, 30 days));

        string[3] memory candidateNames;
        candidateNames[0] = "Andrew";
        candidateNames[1] = "Raihan";
        candidateNames[2] = "Sarah";

        uint256 timestampBefore = block.timestamp;

        vm.prank(voter1);
        (uint256 electionId, uint256 positionId) = voteForCandidate.createCandidateElectionFreeTrial(
            merkleRoot, "President", candidateNames, prepTime, votingDuration, META_DATA_URI
        );

        assertEq(electionId, 0);
        assertEq(positionId, 1);
        assertEq(voteForCandidate.getCandidateCount(electionId, positionId), 3);
        assertEq(voteForCandidate.getPositionVotingStart(electionId, positionId), timestampBefore + prepTime);
        assertEq(
            voteForCandidate.getPositionVotingEnd(electionId, positionId), timestampBefore + prepTime + votingDuration
        );
    }

    function testFuzz_OneAddressCannotCreateTwoFreeTrials(address freeTrialUser) public {
        vm.assume(freeTrialUser != address(0));

        string[3] memory candidateNames;
        candidateNames[0] = "Andrew";
        candidateNames[1] = "Raihan";
        candidateNames[2] = "Sarah";

        vm.startPrank(freeTrialUser);

        voteForCandidate.createCandidateElectionFreeTrial(
            merkleRoot, "President", candidateNames, 1 hours, 6 hours, META_DATA_URI
        );

        vm.expectRevert(AlreadyCreatedFreeTrial.selector);
        voteForCandidate.createCandidateElectionFreeTrial(
            merkleRoot, "President", candidateNames, 1 hours, 6 hours, META_DATA_URI
        );

        vm.stopPrank();
    }
}
