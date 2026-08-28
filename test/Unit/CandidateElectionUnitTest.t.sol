// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test} from "forge-std/Test.sol";
import {CandidateElections} from "../../src/CandidateElections.sol";
import {Elections} from "../../src/Elections.sol";

contract CandidateElectionUnitTest is Test, Elections {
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

    ////////////CREATE ELECTION TESTS////////////
    function testCreateElectionWithZeroMerkleRootReverts() public {
        vm.expectRevert(Elections.FieldsRequired.selector);

        vm.prank(user1);
        V.createCandidateElection{value: 2 ether}(bytes32(0), metadataURI);
    }

    function testCreateElectionWithEmptyMetadataURIStringReverts() public {
        vm.expectRevert(EmptyMetadataURI.selector);

        vm.prank(user1);
        V.createCandidateElection{value: 2 ether}(merkleRootForElection1, "");
    }

    function testUserCannotCreateElectionWithZeroProtocolFee() public {
        vm.expectRevert(AmountNotEnough.selector);
        vm.prank(user1);
        V.createCandidateElection{value: 0 ether}(merkleRootForElection1, metadataURI);
    }

    ///////////ADD POSITION TESTS////////////
    function testElectionChairpersonAddPositionSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        vm.stopPrank();
        assertEq(V.getPositionName(electionId, positionId), "President");
    }

    function testNotElectionChairpersonAddPositionFails() public {
        vm.prank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        vm.expectRevert(NotChairperson.selector);
        vm.prank(user2);
        V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
    }

    function testElectionChairpersonAddMultiplePositionsSucceeds() public {
        vm.startPrank(user1);
        uint256 numPositions = 6;
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        for (uint256 i = 0; i < numPositions; i++) {
            V.addPosition(electionId, string(abi.encodePacked("President--", i)), PREP_TIME, VOTING_TIME);
        }
        vm.stopPrank();
        assertEq(V.getNumPositions(electionId), numPositions);
    }

    function testEventPositionAddedSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.PositionAdded(electionId, "President");
        V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        vm.stopPrank();
    }

    function testElectionChairpersonAddMoreThan10PositionsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        for (uint256 i = 0; i < 10; i++) {
            V.addPosition(electionId, string(abi.encodePacked("Position ", i)), PREP_TIME, VOTING_TIME);
        }
        vm.expectRevert(NotAccepted.selector);
        V.addPosition(electionId, "extraPosition", PREP_TIME, VOTING_TIME);
        vm.stopPrank();
    }

    ///////////////////////ADD CANDIDATES TESTS///////////////////////

    function testElectionChairpersonAddEmptyCandidateArrayFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames;
        vm.expectRevert(FieldsRequired.selector);
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
    }

    function testElectionChairpersonAddCandidateAfterVotingStartsFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        vm.warp(block.timestamp + 61 minutes);
        vm.expectRevert(VotingAlreadyStarted.selector);
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
    }

    function testNotChairpersonAddCandidatesFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        vm.stopPrank();
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        vm.expectRevert(NotChairperson.selector);
        vm.prank(user2);
        V.addCandidates(electionId, positionId, _candidateNames);
    }

    /////////////CLAIM POSITION RIGHT TO VOTE TESTS///////////////////////
    function testInvalidUserClaimPositionRightToVoteFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.expectRevert(InvalidProof.selector);
        vm.startPrank(user3);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.stopPrank();
    }

    function testValidUserWithWrongIdClaimPositionRightToVoteFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.expectRevert(InvalidProof.selector);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.stopPrank();
    }

    function testValidUserWithInvalidProofClaimPositionRightToVoteFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.expectRevert(InvalidProof.selector);
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser1, electionId, positionId);
        vm.stopPrank();
    }

    function testValidUserClaimPostVotingRigthsTwiceFails() public {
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
        vm.expectRevert(LeafAlreadyClaimed.selector);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.stopPrank();
    }

    ////////////DELEGATE POSITION RIGHT TO VOTE TESTS///////////////////////

    function testValidUserCannotDelegateSelf() public {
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
        vm.expectRevert(SelfDelegationDisallowed.selector);
        V.delegate(0, 1, user2);
        vm.stopPrank();
    }

    function testDelegationLoopReverts() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.stopPrank();
        vm.prank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        vm.prank(user1);
        V.delegate(electionId, positionId, user2);
        vm.expectRevert(FoundLoopInDelegation.selector);
        vm.prank(user2);
        V.delegate(electionId, positionId, user1);
    }

    /////////////VOTE TESTS///////////////////////
    function testWhitelistedAddressCannotVoteTwiceForTheSamePost() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        vm.warp(block.timestamp + 2 hours);
        V.vote(electionId, positionId, 0);
        vm.expectRevert(AlreadyVoted.selector);
        V.vote(electionId, positionId, 1);
        vm.stopPrank();
    }

    function testNotWhitelistedAddressVotesFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.warp(block.timestamp + 2 hours);
        vm.expectRevert(NotAllowed.selector);
        vm.prank(user3);
        V.vote(electionId, positionId, 0);
    }
    /////////////GET WINNING CANDIDATE TESTS///////////////////////

    function testCallToGetWinningCandidateBeforeVotingStartFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.expectRevert(TooEarly.selector);
        vm.prank(user2);
        V.getCurrentLeader(electionId, positionId);
    }

    ///////TIE TESTS///////////

    function testForTieDetectedSucceeds() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.warp(block.timestamp + 2 hours);
        V.claimPositionRightToVote("VT001", proofUser1, electionId, positionId);
        V.vote(electionId, positionId, 1);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.expectRevert(TieDetected.selector);
        V.getCurrentLeader(electionId, positionId);
        vm.stopPrank();
    }

    /////////////END VOTING TESTS///////////////////////
    function testUserCallsTwiceEndVotingFails() public {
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
        vm.prank(user2);
        V.endVoting(electionId, positionId);
        vm.expectRevert(EndVotingAlreadyCalled.selector);
        vm.prank(user3);
        V.endVoting(electionId, positionId);
    }
    ////////////EXTEND ELECTION TIME TESTS///////////////////////

    function testNotElectionChairpersonExtendElectionTimeFails() public {
        vm.startPrank(user1);
        uint256 electionId = V.createCandidateElection{value: 2 ether}(merkleRootForElection1, metadataURI);
        uint256 positionId = V.addPosition(electionId, "President", PREP_TIME, VOTING_TIME);
        string[] memory _candidateNames = new string[](2);
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.addCandidates(electionId, positionId, _candidateNames);
        vm.stopPrank();
        vm.expectRevert(NotChairperson.selector);
        vm.prank(user2);
        V.extendCandidateElectionTime(electionId, positionId, 3 hours, 4 hours);
    }

    ////////////CREATE FREE TRIAL ELECTION TESTS///////////////////////
    function testSameUserCannotCreateFreeTrialElectionTwice() public {
        vm.startPrank(user1);
        string[3] memory _candidateNames;
        _candidateNames[0] = "Andrew";
        _candidateNames[1] = "Raihan";
        V.createCandidateElectionFreeTrial(
            merkleRootForElection1, "President", _candidateNames, PREP_TIME, VOTING_TIME, metadataURI
        );
        vm.expectRevert(AlreadyCreatedFreeTrial.selector);
        V.createCandidateElectionFreeTrial(
            merkleRootForElection1, "President", _candidateNames, PREP_TIME, VOTING_TIME, metadataURI
        );
        vm.stopPrank();
    }

    /////////////////RUN OFF ELECTION TESTS ////////////////////////
    function testOnlyChairpersonCanCreateRunOffElection() public {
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
        vm.warp(block.timestamp + 8 hours);
        V.endVoting(electionId, positionId);

        vm.expectRevert(NotChairperson.selector);
        V.createRunoffElection(electionId, positionId, PREP_TIME, VOTING_TIME);
        vm.stopPrank();
    }

    function testChairpersonCanOnlyCreateRunOffElectionAfterTie() public {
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
        V.vote(electionId, positionId, 0);
        vm.stopPrank();
        vm.startPrank(user2);
        V.claimPositionRightToVote("VT002", proofUser2, electionId, positionId);
        V.vote(electionId, positionId, 0);
        vm.warp(block.timestamp + 8 hours);
        V.endVoting(electionId, positionId);
        vm.stopPrank();

        vm.prank(user1);
        vm.expectRevert(NoTieFound.selector);
        V.createRunoffElection(electionId, positionId, PREP_TIME, VOTING_TIME);
    }

    function testChairpersonCannotAddMorePositionsToRunOffElection() public {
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
        vm.warp(block.timestamp + 8 hours);
        V.endVoting(electionId, positionId);
        vm.stopPrank();

        vm.startPrank(user1);
        (uint256 _runOffElectionId,) = V.createRunoffElection(electionId, positionId, PREP_TIME, VOTING_TIME);
        vm.expectRevert(NotAccepted.selector);
        V.addPosition(_runOffElectionId, "Vice President", PREP_TIME, VOTING_TIME);
        vm.stopPrank();
    }

    /////////update Protocol Fee tests /////////////
    function testOwnerUpdateProtocolFeesSucceeds() public {
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.ProtocolFeeUpdated(0.005 ether);
        V.updateProtocolFee(0.005 ether);
    }

    function testNotOwnerUpdateProtocolFeesFails() public {
        vm.prank(user1);
        vm.expectRevert();
        V.updateProtocolFee(0.005 ether);
    }

    ////////update Maximum Number Of Positions Test /////////
    function testOwnerUpdateMaximumNumOfPositionsSucceeds() public {
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.MaximumNumPositionsUpdated(20);
        V.updateMaximumNumPositions(20);
    }

    function testNotOwnerUpdateMaximumNumOfPositionsFails() public {
        vm.prank(user1);
        vm.expectRevert();
        V.updateMaximumNumPositions(29);
    }

    //////////update Contract Funds Limit Test ///////////
    function testOwnerUpdateContractFundsLimitSucceeds() public {
        vm.expectEmit(true, true, false, true);
        emit CandidateElections.ContractLimitUpdated(10 ether);
        V.updatecontractFundsLimit(10 ether);
    }

    function testNotOwnerUpdateContractFundsLimitSucceeds() public {
        vm.prank(user1);
        vm.expectRevert();
        V.updatecontractFundsLimit(10 ether);
    }
}
