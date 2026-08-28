//SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract Elections {
    struct Voter {
        mapping(uint256 => uint256) positionToWeight;
        mapping(uint256 => address) positionToDelegate;
        mapping(uint256 => address) pollToDelegate;
        mapping(uint256 => uint256) pollToWeight;
    }

    struct Candidate {
        uint32 id;
        uint32 voteCount;
        string name;
    }

    struct Position {
        uint32 positionId;
        uint64 votingEnd;
        uint64 votingStart;
        uint32 numVoters;
        uint32 winningVoteCount;

        bool itsATie;
        bool addedcandidates;
        bool positionExists;
        bool votingEnded;

        string name;
        string winner;
        string[] tiedCandidates;
        Candidate[] candidates;
    }

    struct Poll {
        uint32 pollId;
        uint64 votingStart;
        uint64 votingEnd;
        uint32 winningVoteCount;
        uint32 numVoters;

        bool pollExists;
        bool itsATie;
        bool votingEnded;

        string winner;
        string[] tiedProposals;
        Proposal[] proposals;
    }

    struct Proposal {
        uint32 proposalId;
        uint32 voteCount;
        string name;
    }

    struct Election {
        string metadataURI;

        address chairPerson;
        bool electionExists;

        bytes32 merkleRoot;

        uint32 electionId;
        uint32 numPositions;
        uint32 numPolls;

        mapping(uint256 => mapping(address => Voter)) voters;
        mapping(address => mapping(uint256 => bool)) hasVoted;
        mapping(address => mapping(uint256 => bool)) hasVotedPoll;
        mapping(uint256 => mapping(bytes32 => bool)) claimedLeaf;
        mapping(uint256 => mapping(bytes32 => bool)) claimedLeafPoll;
        mapping(uint256 => Position) electionToPosition;
        mapping(uint256 => Poll) polls;
    }
    Election[] public s_elections;

    mapping(address => bool) public s_createdFreeTrialCandidateElections;
    mapping(address => bool) public s_createdFreeTrialPollElections;

    ///only chairperson can make this call.
    error NotChairperson();
    error VotingHasEnded();
    error AlreadyCreatedFreeTrial();
    ///You have already voted.
    error AlreadyVoted();
    ///User doesnot have voting rights.
    error NotAllowed();
    ///The voting period has not yet ended.
    error SelfDelegationDisallowed();
    error FoundLoopInDelegation();
    ///voting has not yet started
    error TooEarly();
    error InvalidCandidate();
    error InvalidProof();
    error VotingAlreadyStarted();
    error EmptyArray();
    error EmptyPositionName();
    error EndVotingAlreadyCalled();
    error EndVotingNotCalled();
    ///You have already received voting rights
    error LeafAlreadyClaimed();
    ///Voting is still going on.
    error VotingHasNotEnded();
    ///You have to provide values for the input fields.
    error FieldsRequired();
    ///Less ether sent with the transaction.
    error AmountNotEnough();
    ///The election doesnot exist.
    error NoElectionFound();
    ///The post has no candidates yet.
    error EmptyCandidateArray();
    ///No position with that Id found. Check positionId and try again.
    error InvalidPositionId();
    ///Has not delegated.
    error NoDelegateFound();
    /// Check for Tied candidates.
    error TieDetected();
    ///No votes casted.
    error NoVotesCast();
    ///Check for winning candidate.
    error NoTieFound();
    ///Cannot extend voting time because some voters have already cast their votes.
    error OperationFailed();
    ///No amount found.
    error ZeroFees();
    error paymentFailed();
    ///No election with this Id exists.
    error InvalidElectionId();
    ///No poll found with this Id.
    error InvalidPollId();
    ///No proposal with this Id found check Id and try again.
    error InvalidProposalId();
    error EmptyMetadataURI();
    ///You have reached maximum number. Create new election.
    error NotAccepted();
    error Uint32Overflow();
    error Uint64Overflow();
    error Uint16Overflow();
    error Uint96Overflow();

    modifier onlyBefore(uint256 _time) {
        if (block.timestamp > _time) revert VotingHasEnded();
        _;
    }
    modifier onlyBeforeStart(uint256 _time) {
        if (block.timestamp > _time) revert VotingAlreadyStarted();
        _;
    }
    modifier onlyChairperson(address _chairPerson) {
        if (msg.sender != _chairPerson) revert NotChairperson();
        _;
    }

    constructor() {}

    function _toUint32(uint256 value) internal pure returns (uint32) {
        if (value > type(uint32).max) revert Uint32Overflow();
        return uint32(value);
    }

    function _toUint64(uint256 value) internal pure returns (uint64) {
        if (value > type(uint64).max) revert Uint64Overflow();
        return uint64(value);
    }

    function _toUint96(uint256 value) internal pure returns (uint96) {
        if (value > type(uint96).max) revert Uint96Overflow();
        return uint96(value);
    }

    function _toUint16(uint256 value) internal pure returns (uint16) {
        if (value > type(uint16).max) revert Uint16Overflow();
        return uint16(value);
    }
}
